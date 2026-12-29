//
//  SystemView.swift
//  MacBoost
//

import SwiftUI

struct SystemView: View {
    @EnvironmentObject private var system: SystemStore

    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                LazyVGrid(columns: columns, spacing: 16) {
                    cpu
                    memory
                    storage
                    network
                    if let battery = system.snapshot.battery { batteryCard(battery) }
                    uptime
                }
                processes
            }
            .padding(.bottom, 28)
        }
        .task {
            // Stops by itself when this screen is left.
            while !Task.isCancelled {
                await system.refreshProcesses()
                try? await Task.sleep(nanoseconds: 4_000_000_000)
            }
        }
    }

    // MARK: Cards

    private var cpu: some View {
        StatCard(title: t("CPU", "پردازنده"), symbol: "cpu", color: Theme.accent) {
            VStack(alignment: .leading, spacing: 10) {
                Text(Fmt.percent(system.snapshot.cpu)).font(.glass(30, bold: true))
                Sparkline(values: system.cpuHistory, color: Theme.accent).frame(height: 44)
            }
        }
    }

    private var memory: some View {
        StatCard(title: t("Memory", "حافظه"), symbol: "memorychip", color: Theme.violet) {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(pressure.text).font(.glass(16, bold: true)).foregroundStyle(pressure.color)
                    Text(t("\(memorySize(system.snapshot.memoryUsed)) of \(memorySize(system.snapshot.memoryTotal))",
                           "\(memorySize(system.snapshot.memoryUsed)) از \(memorySize(system.snapshot.memoryTotal))"))
                    Text(t("Swap ", "حافظهٔ Swap: ") + memorySize(system.snapshot.swapUsed))
                }
                .font(.glass(12))
                .foregroundStyle(Theme.secondary)
                Spacer(minLength: 0)
                RingGauge(fraction: system.snapshot.memoryFraction, color: Theme.violet, size: 76)
            }
        }
    }

    /// Memory is sold in binary gigabytes, so 16 GB should read as 16 GB.
    private func memorySize(_ bytes: Int64) -> String {
        let gigabytes = Double(bytes) / 1_073_741_824
        let number = gigabytes.rounded() == gigabytes
            ? String(Int(gigabytes))
            : String(format: "%.1f", gigabytes)
        return Fmt.digits(number) + t(" GB", " گیگابایت")
    }

    private var pressure: (text: String, color: Color) {
        switch system.snapshot.memoryPressure {
        case 4: return (t("Under pressure", "تحت فشار"), Theme.negative)
        case 2: return (t("Getting full", "رو به پر شدن"), Theme.goldText)
        default: return (t("Healthy", "عادی"), Theme.positive)
        }
    }

    private var storage: some View {
        StatCard(title: t("Storage", "فضای ذخیره‌سازی"), symbol: "internaldrive", color: Theme.teal) {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 3) {
                    BigSize(bytes: system.disk.free, size: 24)
                    Text(t("free of \(Fmt.bytes(system.disk.total))", "آزاد از \(Fmt.bytes(system.disk.total))"))
                        .font(.glass(12))
                        .foregroundStyle(Theme.secondary)
                }
                Spacer(minLength: 0)
                RingGauge(fraction: system.disk.usedFraction, color: Theme.teal, size: 76)
            }
        }
    }

    private var network: some View {
        StatCard(title: t("Network", "شبکه"), symbol: "network", color: Theme.teal) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 18) {
                    Label(Fmt.speed(system.snapshot.download), systemImage: "arrow.down")
                    Label(Fmt.speed(system.snapshot.upload), systemImage: "arrow.up")
                }
                .font(.glass(12, bold: true))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                Sparkline(values: system.downloadHistory, maximum: nil, color: Theme.teal).frame(height: 44)
            }
        }
    }

    private func batteryCard(_ battery: BatteryInfo) -> some View {
        let color = battery.level <= 0.2 && !battery.isPluggedIn ? Theme.negative : Theme.positive
        return StatCard(title: t("Battery", "باتری"),
                        symbol: battery.isPluggedIn ? "battery.100.bolt" : "battery.75", color: color) {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(batteryState(battery)).font(.glass(14, bold: true)).foregroundStyle(Theme.text)
                    if let cycles = battery.cycles {
                        Text(t("\(cycles) charge cycles", "\(Fmt.count(cycles)) چرخهٔ شارژ"))
                    }
                    if let health = battery.health {
                        Text(t("Health ", "سلامت ") + Fmt.percent(health))
                    }
                }
                .font(.glass(12))
                .foregroundStyle(Theme.secondary)
                Spacer(minLength: 0)
                RingGauge(fraction: battery.level, color: color, size: 76)
            }
        }
    }

    private func batteryState(_ battery: BatteryInfo) -> String {
        let remaining = battery.minutesLeft.map { Fmt.duration(TimeInterval($0 * 60)) }
        if battery.isCharging {
            guard let time = remaining else { return t("Charging", "در حال شارژ") }
            return t("Full in \(time)", "\(time) تا شارژ کامل")
        }
        if battery.isFull { return t("Fully charged", "شارژ کامل") }
        if battery.isPluggedIn { return t("Plugged in, not charging", "متصل به برق، بدون شارژ") }
        guard let time = remaining else { return t("On battery", "روی باتری") }
        return t("\(time) left", "\(time) باقی مانده")
    }

    private var uptime: some View {
        StatCard(title: t("Uptime", "زمان روشن بودن"), symbol: "clock", color: Theme.amber) {
            VStack(alignment: .leading, spacing: 3) {
                Text(Fmt.duration(system.snapshot.uptime)).font(.glass(20, bold: true))
                Text(t("since the last restart", "از آخرین راه‌اندازی"))
                    .font(.glass(12))
                    .foregroundStyle(Theme.secondary)
            }
        }
    }

    // MARK: Processes

    private var processes: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionTitle(
                title: t("What is using memory", "چه چیزی حافظه را گرفته است"),
                subtitle: t("Quitting a heavy app is the only thing that really frees memory.",
                            "بستن برنامه‌های سنگین تنها کاری است که واقعاً حافظه را آزاد می‌کند.")
            )
            VStack(spacing: 0) {
                ForEach(system.processes) { process in
                    processRow(process)
                    if process.id != system.processes.last?.id {
                        Divider().overlay(Theme.border.opacity(0.6))
                    }
                }
            }
            .glassCard(padding: 0)
        }
    }

    private func processRow(_ process: ProcessUsage) -> some View {
        HStack(spacing: 14) {
            if let path = process.appPath {
                Image(nsImage: AppResolver.shared.icon(atPath: path)).resizable().frame(width: 26, height: 26)
            } else {
                Image(systemName: "terminal").foregroundStyle(Theme.secondary).frame(width: 26, height: 26)
            }
            Text(process.name).font(.glass(13, bold: true)).lineLimit(1)
            Spacer()
            Text(t("CPU ", "پردازنده ") + Fmt.digits(String(format: "%.0f", process.cpu)) + t("%", "٪"))
                .font(.glass(12))
                .foregroundStyle(Theme.secondary)
                .frame(width: 110, alignment: .trailing)
            Text(Fmt.bytes(process.memory)).font(.glass(13, bold: true)).frame(width: 110, alignment: .trailing)
            Button(t("Quit", "بستن")) { system.quit(process) }
                .buttonStyle(SecondaryButtonStyle(compact: true))
                .disabled(!system.canQuit(process))
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 9)
    }
}

private struct StatCard<Content: View>: View {
    let title: String
    let symbol: String
    let color: Color
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(color)
                Text(title).font(.glass(13)).foregroundStyle(Theme.secondary)
            }
            content.frame(maxWidth: .infinity, alignment: .leading)
            Spacer(minLength: 0)
        }
        .frame(height: 146, alignment: .top)
        .glassCard()
    }
}
