import Darwin
import Foundation

/// Lazy native transport only. Encoding remains in VideoToolbox.
final class BrowserRTC: @unchecked Sendable {
    private typealias Event = @convention(c) (UnsafeMutableRawPointer?, Int32, UnsafePointer<CChar>?, UInt32) -> Void
    private let library: UnsafeMutableRawPointer
    private let gate = NSLock()
    private var peer: UnsafeMutableRawPointer?
    private let offerCall: @convention(c) (UnsafeMutableRawPointer?) -> Int32
    private let answerCall: @convention(c) (UnsafeMutableRawPointer?, UnsafePointer<CChar>?) -> Int32
    private let sendCall: @convention(c) (UnsafeMutableRawPointer?, UnsafePointer<UInt8>?, Int32, UInt32) -> Int32
    private let destroy: @convention(c) (UnsafeMutableRawPointer?) -> Void
    private let event: @Sendable (Int32, String?, UInt32) -> Void

    init(bind: String, event: @escaping @Sendable (Int32, String?, UInt32) -> Void) throws {
        guard #available(macOS 26.0, *) else { throw ProbeFailure("Bu WebRTC önizleme bileşeni macOS 26+ gerektiriyor; native Windows aktarımı kullanılabilir.") }
        guard let url = Bundle.main.privateFrameworksURL?.appendingPathComponent("libMacBridge.BrowserRTC.dylib"),
              let library = dlopen(url.path, RTLD_NOW | RTLD_LOCAL | RTLD_NODELETE) else {
            throw ProbeFailure("Tarayıcı WebRTC bileşeni bu pakette yok; browser-rtc derlemesini kontrol edin.")
        }
        func symbol<T>(_ name: String, _: T.Type) throws -> T {
            guard let address = dlsym(library, name) else { throw ProbeFailure("WebRTC köprü sürümü uyumsuz.") }
            return unsafeBitCast(address, to: T.self)
        }
        self.library = library; self.event = event
        let create = try symbol("MBRTCCreate", (@convention(c) (UnsafePointer<CChar>?, Event?, UnsafeMutableRawPointer?) -> UnsafeMutableRawPointer?).self)
        offerCall = try symbol("MBRTCOffer", (@convention(c) (UnsafeMutableRawPointer?) -> Int32).self)
        answerCall = try symbol("MBRTCAnswer", (@convention(c) (UnsafeMutableRawPointer?, UnsafePointer<CChar>?) -> Int32).self)
        sendCall = try symbol("MBRTCSend", (@convention(c) (UnsafeMutableRawPointer?, UnsafePointer<UInt8>?, Int32, UInt32) -> Int32).self)
        destroy = try symbol("MBRTCDestroy", (@convention(c) (UnsafeMutableRawPointer?) -> Void).self)
        let callback: Event = { context, kind, text, value in
            guard let context else { return }
            let owner = Unmanaged<BrowserRTC>.fromOpaque(context).takeUnretainedValue()
            owner.event(kind, text.map { String(cString: $0) }, value)
        }
        peer = bind.withCString { create($0, callback, Unmanaged.passUnretained(self).toOpaque()) }
        guard peer != nil else { throw ProbeFailure("Yerel WebRTC oturumu oluşturulamadı.") }
    }
    func offer() throws { try gate.withLock { guard let peer, offerCall(peer) == 0 else { throw ProbeFailure("WebRTC teklif oluşturulamadı.") } } }
    func answer(_ sdp: String) throws {
        try gate.withLock { guard let peer, sdp.utf8.count <= 65536, Self.localAnswer(sdp).withCString({ answerCall(peer, $0) }) == 0 else { throw ProbeFailure("WebRTC yanıtı reddedildi.") } }
    }
    static func isLocalIPv4(_ address: String) -> Bool {
        let fields = address.split(separator: ".", omittingEmptySubsequences: false)
        guard fields.count == 4 else { return false }
        let bytes = fields.compactMap { UInt8($0) }
        guard bytes.count == 4, zip(fields, bytes).allSatisfy({ String($0.1) == $0.0 }) else { return false }
        return bytes[0] == 127 || bytes[0] == 10 || (bytes[0] == 192 && bytes[1] == 168) || (bytes[0] == 172 && (16...31).contains(bytes[1]))
    }
    // Never let a remote SDP make this local-only sender probe arbitrary public endpoints.
    // Browser mDNS candidates are omitted; inbound local ICE checks can establish a peer-reflexive pair.
    static func localAnswer(_ sdp: String) -> String {
        sdp.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n").components(separatedBy: "\n").filter { line in
            guard line.hasPrefix("a=candidate:") else { return true }
            let fields = line.split(whereSeparator: \.isWhitespace)
            guard fields.count >= 8, fields[2].lowercased() == "udp", isLocalIPv4(String(fields[4])),
                  let port = UInt16(fields[5]), port > 0 else { return false }
            return true
        }.joined(separator: "\r\n")
    }
    func send(_ packet: Data, timestamp: UInt32) throws {
        try gate.withLock {
            guard let peer, packet.count > 32 else { throw ProbeFailure("WebRTC karesi geçersiz.") }
            let result = packet.withUnsafeBytes { bytes in
                sendCall(peer, bytes.baseAddress?.advanced(by: 32).assumingMemoryBound(to: UInt8.self), Int32(packet.count - 32), timestamp)
            }
            guard result == 0 else { throw ProbeFailure("WebRTC video gönderimi başarısız.") }
        }
    }
    func close() { gate.withLock { if let peer { destroy(peer); self.peer = nil } } }
    // The image stays mapped: upstream transport threads/global destructors can outlive a peer.
    deinit { if let peer { destroy(peer) } }
}
