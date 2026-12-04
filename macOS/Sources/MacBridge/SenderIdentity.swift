import Darwin
import Foundation
import Security

enum SenderIdentity {
    static func generate(libraryURL: URL? = nil) throws -> (pfx: Data, password: String) {
        guard let url = libraryURL ?? Bundle.main.privateFrameworksURL?.appendingPathComponent("libMacBridge.Pairing.dylib"),
              let library = dlopen(url.path, RTLD_NOW | RTLD_LOCAL | RTLD_NODELETE) else {
            throw ProbeFailure(L10n.s("Could not load the identity component."))
        }
        defer { dlclose(library) }
        guard let address = dlsym(library, "MBIdentityCreate") else { throw ProbeFailure(L10n.s("Incompatible identity component version.")) }
        typealias Create = @convention(c) (UnsafePointer<CChar>?, UnsafeMutablePointer<UInt8>?, Int32) -> Int32
        let create = unsafeBitCast(address, to: Create.self)
        var random = [UInt8](repeating: 0, count: 32)
        guard SecRandomCopyBytes(kSecRandomDefault, random.count, &random) == errSecSuccess else {
            throw ProbeFailure(L10n.s("Could not generate secure random data for the identity."))
        }
        let password = random.map { String(format: "%02X", $0) }.joined()
        _ = random.withUnsafeMutableBytes { $0.initializeMemory(as: UInt8.self, repeating: 0) }
        var bytes = [UInt8](repeating: 0, count: 16384)
        defer { _ = bytes.withUnsafeMutableBytes { $0.initializeMemory(as: UInt8.self, repeating: 0) } }
        let count = password.withCString { create($0, &bytes, Int32(bytes.count)) }
        guard count > 0, count <= bytes.count else { throw ProbeFailure(L10n.s("Could not create the Mac identity.")) }
        return (Data(bytes.prefix(Int(count))), password)
    }
}
