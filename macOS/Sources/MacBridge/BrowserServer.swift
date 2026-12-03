import Foundation
import Network
import Security

/// Explicit developer session. No listener is created in normal app startup.
final class BrowserServer: @unchecked Sendable {
    let access: BrowserAccess
    let link: BrowserVideoLink
    var onRequest: (@Sendable (String, @escaping @Sendable (Bool) -> Void) -> Void)?
    private let queue = DispatchQueue(label: "local.macbridge.browser-http")
    private let pageListener: NWListener
    private let videoListener: NWListener
    private var requests: [ObjectIdentifier: NWConnection] = [:]
    private var candidate: NWConnection?
    private var accepted = false
    private var stopped = false
    private var startupWaiters: [ObjectIdentifier: CheckedContinuation<Void, any Error>] = [:]

    init(access: BrowserAccess, identity: SecIdentity? = nil) throws {
        self.access = access
        self.link = BrowserVideoLink(rtc: access.rtc, bind: access.bind)
        let socketQueue = link.queue
        func parameters(webSocket: Bool) throws -> NWParameters {
            let tcp = NWProtocolTCP.Options(); tcp.noDelay = true
            let tls: NWProtocolTLS.Options?
            if access.tls {
                guard let identity, let local = sec_identity_create(identity) else { throw ProbeFailure("HTTPS kimliği bulunamadı.") }
                let options = NWProtocolTLS.Options()
                sec_protocol_options_set_local_identity(options.securityProtocolOptions, local)
                sec_protocol_options_set_min_tls_protocol_version(options.securityProtocolOptions, .TLSv12)
                tls = options
            } else { tls = nil }
            let result = NWParameters(tls: tls, tcp: tcp)
            result.requiredLocalEndpoint = .hostPort(host: NWEndpoint.Host(access.bind), port: .any)
            result.allowLocalEndpointReuse = true
            if webSocket {
                let options = NWProtocolWebSocket.Options()
                options.maximumMessageSize = access.rtc ? 65536 : 12
                options.autoReplyPing = true
                options.setClientRequestHandler(socketQueue) { protocols, headers in
                    let allowed = access.authorizes(protocols: protocols, headers: headers)
                    print("browser-handshake allowed=\(allowed)"); fflush(stdout)
                    return NWProtocolWebSocket.Response(status: allowed ? .accept : .reject,
                                                 subprotocol: "macbridge-v1")
                }
                result.defaultProtocolStack.applicationProtocols.insert(options, at: 0)
            }
            return result
        }
        pageListener = try NWListener(using: parameters(webSocket: false), on: NWEndpoint.Port(rawValue: access.pagePort)!)
        videoListener = try NWListener(using: parameters(webSocket: true), on: NWEndpoint.Port(rawValue: access.videoPort)!)
    }

    func start() async throws {
        pageListener.newConnectionHandler = { [weak self] in self?.serve($0) }
        videoListener.newConnectionHandler = { [weak self] in self?.accept($0) }
        // Bounded unauthenticated work for this explicit experimental session.
        pageListener.newConnectionLimit = 64
        videoListener.newConnectionLimit = access.rtc ? 5 : 16
        try await withThrowingTaskGroup(of: Void.self) { group in
            for listener in [pageListener, videoListener] {
                group.addTask { [self] in try await startListener(listener) }
            }
            do { try await group.waitForAll() }
            catch { stop(); throw error }
        }
    }

    private func startListener(_ listener: NWListener) async throws {
        try await withCheckedThrowingContinuation { continuation in
            queue.async { [self] in
                let id = ObjectIdentifier(listener)
                startupWaiters[id] = continuation
                listener.stateUpdateHandler = { [weak self] state in
                    guard let self else { return }
                    let result: Result<Void, any Error>
                    switch state {
                    case .ready: result = .success(())
                    case .failed(let error): result = .failure(error)
                    case .cancelled: result = .failure(CancellationError())
                    default: return
                    }
                    listener.stateUpdateHandler = nil
                    startupWaiters.removeValue(forKey: id)?.resume(with: result)
                }
                listener.start(queue: queue)
                queue.asyncAfter(deadline: .now() + 10) { [weak self] in
                    guard let continuation = self?.startupWaiters.removeValue(forKey: id) else { return }
                    listener.stateUpdateHandler = nil; listener.cancel()
                    continuation.resume(throwing: ProbeFailure("Tarayıcı dinleyicisi hazırlanamadı."))
                }
            }
        }
    }

    private func accept(_ connection: NWConnection) {
        guard !stopped, candidate == nil, !accepted else { connection.cancel(); return }
        candidate = connection
        connection.stateUpdateHandler = { [weak self, weak connection] state in
            guard let self, let connection else { return }
            queue.async { [self, connection] in
                switch state {
                case .ready:
                    connection.receiveMessage { [weak self, weak connection] data, context, complete, error in
                        guard let self, let connection else { return }
                        let metadata = context?.protocolMetadata(definition: NWProtocolWebSocket.definition) as? NWProtocolWebSocket.Metadata
                        queue.async { [self] in
                            guard !stopped, candidate === connection, !accepted else { connection.cancel(); return }
                            guard error == nil, complete, metadata?.opcode == .binary, data == Data("MBV1".utf8) else {
                                candidate = nil; connection.cancel(); return
                            }
                            accepted = true; videoListener.cancel()
                            if let onRequest {
                                onRequest(connection.endpoint.debugDescription) { [weak self] approved in
                                    guard let self else { return }
                                    if approved { link.queue.async { [link] in link.attach(connection) } }
                                    else { link.close("Tarayıcı bağlantısı Mac’te reddedildi."); connection.cancel() }
                                }
                            } else if access.rtc {
                                link.close("Mac bağlantı onayı yapılandırılmadı."); connection.cancel()
                            } else { link.queue.async { [link] in link.attach(connection) } }
                        }
                    }
                case .failed, .cancelled:
                    guard candidate === connection else { return }
                    if accepted { link.close() }
                    else { candidate = nil }
                default: break
                }
            }
        }
        connection.start(queue: link.queue)
        queue.asyncAfter(deadline: .now() + 10) { [weak self, weak connection] in
            guard let self, !accepted else { return }
            connection?.cancel()
        }
    }

    private func serve(_ connection: NWConnection) {
        guard !stopped, requests.count < 8 else { connection.cancel(); return }
        let id = ObjectIdentifier(connection)
        requests[id] = connection
        connection.start(queue: queue)
        queue.asyncAfter(deadline: .now() + 5) { [weak self, weak connection] in
            connection?.cancel(); self?.requests[id] = nil
        }
        read(connection, accumulated: Data())
    }

    private func read(_ connection: NWConnection, accumulated: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 8192 - accumulated.count) { [weak self] data, _, complete, error in
            guard let self, !stopped else { connection.cancel(); return }
            var bytes = accumulated
            if let data { bytes.append(data) }
            guard error == nil, bytes.count <= 8192 else { end(connection); return }
            if bytes.range(of: Data("\r\n\r\n".utf8)) == nil {
                guard !complete, bytes.count < 8192 else { end(connection); return }
                read(connection, accumulated: bytes); return
            }
            guard let path = Self.requestPath(bytes, expectedHost: "\(access.host):\(access.pagePort)") else { end(connection); return }
            do {
                let body: Data
                let mime: String
                if path == "/config.json" {
                    body = try JSONSerialization.data(withJSONObject: ["socketURL": access.socketURL, "rtc": access.rtc, "diagnostics": DeveloperTools.isEnabled]); mime = "application/json"
                } else {
                    let names = ["/": "index.html", "/decoder.js": "decoder.js", "/main.js": "main.js", "/rtc.js": "rtc.js"]
                    guard let name = names[path], let url = Bundle.module.url(forResource: name, withExtension: nil, subdirectory: "BrowserAssets") else { end(connection); return }
                    body = try Data(contentsOf: url)
                    mime = name.hasSuffix(".html") ? "text/html; charset=utf-8" : "text/javascript; charset=utf-8"
                }
                let csp = "default-src 'none'; script-src 'self'; worker-src 'self'; connect-src 'self' \(access.socketURL); style-src 'unsafe-inline'; base-uri 'none'; frame-ancestors 'none'"
                let header = "HTTP/1.1 200 OK\r\nContent-Type: \(mime)\r\nContent-Length: \(body.count)\r\nConnection: close\r\nCache-Control: no-store\r\nReferrer-Policy: no-referrer\r\nX-Content-Type-Options: nosniff\r\nContent-Security-Policy: \(csp)\r\n\r\n"
                connection.send(content: Data(header.utf8) + body, completion: .contentProcessed { [weak self] _ in
                    self?.end(connection)
                })
            } catch { end(connection) }
        }
    }

    static func requestPath(_ data: Data, expectedHost: String) -> String? {
        guard data.count <= 8192, let text = String(data: data, encoding: .utf8), text.hasSuffix("\r\n\r\n") else { return nil }
        let lines = text.components(separatedBy: "\r\n")
        let first = lines[0].split(separator: " ")
        guard first.count == 3, first[0] == "GET", first[2] == "HTTP/1.1", ["/", "/config.json", "/decoder.js", "/main.js", "/rtc.js"].contains(String(first[1])) else { return nil }
        let headers = lines.dropFirst().filter { !$0.isEmpty }.map { $0.split(separator: ":", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) } }
        guard headers.allSatisfy({ $0.count == 2 }),
              headers.filter({ $0[0].lowercased() == "host" }).map({ $0[1] }) == [expectedHost],
              !headers.contains(where: { ["transfer-encoding", "content-length"].contains($0[0].lowercased()) }) else { return nil }
        return String(first[1])
    }

    private func end(_ connection: NWConnection) { connection.cancel(); requests[ObjectIdentifier(connection)] = nil }
    func stop() {
        link.close()
        queue.async { [self] in
            stopped = true
            for waiter in startupWaiters.values { waiter.resume(throwing: CancellationError()) }
            startupWaiters.removeAll()
            pageListener.cancel(); videoListener.cancel(); candidate?.cancel(); candidate = nil
            for connection in requests.values { connection.cancel() }
            requests.removeAll()
        }
    }
}
