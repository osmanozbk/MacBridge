#include "PairingBridge.h"
#include <array>
#include <algorithm>
#include <cstdio>
#include <cstdlib>
#define Require(value) do { if (!(value)) { std::fprintf(stderr, "Boundary check failed at line %d\n", __LINE__); return 1; } } while (0)
int main() {
    std::array<uint8_t, 16384> bytes{}, sealed{}, clear{};
#ifdef __APPLE__
    const char* password = "0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF";
    bytes.fill(0xA5);
    Require(MBIdentityCreate(nullptr, bytes.data(), bytes.size()) < 0);
    Require(MBIdentityCreate("short", bytes.data(), bytes.size()) < 0);
    Require(MBIdentityCreate(password, nullptr, bytes.size()) < 0);
    Require(MBIdentityCreate(password, bytes.data(), 32) < 0);
    Require(MBIdentityCreate(password, bytes.data(), 16385) < 0);
    Require(std::all_of(bytes.begin(), bytes.end(), [](uint8_t value) { return value == 0xA5; }));
#endif
    Require(!MBPairCreate(2));
    for (int run = 0; run < 20; ++run) {
        auto a = MBPairCreate(1), b = MBPairCreate(0);
        Require(a && b);
        const uint8_t text[] = "authenticated certificate identity";
        Require(MBPairEncrypt(a, text, sizeof(text), sealed.data(), sealed.size()) < 0);
        auto length = MBPairNext(a, bytes.data(), bytes.size());
        Require(length > 0 && MBPairRead(b, bytes.data(), length) == 0);
        length = MBPairNext(b, bytes.data(), bytes.size());
        Require(length > 0 && MBPairRead(a, bytes.data(), length) == 0);
        length = MBPairNext(a, bytes.data(), bytes.size());
        Require(length > 0 && MBPairRead(b, bytes.data(), length) == 0);
        uint32_t first, second;
        Require(MBPairCode(a, &first) == 0 && MBPairCode(b, &second) == 0 && first == second && first < 1000000);
        Require(MBPairConfirm(a) == 0 && MBPairConfirm(b) == 0);
        length = MBPairEncrypt(a, text, sizeof(text), sealed.data(), sealed.size());
        Require(length > 0);
        auto decoded = MBPairDecrypt(b, sealed.data(), length, clear.data(), clear.size());
        Require(decoded == sizeof(text) && std::equal(text, text + sizeof(text), clear.data()));
        Require(MBPairDecrypt(b, sealed.data(), length, clear.data(), clear.size()) < 0);
        MBPairDestroy(a); MBPairDestroy(b);
    }
    // The third handshake message must match the initiator's earlier commitment.
    {
        auto a = MBPairCreate(1), b = MBPairCreate(0);
        auto length = MBPairNext(a, bytes.data(), bytes.size());
        Require(length > 0 && MBPairRead(b, bytes.data(), length) == 0);
        length = MBPairNext(b, bytes.data(), bytes.size());
        Require(length > 0 && MBPairRead(a, bytes.data(), length) == 0);
        length = MBPairNext(a, bytes.data(), bytes.size());
        Require(length > 0);
        bytes[length - 1] ^= 1;
        Require(MBPairRead(b, bytes.data(), length) < 0);
        uint32_t code;
        Require(MBPairCode(b, &code) < 0);
        MBPairDestroy(a); MBPairDestroy(b);
    }
    // Independent malformed packets may never establish an encrypted channel.
    for (int length = 1; length <= 256; ++length) {
        auto invalid = MBPairCreate(0);
        for (int index = 0; index < length; ++index) bytes[index] = static_cast<uint8_t>((length * 53 + index * 97) & 255);
        Require(MBPairRead(invalid, bytes.data(), length) < 0);
        Require(MBPairConfirm(invalid) < 0);
        MBPairDestroy(invalid);
    }
    auto invalid = MBPairCreate(0);
    Require(MBPairRead(invalid, bytes.data(), 0) < 0);
    Require(MBPairRead(invalid, bytes.data(), 16385) < 0);
    Require(MBPairRead(invalid, bytes.data(), 32) < 0);
    MBPairDestroy(invalid);
    std::puts("PASS: UKEY2 agreement, confirmation gate, encrypted identity transfer, replay and input boundaries (20 sessions)");
}
