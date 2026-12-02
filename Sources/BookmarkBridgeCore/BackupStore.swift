import Foundation
import CryptoKit

public final class BackupStore {
    public let directory: URL
    public var retentionDays: Int {
        get {
            let days = defaults.object(forKey: "backupRetentionDays") as? Int ?? 30
            return days == 0 ? 0 : max(7, days)
        }
        set { defaults.set(newValue == 0 ? 0 : max(7, newValue), forKey: "backupRetentionDays") }
    }
    private let defaults: UserDefaults

    public init(directory: URL, defaults: UserDefaults = .standard) {
        self.directory = directory
        self.defaults = defaults
    }

    // Content-addressed names avoid duplicating a state, including after restarts.
    public func save(_ data: Data, source: String, extension ext: String,
                     keyNode: Bool = false, now: Date = Date()) throws -> URL {
        let fm = FileManager.default
        try fm.createDirectory(at: directory, withIntermediateDirectories: true)
        var content = data
        if ext == "plist",
           let root = try PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any] {
            content = try JSONSerialization.data(withJSONObject: Self.bookmarkContent(root), options: [.sortedKeys])
        }
        let digest = SHA256.hash(data: content).map { String(format: "%02x", $0) }.joined()
        let target = directory.appendingPathComponent("\(source)-\(digest).\(ext)")
        if fm.fileExists(atPath: target.path) {
            try fm.setAttributes([.modificationDate: now], ofItemAtPath: target.path)
            return target
        }
        if !keyNode {
            let recent = try files().filter { $0.lastPathComponent.hasPrefix(source + "-") }
                .compactMap { url -> (URL, Date)? in
                    guard let attributes = try? fm.attributesOfItem(atPath: url.path),
                          let date = attributes[.modificationDate] as? Date else { return nil }
                    return (url, date)
                }.max { $0.1 < $1.1 }
            if let recent, now.timeIntervalSince(recent.1) < 3600 { return recent.0 }
        }
        try data.write(to: target, options: .atomic)
        try fm.setAttributes([.modificationDate: now], ofItemAtPath: target.path)
        return target
    }

    public func prune(now: Date = Date()) throws {
        guard retentionDays != 0 else { return }
        let cutoff = now.addingTimeInterval(-Double(retentionDays) * 86400)
        for url in try files() {
            let values = try FileManager.default.attributesOfItem(atPath: url.path)
            if let date = values[.modificationDate] as? Date, date < cutoff {
                try FileManager.default.removeItem(at: url)
            }
        }
    }

    private func files() throws -> [URL] {
        guard FileManager.default.fileExists(atPath: directory.path) else { return [] }
        return try FileManager.default.contentsOfDirectory(at: directory,
            includingPropertiesForKeys: [.isRegularFileKey, .contentModificationDateKey], options: [.skipsHiddenFiles])
            .filter { url in
                (url.lastPathComponent.hasPrefix("Safari-") && url.pathExtension == "plist"
                    || url.lastPathComponent.hasPrefix("Chrome-") && url.pathExtension == "json")
                    && (try? FileManager.default.attributesOfItem(atPath: url.path)[.type] as? FileAttributeType) == .typeRegular
            }
    }

    // Safari rewrites UUIDs and sync metadata even when the bookmark tree is unchanged.
    private static func bookmarkContent(_ node: [String: Any]) -> [String: Any] {
        var result: [String: Any] = [:]
        for key in ["Title", "URLString", "WebBookmarkType", "WebBookmarkIdentifier", "Identifier"] {
            if let value = node[key] as? String { result[key] = value }
        }
        if let uri = node["URIDictionary"] as? [String: Any], let title = uri["title"] as? String {
            result["title"] = title
        }
        if let children = node["Children"] as? [[String: Any]] {
            result["Children"] = children.map(bookmarkContent)
        }
        return result
    }
}
