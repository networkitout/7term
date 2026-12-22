import Foundation
import Testing
@testable import SevenTermCore

@Suite struct HostOrderTests {
    private func add(_ name: String, to library: HostLibrary, folder: String? = nil) throws -> String {
        var draft = HostDraft()
        draft.name = name
        draft.hostname = "\(name).example"
        draft.folderId = folder
        return try library.save(draft).id
    }

    /// The names the sidebar lists directly in a folder.
    private func names(_ library: HostLibrary, in folder: String? = nil) throws -> [String] {
        var nodes = HostTree.build(folders: try library.folders(), entries: try library.entries())
        if let folder { nodes = nodes.first { $0.id == folder }?.children ?? [] }
        return nodes.compactMap { if case .host(let entry) = $0 { entry.host.name } else { nil } }
    }

    private func abcd() throws -> (library: HostLibrary, ids: [String]) {
        let library = try HostLibrary.inMemory()
        return (library, try ["a", "b", "c", "d"].map { try add($0, to: library) })
    }

    @Test func placesAboveAnotherHost() throws {
        let (library, ids) = try abcd()
        try library.placeHost(id: ids[3], inFolder: nil, before: ids[1])
        #expect(try names(library) == ["a", "d", "b", "c"])
        try library.placeHost(id: ids[0], inFolder: nil, before: ids[2])
        #expect(try names(library) == ["d", "b", "a", "c"])
    }

    @Test func placesAtTheEnd() throws {
        let (library, ids) = try abcd()
        try library.placeHost(id: ids[0], inFolder: nil, before: nil)
        #expect(try names(library) == ["b", "c", "d", "a"])
    }

    @Test func placingWhereItAlreadyIsKeepsTheOrder() throws {
        let (library, ids) = try abcd()
        try library.placeHost(id: ids[1], inFolder: nil, before: ids[2])
        #expect(try names(library) == ["a", "b", "c", "d"])
        try library.placeHost(id: ids[1], inFolder: nil, before: ids[1])
        #expect(try names(library) == ["a", "b", "c", "d"])
    }

    @Test func newHostsGoAfterThePlacedOnesByName() throws {
        let (library, ids) = try abcd()
        try library.placeHost(id: ids[3], inFolder: nil, before: ids[0])
        _ = try add("b2", to: library)
        _ = try add("a2", to: library)
        #expect(try names(library) == ["d", "a", "b", "c", "a2", "b2"])
        // Placing next to one that has no place yet keeps what's on screen.
        try library.placeHost(id: ids[0], inFolder: nil, before: nil)
        #expect(try names(library) == ["d", "b", "c", "a2", "b2", "a"])
    }

    @Test func placesIntoAnotherFolderAndLeavesOthersAlone() throws {
        let (library, ids) = try abcd()
        let folder = try library.createFolder(name: "Lab", parentId: nil).id
        let x = try add("x", to: library, folder: folder)
        _ = try add("y", to: library, folder: folder)
        try library.placeHost(id: x, inFolder: folder, before: nil)
        try library.placeHost(id: ids[2], inFolder: folder, before: x)
        #expect(try names(library, in: folder) == ["y", "c", "x"])
        #expect(try names(library) == ["a", "b", "d"])
    }

    @Test func movingToAFolderForgetsTheOldPlace() throws {
        let (library, ids) = try abcd()
        let folder = try library.createFolder(name: "Lab", parentId: nil).id
        _ = try add("z", to: library, folder: folder)
        try library.placeHost(id: ids[3], inFolder: nil, before: ids[0])
        try library.moveHost(id: ids[3], toFolder: folder)
        try library.moveHost(id: ids[0], toFolder: folder)
        #expect(try names(library, in: folder) == ["a", "d", "z"])
    }

    @Test func editingAHostKeepsItsPlace() throws {
        let (library, ids) = try abcd()
        try library.placeHost(id: ids[3], inFolder: nil, before: ids[0])
        var draft = HostDraft(entry: try #require(try library.entries().first { $0.id == ids[3] }))
        draft.name = "zz"
        try library.save(draft, id: ids[3])
        #expect(try names(library) == ["zz", "a", "b", "c"])
    }

    @Test func sortByNameForgetsTheOrder() throws {
        let (library, ids) = try abcd()
        try library.placeHost(id: ids[3], inFolder: nil, before: ids[0])
        try library.sortHostsByName(inFolder: nil)
        #expect(try names(library) == ["a", "b", "c", "d"])
    }

    @Test func missingHostOrFolder() throws {
        let (library, ids) = try abcd()
        try library.placeHost(id: "gone", inFolder: nil, before: ids[0])
        #expect(try names(library) == ["a", "b", "c", "d"])
        #expect(throws: HostLibraryError.folderNotFound) {
            try library.placeHost(id: ids[0], inFolder: "gone", before: nil)
        }
    }

    @Test func backupKeepsTheOrder() throws {
        let (library, ids) = try abcd()
        try library.placeHost(id: ids[3], inFolder: nil, before: ids[1])
        let snapshot = BackupSnapshot(
            appVersion: "1", hosts: try library.entries(), folders: [],
            settings: .init(paletteID: "p", fontFamily: nil, fontSize: 12), importedPalettes: []
        )
        let restored = try HostLibrary.inMemory()
        try restored.restore(try BackupSnapshot.decode(try snapshot.encoded()).hosts)
        #expect(try names(restored) == ["a", "d", "b", "c"])
    }
}
