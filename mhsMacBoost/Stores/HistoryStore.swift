//
//  HistoryStore.swift
//  MacBoost
//

import Foundation
import Combine

struct CleanRecord: Codable, Identifiable, Hashable {
    var id = UUID()
    var date = Date()
    var freed: Int64
    var items: [String]
    var failures: Int
}

@MainActor
final class HistoryStore: ObservableObject {
    static let shared = HistoryStore()

    @Published private(set) var records: [CleanRecord] = []
    private let maximumRecords = 200

    private var fileURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory() + "/Library/Application Support")
        return base.appendingPathComponent("MacBoost", isDirectory: true)
            .appendingPathComponent("history.json")
    }

    private init() {
        guard let data = try? Data(contentsOf: fileURL),
              let saved = try? JSONDecoder().decode([CleanRecord].self, from: data) else { return }
        records = saved
    }

    var totalFreed: Int64 { records.reduce(0) { $0 + $1.freed } }

    func add(_ record: CleanRecord) {
        records.insert(record, at: 0)
        if records.count > maximumRecords { records.removeLast(records.count - maximumRecords) }
        save()
    }

    func clear() {
        records = []
        save()
    }

    private func save() {
        let folder = fileURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        if let data = try? JSONEncoder().encode(records) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }
}
