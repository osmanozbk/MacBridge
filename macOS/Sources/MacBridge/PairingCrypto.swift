import Darwin
import Foundation

/// BoringSSL registers process/thread callbacks, so the lazy-loaded image stays mapped.
final class PairingCrypto {
    private let library: UnsafeMutableRawPointer
    private let session: UnsafeMutableRawPointer
    private let destroy: @convention(c) (UnsafeMutableRawPointer?) -> Void
    private let next: @convention(c) (UnsafeMutableRawPointer?, UnsafeMutablePointer<UInt8>?, Int32) -> Int32
    private let read: @convention(c) (UnsafeMutableRawPointer?, UnsafePointer<UInt8>?, Int32) -> Int32
    private let code: @convention(c) (UnsafeMutableRawPointer?, UnsafeMutablePointer<UInt32>?) -> Int32
    private let confirm: @convention(c) (UnsafeMutableRawPointer?) -> Int32
    private typealias Transform = @convention(c) (UnsafeMutableRawPointer?, UnsafePointer<UInt8>?, Int32, UnsafeMutablePointer<UInt8>?, Int32) -> Int32
    private let encrypt: Transform
    private let decrypt: Transform

    init(libraryURL: URL? = nil) throws {
        guard let url = libraryURL ?? Bundle.main.privateFrameworksURL?.appendingPathComponent("libMacBridge.Pairing.dylib"),
              let library = dlopen(url.path, RTLD_NOW | RTLD_LOCAL | RTLD_NODELETE) else { throw ProbeFailure(L10n.s("Could not load the pairing component.")) }
        func symbol<T>(_ name: String, _: T.Type) throws -> T {
            guard let address = dlsym(library, name) else { throw ProbeFailure(L10n.s("Incompatible pairing component version.")) }
            return unsafeBitCast(address, to: T.self)
        }
        do {
            let create = try symbol("MBPairCreate", (@convention(c) (Int32) -> UnsafeMutableRawPointer?).self)
            destroy = try symbol("MBPairDestroy", (@convention(c) (UnsafeMutableRawPointer?) -> Void).self)
            next = try symbol("MBPairNext", (@convention(c) (UnsafeMutableRawPointer?, UnsafeMutablePointer<UInt8>?, Int32) -> Int32).self)
            read = try symbol("MBPairRead", (@convention(c) (UnsafeMutableRawPointer?, UnsafePointer<UInt8>?, Int32) -> Int32).self)
            code = try symbol("MBPairCode", (@convention(c) (UnsafeMutableRawPointer?, UnsafeMutablePointer<UInt32>?) -> Int32).self)
            confirm = try symbol("MBPairConfirm", (@convention(c) (UnsafeMutableRawPointer?) -> Int32).self)
            encrypt = try symbol("MBPairEncrypt", Transform.self)
            decrypt = try symbol("MBPairDecrypt", Transform.self)
            guard let session = create(1) else { throw ProbeFailure(L10n.s("Could not start secure pairing.")) }
            self.session = session
            self.library = library
        } catch { dlclose(library); throw error }
    }

    func nextMessage() throws -> Data {
        var bytes = [UInt8](repeating: 0, count: 16384)
        let count = next(session, &bytes, Int32(bytes.count))
        guard count > 0 else { throw ProbeFailure(L10n.s("Could not generate the pairing step.")) }
        return Data(bytes.prefix(Int(count)))
    }
    func accept(_ data: Data) throws {
        guard !data.isEmpty, data.count <= 16384,
              data.withUnsafeBytes({ read(session, $0.bindMemory(to: UInt8.self).baseAddress, Int32(data.count)) }) == 0 else {
            throw ProbeFailure(L10n.s("Invalid pairing response."))
        }
    }
    func verificationCode() throws -> String {
        var value: UInt32 = 0
        guard code(session, &value) == 0 else { throw ProbeFailure(L10n.s("Could not generate the verification code.")) }
        return String(format: "%06u", value)
    }
    func approve() throws {
        guard confirm(session) == 0 else { throw ProbeFailure(L10n.s("Could not confirm pairing.")) }
    }
    func seal(_ data: Data) throws -> Data { try transform(data, using: encrypt) }
    func open(_ data: Data) throws -> Data { try transform(data, using: decrypt) }
    private func transform(_ data: Data, using operation: Transform) throws -> Data {
        guard !data.isEmpty, data.count <= 8192 else { throw ProbeFailure(L10n.s("Invalid pairing message size.")) }
        var bytes = [UInt8](repeating: 0, count: 16384)
        let count = data.withUnsafeBytes { operation(session, $0.bindMemory(to: UInt8.self).baseAddress,
                                                     Int32(data.count), &bytes, Int32(bytes.count)) }
        guard count > 0 else { throw ProbeFailure(L10n.s("Could not authenticate the pairing message.")) }
        return Data(bytes.prefix(Int(count)))
    }
    deinit { destroy(session); dlclose(library) }
}
