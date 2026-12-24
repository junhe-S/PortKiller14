import Foundation
import Testing
@testable import PortKiller

/**
 * Real-process tests: start throwaway HTTP servers, find them with the scanner,
 * kill one, and check that only that process is gone.
 */
@Suite(.serialized)
struct PortScannerKillTests {

    private func startServer(port: Int) throws -> Process {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/python3")
        p.arguments = ["-m", "http.server", String(port), "--bind", "127.0.0.1"]
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        try p.run()
        return p
    }

    /// Polls the scanner until `port` is listed by `pid` (or the timeout passes).
    private func waitForListing(_ scanner: PortScanner, port: Int, pid: Int, timeout: TimeInterval = 8) async -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if await scanner.scanPorts().contains(where: { $0.port == port && $0.pid == pid }) { return true }
            try? await Task.sleep(for: .milliseconds(250))
        }
        return false
    }

    private func waitForExit(_ p: Process, timeout: TimeInterval = 3) async -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while p.isRunning && Date() < deadline { try? await Task.sleep(for: .milliseconds(100)) }
        return !p.isRunning
    }

    @Test("Scan finds a server and graceful kill frees the port")
    func scanFindsAndGracefulKillFreesPort() async throws {
        let scanner = PortScanner()
        let server = try startServer(port: 8765)
        defer { if server.isRunning { server.terminate() } }
        let pid = Int(server.processIdentifier)

        #expect(await waitForListing(scanner, port: 8765, pid: pid))
        #expect(await scanner.killProcessGracefully(pid: pid))
        #expect(await waitForExit(server))
        #expect(await !scanner.scanPorts().contains(where: { $0.port == 8765 }))
    }

    @Test("Killing one server leaves another one running")
    func killDoesNotTouchOtherProcess() async throws {
        let scanner = PortScanner()
        let target = try startServer(port: 8765)
        let bystander = try startServer(port: 8766)
        defer {
            if target.isRunning { target.terminate() }
            if bystander.isRunning { bystander.terminate() }
        }
        let targetPid = Int(target.processIdentifier)
        let bystanderPid = Int(bystander.processIdentifier)

        #expect(await waitForListing(scanner, port: 8765, pid: targetPid))
        #expect(await waitForListing(scanner, port: 8766, pid: bystanderPid))

        _ = await scanner.killProcessGracefully(pid: targetPid)
        #expect(await waitForExit(target))

        #expect(bystander.isRunning)
        #expect(await scanner.scanPorts().contains(where: { $0.port == 8766 && $0.pid == bystanderPid }))
    }
}
