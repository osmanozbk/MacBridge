import Network
import Testing
@testable import MacBridge
struct ReceiverDiscoveryTests {
    @Test func untrustedMetadataIsBoundedAndLocal() {
        #expect(DiscoveredReceiver(name: "Laptop", record: NWTXTRecord(["v":"1", "ipv4":"192.168.1.15", "port":"54433"]))?.port == 54433)
        for record in [["v":"2", "ipv4":"192.168.1.15", "port":"54433"],
                       ["v":"1", "ipv4":"8.8.8.8", "port":"54433"],
                       ["v":"1", "ipv4":"127.0.0.1", "port":"54433"],
                       ["v":"1", "ipv4":"192.168.1.15", "port":"0"],
                       ["v":"1", "ipv4":"192.168.1.15", "port":"65536"]] {
            #expect(DiscoveredReceiver(name: "Laptop", record: NWTXTRecord(record)) == nil)
        }
    }
}
