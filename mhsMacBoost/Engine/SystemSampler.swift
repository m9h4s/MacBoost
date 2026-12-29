//
//  SystemSampler.swift
//  MacBoost
//
//  Reads live numbers straight from the kernel (Mach, sysctl, IOKit) instead of
//  launching `top`, `vm_stat` and `netstat` every two seconds.
//

import Foundation
import Darwin
import IOKit
import IOKit.ps

struct BatteryInfo: Equatable, Sendable {
    var level: Double = 0            // 0...1
    var isCharging = false
    var isPluggedIn = false
    var isFull = false
    var minutesLeft: Int? = nil      // until empty or until full
    var cycles: Int? = nil
    var health: Double? = nil        // 0...1
}

struct SystemSnapshot: Equatable, Sendable {
    var cpu: Double = 0              // 0...1
    var memoryUsed: Int64 = 0
    var memoryTotal: Int64 = 0
    var memoryPressure: Int = 1      // 1 normal, 2 warning, 4 critical
    var swapUsed: Int64 = 0
    var download: Double = 0         // bytes per second
    var upload: Double = 0
    var uptime: TimeInterval = 0
    var battery: BatteryInfo? = nil

    var memoryFraction: Double {
        memoryTotal > 0 ? Double(memoryUsed) / Double(memoryTotal) : 0
    }
}

struct ProcessUsage: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    let appPath: String?
    var memory: Int64
    var cpu: Double                  // percent, 100 = one full core
}

actor SystemSampler {
    private struct Counters {
        var received: UInt32
        var sent: UInt32
    }

    private var lastTicks: (busy: UInt64, total: UInt64)?
    private var lastNetwork: [String: Counters] = [:]
    private var lastNetworkDate: Date?

    func sample() -> SystemSnapshot {
        var snapshot = SystemSnapshot()
        snapshot.cpu = cpuLoad()
        readMemory(into: &snapshot)
        snapshot.swapUsed = swapUsed()
        let network = networkSpeed()
        snapshot.download = network.down
        snapshot.upload = network.up
        snapshot.uptime = uptime()
        snapshot.battery = battery()
        return snapshot
    }

    // MARK: CPU

    private func cpuLoad() -> Double {
        var info = host_cpu_load_info_data_t()
        var count = mach_msg_type_number_t(
            MemoryLayout<host_cpu_load_info_data_t>.stride / MemoryLayout<integer_t>.stride
        )
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { rebound in
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, rebound, &count)
            }
        }
        guard result == KERN_SUCCESS else { return 0 }

        // Order of cpu_ticks: user, system, idle, nice.
        let user = UInt64(info.cpu_ticks.0)
        let system = UInt64(info.cpu_ticks.1)
        let idle = UInt64(info.cpu_ticks.2)
        let nice = UInt64(info.cpu_ticks.3)
        let busy = user + system + nice
        let total = busy + idle

        defer { lastTicks = (busy, total) }
        guard let last = lastTicks, total > last.total, busy >= last.busy else { return 0 }
        return Double(busy - last.busy) / Double(total - last.total)
    }

    // MARK: Memory

    private func readMemory(into snapshot: inout SystemSnapshot) {
        snapshot.memoryTotal = Int64(ProcessInfo.processInfo.physicalMemory)

        var pageSize: vm_size_t = 0
        host_page_size(mach_host_self(), &pageSize)

        var stats = vm_statistics64_data_t()
        var count = mach_msg_type_number_t(
            MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride
        )
        let result = withUnsafeMutablePointer(to: &stats) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { rebound in
                host_statistics64(mach_host_self(), HOST_VM_INFO64, rebound, &count)
            }
        }
        if result == KERN_SUCCESS {
            // Same definition as "Memory Used" in Activity Monitor.
            let appPages = Int64(stats.internal_page_count) - Int64(stats.purgeable_count)
            let pages = max(0, appPages) + Int64(stats.wire_count) + Int64(stats.compressor_page_count)
            snapshot.memoryUsed = min(pages * Int64(pageSize), snapshot.memoryTotal)
        }

        var level: Int32 = 1
        var size = MemoryLayout<Int32>.size
        if sysctlbyname("kern.memorystatus_vm_pressure_level", &level, &size, nil, 0) == 0 {
            snapshot.memoryPressure = Int(level)
        }
    }

    private func swapUsed() -> Int64 {
        var usage = xsw_usage()
        var size = MemoryLayout<xsw_usage>.size
        guard sysctlbyname("vm.swapusage", &usage, &size, nil, 0) == 0 else { return 0 }
        return Int64(usage.xsu_used)
    }

    // MARK: Uptime

    private func uptime() -> TimeInterval {
        var boot = timeval()
        var size = MemoryLayout<timeval>.size
        guard sysctlbyname("kern.boottime", &boot, &size, nil, 0) == 0, boot.tv_sec > 0 else {
            return ProcessInfo.processInfo.systemUptime
        }
        return Date().timeIntervalSince1970 - TimeInterval(boot.tv_sec)
    }

    // MARK: Network

    private func networkSpeed() -> (down: Double, up: Double) {
        let now = Date()
        let current = interfaceCounters()
        defer {
            lastNetwork = current
            lastNetworkDate = now
        }
        guard let previousDate = lastNetworkDate else { return (0, 0) }
        let elapsed = now.timeIntervalSince(previousDate)
        guard elapsed > 0.2 else { return (0, 0) }

        var received: UInt64 = 0
        var sent: UInt64 = 0
        for (name, counters) in current {
            guard let old = lastNetwork[name] else { continue }
            received += SystemSampler.delta(from: old.received, to: counters.received)
            sent += SystemSampler.delta(from: old.sent, to: counters.sent)
        }
        return (Double(received) / elapsed, Double(sent) / elapsed)
    }

    /// The kernel counters are 32-bit and wrap around every 4 GB.
    private static func delta(from old: UInt32, to new: UInt32) -> UInt64 {
        let difference = new &- old
        return difference > UInt32.max / 2 ? 0 : UInt64(difference)
    }

    /// Wi-Fi and Ethernet only. Loopback and VPN tunnels would count traffic twice.
    private func interfaceCounters() -> [String: Counters] {
        var result: [String: Counters] = [:]
        var head: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&head) == 0 else { return result }
        defer { freeifaddrs(head) }

        var cursor = head
        while let current = cursor {
            let interface = current.pointee
            cursor = interface.ifa_next
            guard let address = interface.ifa_addr,
                  Int32(address.pointee.sa_family) == AF_LINK,
                  let rawData = interface.ifa_data else { continue }
            let name = String(cString: interface.ifa_name)
            guard name.hasPrefix("en") else { continue }
            let data = rawData.assumingMemoryBound(to: if_data.self).pointee
            result[name] = Counters(received: data.ifi_ibytes, sent: data.ifi_obytes)
        }
        return result
    }

    // MARK: Battery

    private func battery() -> BatteryInfo? {
        guard let blob = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sources = IOPSCopyPowerSourcesList(blob)?.takeRetainedValue() as? [CFTypeRef] else {
            return nil
        }
        for source in sources {
            guard let description = IOPSGetPowerSourceDescription(blob, source)?
                    .takeUnretainedValue() as? [String: Any],
                  (description[kIOPSTypeKey] as? String) == kIOPSInternalBatteryType else { continue }

            let current = description[kIOPSCurrentCapacityKey] as? Int ?? 0
            let maximum = description[kIOPSMaxCapacityKey] as? Int ?? 100

            var info = BatteryInfo()
            info.level = maximum > 0 ? Double(current) / Double(maximum) : 0
            info.isCharging = description[kIOPSIsChargingKey] as? Bool ?? false
            info.isPluggedIn = (description[kIOPSPowerSourceStateKey] as? String) == kIOPSACPowerValue
            info.isFull = description[kIOPSIsChargedKey] as? Bool ?? false

            let key = info.isCharging ? kIOPSTimeToFullChargeKey : kIOPSTimeToEmptyKey
            if let minutes = description[key] as? Int, minutes > 0 { info.minutesLeft = minutes }

            readBatteryHealth(into: &info)
            return info
        }
        return nil
    }

    private func readBatteryHealth(into info: inout BatteryInfo) {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
        guard service != 0 else { return }
        defer { IOObjectRelease(service) }

        func number(_ key: String) -> Int? {
            IORegistryEntryCreateCFProperty(service, key as CFString, kCFAllocatorDefault, 0)?
                .takeRetainedValue() as? Int
        }
        info.cycles = number("CycleCount")
        if let design = number("DesignCapacity"), design > 0,
           let maximum = number("AppleRawMaxCapacity"), maximum > 0 {
            info.health = min(1, Double(maximum) / Double(design))
        }
    }

    // MARK: Processes

    /// Memory and CPU per app. Helper processes are added to the app they belong to.
    static func topProcesses(limit: Int) -> [ProcessUsage] {
        let output = ProcessRunner.run("/bin/ps", ["-axo", "pcpu=,rss=,comm="])
        var usage: [String: ProcessUsage] = [:]

        for line in output.stdout.split(separator: "\n") {
            let columns = line.split(separator: " ", maxSplits: 2, omittingEmptySubsequences: true)
            guard columns.count == 3,
                  let cpu = Double(columns[0]),
                  let kilobytes = Int64(columns[1]) else { continue }
            let command = columns[2].trimmingCharacters(in: .whitespaces)

            var key = command
            var appPath: String?
            var name = (command as NSString).lastPathComponent
            if let range = command.range(of: ".app/") {
                let bundle = String(command[..<range.lowerBound]) + ".app"
                key = bundle
                appPath = bundle
                name = ((bundle as NSString).lastPathComponent as NSString).deletingPathExtension
            }

            let bytes = kilobytes * 1024
            if var existing = usage[key] {
                existing.memory += bytes
                existing.cpu += cpu
                usage[key] = existing
            } else {
                usage[key] = ProcessUsage(id: key, name: name, appPath: appPath, memory: bytes, cpu: cpu)
            }
        }
        return Array(usage.values.sorted { $0.memory > $1.memory }.prefix(limit))
    }
}
