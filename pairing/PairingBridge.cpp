#include "PairingBridge.h"
#include <cstring>
#include <memory>
#include "src/main/cpp/include/securegcm/ukey2_handshake.h"
namespace {
struct Session {
    std::unique_ptr<securegcm::UKey2Handshake> handshake;
    std::unique_ptr<securegcm::D2DConnectionContextV1> channel;
};
int Copy(const std::unique_ptr<std::string>& data, uint8_t* output, int capacity) {
    if (!data || !output || capacity < 0 || data->size() > static_cast<size_t>(capacity)) return -1;
    std::memcpy(output, data->data(), data->size());
    return static_cast<int>(data->size());
}
bool Input(const uint8_t* bytes, int length) { return bytes && length > 0 && length <= 16384; }
}
void* MBPairCreate(int initiator) {
    try {
        if (initiator != 0 && initiator != 1) return nullptr;
        auto session = std::make_unique<Session>();
        using H = securegcm::UKey2Handshake;
        session->handshake = initiator ? H::ForInitiator(H::HandshakeCipher::P256_SHA512) : H::ForResponder(H::HandshakeCipher::P256_SHA512);
        return session->handshake ? session.release() : nullptr;
    } catch (...) { return nullptr; }
}
void MBPairDestroy(void* handle) { delete static_cast<Session*>(handle); }
int MBPairNext(void* handle, uint8_t* output, int capacity) {
    try { return handle ? Copy(static_cast<Session*>(handle)->handshake->GetNextHandshakeMessage(), output, capacity) : -1; }
    catch (...) { return -1; }
}
int MBPairRead(void* handle, const uint8_t* input, int length) {
    try { return handle && Input(input, length) && static_cast<Session*>(handle)->handshake->ParseHandshakeMessage(std::string(reinterpret_cast<const char*>(input), length)).success ? 0 : -1; }
    catch (...) { return -1; }
}
int MBPairCode(void* handle, uint32_t* code) {
    try {
        if (!handle || !code) return -1;
        const auto bytes = static_cast<Session*>(handle)->handshake->GetVerificationString(4);
        if (!bytes || bytes->size() < 4) return -1;
        uint32_t value = 0;
        for (size_t i = 0; i < 4; ++i) value = (value << 8) | static_cast<unsigned char>((*bytes)[i]);
        *code = value % 1000000;
        return 0;
    } catch (...) { return -1; }
}
int MBPairConfirm(void* handle) {
    try {
        if (!handle) return -1;
        auto& session = *static_cast<Session*>(handle);
        if (!session.handshake->VerifyHandshake()) return -1;
        session.channel = session.handshake->ToConnectionContext();
        return session.channel ? 0 : -1;
    } catch (...) { return -1; }
}
int MBPairEncrypt(void* handle, const uint8_t* input, int length, uint8_t* output, int capacity) {
    try {
        if (!handle || !Input(input, length)) return -1;
        auto& channel = static_cast<Session*>(handle)->channel;
        return channel ? Copy(channel->EncodeMessageToPeer(std::string(reinterpret_cast<const char*>(input), length)), output, capacity) : -1;
    } catch (...) { return -1; }
}
int MBPairDecrypt(void* handle, const uint8_t* input, int length, uint8_t* output, int capacity) {
    try {
        if (!handle || !Input(input, length)) return -1;
        auto& channel = static_cast<Session*>(handle)->channel;
        return channel ? Copy(channel->DecodeMessageFromPeer(std::string(reinterpret_cast<const char*>(input), length)), output, capacity) : -1;
    } catch (...) { return -1; }
}
