import Foundation
import Testing
@testable import ScopeReceiptCore
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

struct ProtectedFilesTests {
    private let message = "App-managed test storage is unexpectedly linked or unavailable."

    private func base() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("ScopeReceipt-protected-\(UUID())")
    }

    private func makeDirectory(_ url: URL) throws {
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    private func expectInvalid(_ body: () throws -> Void) {
        do {
            try body()
            Issue.record("Expected ScopeError.invalid")
        } catch let error as ScopeError {
            #expect(error == .invalid(message))
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }

    private func makeFIFO(_ url: URL) throws {
        let result = url.withUnsafeFileSystemRepresentation { path in
            path.map { mkfifo($0, 0o600) } ?? -1
        }
        #expect(result == 0)
    }

    @Test func metadataHelpersRecognizeRealEntriesLinksAndSpecialFiles() throws {
        let root = base(); defer { try? FileManager.default.removeItem(at: root) }
        try makeDirectory(root)
        let file = root.appendingPathComponent("file")
        try Data([1, 2, 3]).write(to: file)
        let directory = root.appendingPathComponent("directory")
        try makeDirectory(directory)
        let fileLink = root.appendingPathComponent("file-link")
        try FileManager.default.createSymbolicLink(at: fileLink, withDestinationURL: file)
        let directoryLink = root.appendingPathComponent("directory-link")
        try FileManager.default.createSymbolicLink(at: directoryLink, withDestinationURL: directory)
        let dangling = root.appendingPathComponent("dangling")
        try FileManager.default.createSymbolicLink(at: dangling, withDestinationURL: root.appendingPathComponent("missing"))
        let missing = root.appendingPathComponent("missing")
        let fifo = root.appendingPathComponent("fifo")
        try makeFIFO(fifo)

        #expect(ProtectedFiles.entryExists(file))
        #expect(ProtectedFiles.entryExists(directory))
        #expect(ProtectedFiles.entryExists(fileLink))
        #expect(ProtectedFiles.entryExists(directoryLink))
        #expect(ProtectedFiles.entryExists(dangling))
        #expect(ProtectedFiles.entryExists(fifo))
        #expect(!ProtectedFiles.entryExists(missing))

        #expect(ProtectedFiles.isRealDirectory(directory))
        #expect(!ProtectedFiles.isRealDirectory(file))
        #expect(!ProtectedFiles.isRealDirectory(fileLink))
        #expect(!ProtectedFiles.isRealDirectory(directoryLink))
        #expect(!ProtectedFiles.isRealDirectory(dangling))
        #expect(!ProtectedFiles.isRealDirectory(fifo))
        #expect(!ProtectedFiles.isRealDirectory(missing))

        #expect(ProtectedFiles.realFileSize(file) == 3)
        #expect(ProtectedFiles.realFileSize(directory) == nil)
        #expect(ProtectedFiles.realFileSize(fileLink) == nil)
        #expect(ProtectedFiles.realFileSize(directoryLink) == nil)
        #expect(ProtectedFiles.realFileSize(dangling) == nil)
        #expect(ProtectedFiles.realFileSize(fifo) == nil)
        #expect(ProtectedFiles.realFileSize(missing) == nil)
    }

    @Test func realDirectoryRequirementsRejectMissingLinksAndNonDirectories() throws {
        let root = base(); defer { try? FileManager.default.removeItem(at: root) }
        try makeDirectory(root)
        let directory = root.appendingPathComponent("directory")
        try makeDirectory(directory)
        let file = root.appendingPathComponent("file")
        try Data([1]).write(to: file)
        let directoryLink = root.appendingPathComponent("directory-link")
        try FileManager.default.createSymbolicLink(at: directoryLink, withDestinationURL: directory)
        let dangling = root.appendingPathComponent("dangling")
        try FileManager.default.createSymbolicLink(at: dangling, withDestinationURL: root.appendingPathComponent("missing"))
        let fifo = root.appendingPathComponent("fifo")
        try makeFIFO(fifo)

        try ProtectedFiles.requireRealDirectory(directory, message: message)
        expectInvalid { try ProtectedFiles.requireRealDirectory(root.appendingPathComponent("missing"), message: message) }
        expectInvalid { try ProtectedFiles.requireRealDirectory(file, message: message) }
        expectInvalid { try ProtectedFiles.requireRealDirectory(directoryLink, message: message) }
        expectInvalid { try ProtectedFiles.requireRealDirectory(dangling, message: message) }
        expectInvalid { try ProtectedFiles.requireRealDirectory(fifo, message: message) }
    }

    @Test func ensureRealDirectoryCreatesMissingPathsAndRefusesUnsafeLeaves() throws {
        let root = base(); defer { try? FileManager.default.removeItem(at: root) }
        let nested = root.appendingPathComponent("nested/deeper")
        try ProtectedFiles.ensureRealDirectory(nested, message: message)
        #expect(ProtectedFiles.isRealDirectory(nested))
        try ProtectedFiles.ensureRealDirectory(nested, message: message)

        let external = root.appendingPathComponent("external")
        try makeDirectory(external)
        let sentinel = external.appendingPathComponent("sentinel.txt")
        try Data([0xA5]).write(to: sentinel)
        let linked = root.appendingPathComponent("linked")
        try FileManager.default.createSymbolicLink(at: linked, withDestinationURL: external)
        let file = root.appendingPathComponent("file")
        try Data([7]).write(to: file)
        let dangling = root.appendingPathComponent("dangling")
        try FileManager.default.createSymbolicLink(at: dangling, withDestinationURL: root.appendingPathComponent("missing"))
        let fifo = root.appendingPathComponent("fifo")
        try makeFIFO(fifo)

        expectInvalid { try ProtectedFiles.ensureRealDirectory(linked, message: message) }
        expectInvalid { try ProtectedFiles.ensureRealDirectory(file, message: message) }
        expectInvalid { try ProtectedFiles.ensureRealDirectory(dangling, message: message) }
        expectInvalid { try ProtectedFiles.ensureRealDirectory(fifo, message: message) }
        #expect(try FileManager.default.destinationOfSymbolicLink(atPath: linked.path) == external.path)
        #expect(try Data(contentsOf: sentinel) == Data([0xA5]))
        #expect(try Data(contentsOf: file) == Data([7]))
        #expect((try? FileManager.default.destinationOfSymbolicLink(atPath: dangling.path)) != nil)
    }

    @Test func treeValidationAcceptsRealNestedEntriesAndRejectsLinksOrSpecialEntries() throws {
        let root = base(); defer { try? FileManager.default.removeItem(at: root) }
        try makeDirectory(root)
        let nested = root.appendingPathComponent("nested/.hidden")
        try makeDirectory(nested)
        try Data([1, 2]).write(to: root.appendingPathComponent("records.store"))
        try Data([3]).write(to: nested.appendingPathComponent("note"))
        try ProtectedFiles.validateTree(at: root, message: message)

        let external = root.appendingPathComponent("external")
        try makeDirectory(external)
        let sentinel = external.appendingPathComponent("sentinel.txt")
        try Data([0xA5]).write(to: sentinel)
        let fileLink = root.appendingPathComponent("file-link")
        try FileManager.default.createSymbolicLink(at: fileLink, withDestinationURL: root.appendingPathComponent("records.store"))
        expectInvalid { try ProtectedFiles.validateTree(at: root, message: message) }
        try FileManager.default.removeItem(at: fileLink)

        let directoryLink = nested.appendingPathComponent("directory-link")
        try FileManager.default.createSymbolicLink(at: directoryLink, withDestinationURL: external)
        expectInvalid { try ProtectedFiles.validateTree(at: root, message: message) }
        try FileManager.default.removeItem(at: directoryLink)

        let dangling = nested.appendingPathComponent("dangling")
        try FileManager.default.createSymbolicLink(at: dangling, withDestinationURL: root.appendingPathComponent("missing"))
        expectInvalid { try ProtectedFiles.validateTree(at: root, message: message) }
        try FileManager.default.removeItem(at: dangling)

        let fifo = nested.appendingPathComponent("fifo")
        try makeFIFO(fifo)
        expectInvalid { try ProtectedFiles.validateTree(at: root, message: message) }
        try FileManager.default.removeItem(at: fifo)

        try ProtectedFiles.validateTree(at: root, message: message)
        #expect(try Data(contentsOf: sentinel) == Data([0xA5]))

        expectInvalid { try ProtectedFiles.validateTree(at: root.appendingPathComponent("missing"), message: message) }
        let rootFile = root.appendingPathComponent("root-file")
        try Data([9]).write(to: rootFile)
        expectInvalid { try ProtectedFiles.validateTree(at: rootFile, message: message) }
        let rootLink = root.appendingPathComponent("root-link")
        try FileManager.default.createSymbolicLink(at: rootLink, withDestinationURL: external)
        expectInvalid { try ProtectedFiles.validateTree(at: rootLink, message: message) }
    }

    @Test func cleanupTargetsValidateAncestorsAndReturnLinkLeavesWithoutFollowingThem() throws {
        let root = base(); defer { try? FileManager.default.removeItem(at: root) }
        try makeDirectory(root)
        let parent = root.appendingPathComponent("parent")
        let target = parent.appendingPathComponent("target")
        let missingTarget = parent.appendingPathComponent("missing")
        let nestedAncestors = [root, parent]
        #expect(try ProtectedFiles.cleanupTarget(target, ancestors: nestedAncestors, message: message) == nil)
        try makeDirectory(target)

        #expect(try ProtectedFiles.cleanupTarget(target, ancestors: nestedAncestors, message: message) == target)
        #expect(try ProtectedFiles.cleanupTarget(missingTarget, ancestors: nestedAncestors, message: message) == nil)
        #expect(try ProtectedFiles.cleanupTarget(root.appendingPathComponent("absent/target"),
                                                 ancestors: [root, root.appendingPathComponent("absent")],
                                                 message: message) == nil)

        let external = root.appendingPathComponent("external")
        try makeDirectory(external)
        let sentinel = external.appendingPathComponent("sentinel.txt")
        try Data([0xA5]).write(to: sentinel)
        let leafLink = parent.appendingPathComponent("leaf-link")
        try FileManager.default.createSymbolicLink(at: leafLink, withDestinationURL: external)
        #expect(try ProtectedFiles.cleanupTarget(leafLink, ancestors: nestedAncestors, message: message) == leafLink)
        #expect(try FileManager.default.destinationOfSymbolicLink(atPath: leafLink.path) == external.path)
        #expect(try Data(contentsOf: sentinel) == Data([0xA5]))

        let linkedAncestor = root.appendingPathComponent("linked-ancestor")
        try FileManager.default.createSymbolicLink(at: linkedAncestor, withDestinationURL: external)
        expectInvalid {
            _ = try ProtectedFiles.cleanupTarget(linkedAncestor.appendingPathComponent("sentinel.txt"),
                                                 ancestors: [root, linkedAncestor], message: message)
        }
        let danglingAncestor = root.appendingPathComponent("dangling-ancestor")
        try FileManager.default.createSymbolicLink(at: danglingAncestor, withDestinationURL: root.appendingPathComponent("missing"))
        expectInvalid {
            _ = try ProtectedFiles.cleanupTarget(danglingAncestor.appendingPathComponent("target"),
                                                 ancestors: [root, danglingAncestor], message: message)
        }
        let fileAncestor = root.appendingPathComponent("file-ancestor")
        try Data([1]).write(to: fileAncestor)
        expectInvalid {
            _ = try ProtectedFiles.cleanupTarget(fileAncestor.appendingPathComponent("target"),
                                                 ancestors: [root, fileAncestor], message: message)
        }
        #expect(try Data(contentsOf: sentinel) == Data([0xA5]))
    }
}
