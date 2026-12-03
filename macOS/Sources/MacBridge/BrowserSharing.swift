import AppKit
import Darwin
import Observation

@MainActor
@Observable
final class BrowserSharing {
    let session: DisplaySession
    private(set) var url: String?
    private(set) var isActive = false
    private(set) var isStarting = false
    private(set) var errorMessage: String?
    private(set) var requestSource: String?
    @ObservationIgnored private var answerRequest: (@Sendable (Bool) -> Void)?
    @ObservationIgnored private var server: BrowserServer?
    @ObservationIgnored private var operation: Task<Void, Never>?
    @ObservationIgnored private var stopping = false
    @ObservationIgnored private var captureRequested = false
    init(session: DisplaySession) { self.session = session }

    func start() {
        guard !isActive, !isStarting, !stopping, !session.browserListenerActive, !session.hasDisplay, !session.isBusy, session.canStartSession else { return }
        guard #available(macOS 26.0, *) else {
            errorMessage = "Bu tarayıcı önizlemesi macOS 26+ gerektiriyor. Uygulama ile bağlantıyı kullanabilirsin."
            return
        }
        isStarting = true; errorMessage = nil; captureRequested = false
        operation = Task { [self] in
            defer { isStarting = false }
            do {
                let host = try Self.localAddress()
                let access = try BrowserAccess(arguments: ["--browser-webrtc", "--browser-bind=\(host)", "--browser-host=\(host)"], token: BrowserAccess.randomJoinCode())
                let server = try BrowserServer(access: access)
                self.server = server; isActive = true; session.browserListenerActive = true
                server.onRequest = { [weak self] source, answer in
                    Task { @MainActor in
                        guard let self, self.isActive else { answer(false); return }
                        self.requestSource = source; self.answerRequest = answer
                        NSApplication.shared.activate()
                        NSApplication.shared.windows.first(where: { $0.identifier?.rawValue == "control" })?.makeKeyAndOrderFront(nil)
                    }
                }
                try await server.start()
                try Task.checkCancellation()
                url = access.pageURL
                try await server.link.waitUntilReady()
                try Task.checkCancellation()
                session.browserDidStop = { [weak self] in Task { await self?.stop() } }
                captureRequested = true
                session.startBrowserStreaming(link: server.link, durationSeconds: nil, prepareDisplay: { _ in })
            } catch {
                if !(error is CancellationError) { errorMessage = error.localizedDescription }
                Task { await self.stop() }
            }
        }
    }
    func answer(_ approved: Bool) {
        let reply = answerRequest; answerRequest = nil; requestSource = nil
        reply?(approved)
    }
    func stop() async {
        guard !stopping else { return }
        stopping = true
        answer(false)
        let closing = server
        let owned = closing != nil
        server?.stop(); server = nil; url = nil
        let task = operation; operation = nil; task?.cancel()
        await task?.value
        await closing?.link.waitUntilClosed()
        if owned {
            await session.stop()
            if captureRequested, errorMessage == nil { errorMessage = session.streamError ?? session.experiment.errorMessage }
        }
        session.browserListenerActive = false
        isActive = false; isStarting = false; stopping = false; captureRequested = false
    }

    static func localAddress() throws -> String {
        var list: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&list) == 0 else { throw ProbeFailure("Yerel ağ adresi okunamadı.") }
        defer { freeifaddrs(list) }
        var current = list
        var addresses: [(String, String)] = []
        while let entry = current {
            defer { current = entry.pointee.ifa_next }
            guard let address = entry.pointee.ifa_addr, address.pointee.sa_family == UInt8(AF_INET),
                  entry.pointee.ifa_flags & UInt32(IFF_UP) != 0 else { continue }
            let name = String(cString: entry.pointee.ifa_name)
            guard name.hasPrefix("en") else { continue }
            var buffer = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            guard getnameinfo(address, socklen_t(address.pointee.sa_len), &buffer, socklen_t(buffer.count), nil, 0, NI_NUMERICHOST) == 0 else { continue }
            let host = String(decoding: buffer.prefix(while: { $0 != 0 }).map { UInt8(bitPattern: $0) }, as: UTF8.self)
            if (try? BrowserAccess(arguments: ["--browser-webrtc", "--browser-bind=\(host)", "--browser-host=\(host)"], token: "123456")) != nil {
                addresses.append((name, host))
            }
        }
        guard let host = addresses.sorted(by: { $0.0 < $1.0 }).first?.1 else { throw ProbeFailure("Wi-Fi/Ethernet üzerinde özel IPv4 adresi bulunamadı.") }
        return host
    }
}
