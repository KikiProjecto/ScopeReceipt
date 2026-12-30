import Foundation
import SwiftData
import ScopeReceiptCore

@MainActor
enum AppStorageFactory {
    private static let unsafeStorageMessage = "App-managed record storage is unexpectedly linked or unavailable."
    private static let storeFiles = ["records.store", "records.store-wal", "records.store-shm", "records.store-journal"]

    static func makeStore() throws -> JobStore {
        let testing = ProcessInfo.processInfo.arguments.contains("--uitest-memory")
        let support: URL
        if testing {
            support = FileManager.default.temporaryDirectory.appendingPathComponent("ScopeReceipt-UI-\(UUID())")
        } else {
            support = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
                .appendingPathComponent("ScopeReceipt", isDirectory: true)
        }
        try ProtectedFiles.ensureRealDirectory(support, message: Self.unsafeStorageMessage)
        if !testing {
            // Validate existing app-owned storage before SwiftData opens it, without ever resetting records.
            try ProtectedFiles.validateTree(at: support, message: Self.unsafeStorageMessage)
            for name in Self.storeFiles {
                let file = support.appendingPathComponent(name)
                if ProtectedFiles.entryExists(file), ProtectedFiles.realFileSize(file) == nil {
                    throw ScopeError.invalid(Self.unsafeStorageMessage)
                }
            }
        }
        let schema = Schema([StoredJob.self, DeletionTask.self])
        let configuration: ModelConfiguration
        if testing {
            configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        } else {
            configuration = ModelConfiguration("ScopeReceipt", schema: schema, url: support.appendingPathComponent("records.store"), cloudKitDatabase: .none)
        }
        let container = try ModelContainer(for: schema, configurations: [configuration])
        try protectTopLevelEntries(in: support)
        return try JobStore(container: container, mediaRoot: support.appendingPathComponent("Media"), exportRoot: support.appendingPathComponent("Exports"))
    }

    /// Protects the directory and its real regular files. Directories are handled by their own
    /// protection attribute; links and special entries fail without touching stored records.
    private static func protectTopLevelEntries(in support: URL) throws {
        try ProtectedFiles.requireRealDirectory(support, message: Self.unsafeStorageMessage)
        try ProtectedFiles.protect(support)
        let entries: [URL]
        do {
            entries = try FileManager.default.contentsOfDirectory(at: support, includingPropertiesForKeys: nil)
        } catch {
            throw ScopeError.invalid(Self.unsafeStorageMessage)
        }
        for entry in entries {
            if ProtectedFiles.isRealDirectory(entry) { continue }
            guard ProtectedFiles.realFileSize(entry) != nil else {
                throw ScopeError.invalid(Self.unsafeStorageMessage)
            }
            try ProtectedFiles.protect(entry)
        }
    }
}
