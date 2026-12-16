import XCTest
@testable import PadSwitchCore

final class InstallLocalCLITests: XCTestCase {
    private var root: URL!
    private var bundled: URL!
    private var directory: URL!
    private var installed: URL { directory.appendingPathComponent("padswitch-cli") }

    override func setUpWithError() throws {
        root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        directory = root.appendingPathComponent(".padswitch")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        bundled = root.appendingPathComponent("bundled-cli")
        try Data("new".utf8).write(to: bundled)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: root)
    }

    private func setUpRemoteSide(existingCLI: String?) throws {
        try Data("#!/bin/sh".utf8).write(to: directory.appendingPathComponent("rc"))
        if let existingCLI {
            try Data(existingCLI.utf8).write(to: installed)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: installed.path)
        }
    }

    func testReplacesOutdatedCLIWithExecutableBundledCopy() throws {
        try setUpRemoteSide(existingCLI: "old")

        XCTAssertTrue(try SetupManager.installLocalCLI(from: bundled, into: directory))

        XCTAssertEqual(try Data(contentsOf: installed), Data("new".utf8))
        XCTAssertTrue(FileManager.default.isExecutableFile(atPath: installed.path))
    }

    func testLeavesUpToDateCLIUntouched() throws {
        try setUpRemoteSide(existingCLI: "new")

        XCTAssertFalse(try SetupManager.installLocalCLI(from: bundled, into: directory))
    }

    func testInstallsMissingCLIWhenThisMacWasSetUpByThePartner() throws {
        try setUpRemoteSide(existingCLI: nil)

        XCTAssertTrue(try SetupManager.installLocalCLI(from: bundled, into: directory))
        XCTAssertTrue(FileManager.default.isExecutableFile(atPath: installed.path))
    }

    func testDoesNothingWhenThisMacWasNeverSetUpByThePartner() throws {
        XCTAssertFalse(try SetupManager.installLocalCLI(from: bundled, into: directory))
        XCTAssertFalse(FileManager.default.fileExists(atPath: installed.path))
    }
}
