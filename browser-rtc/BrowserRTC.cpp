#include <rtc/rtc.h>
#include <atomic>
#include <cstdint>
#include <cstring>
#include <mutex>
#include <string>
#include <vector>

static std::atomic<bool> activePeer{false};
using Event = void (*)(void *, int, const char *, uint32_t);
struct Peer {
    std::mutex callbackMutex;
    Event event = nullptr;
    void *user = nullptr;
    int pc = -1, track = -1, control = -1;
    void emit(int kind, const char *text = nullptr, uint32_t value = 0) {
        std::lock_guard<std::mutex> guard(callbackMutex);
        if (event) event(user, kind, text, value);
    }
};
extern "C" {
__attribute__((visibility("default"))) void *MBRTCCreate(const char *bind, Event callback, void *user) {
    bool expected = false;
    if (!activePeer.compare_exchange_strong(expected, true)) return nullptr;
    auto p = new Peer;
    try {
        rtcInitLogger(RTC_LOG_ERROR, nullptr);
        if (rtcSetThreadPoolSize(2) != 0) throw 1;
        rtcSctpSettings settings{};
        settings.recvBufferSize = 65536; settings.sendBufferSize = 65536; settings.maxChunksOnQueue = 128;
        if (rtcSetSctpSettings(&settings) != 0) throw 1;
        rtcConfiguration config{};
        config.bindAddress = bind;
        config.disableAutoNegotiation = true;
        config.portRangeBegin = 8792; config.portRangeEnd = 8800;
        config.maxMessageSize = 1024;
        p->pc = rtcCreatePeerConnection(&config);
        if (p->pc < 0) throw 1;
        p->event = callback; p->user = user;
        rtcSetUserPointer(p->pc, p);
        rtcSetStateChangeCallback(p->pc, [](int, rtcState state, void *ptr) {
            if (state == RTC_FAILED || state == RTC_CLOSED || state == RTC_DISCONNECTED)
                static_cast<Peer *>(ptr)->emit(3, "WebRTC bağlantısı kapandı.");
        });
        rtcSetGatheringStateChangeCallback(p->pc, [](int pc, rtcGatheringState state, void *ptr) {
            if (state != RTC_GATHERING_COMPLETE) return;
            int size = rtcGetLocalDescription(pc, nullptr, 0);
            if (size <= 0 || size > 65536) { static_cast<Peer *>(ptr)->emit(3, "SDP boyutu geçersiz."); return; }
            std::vector<char> sdp(size);
            if (rtcGetLocalDescription(pc, sdp.data(), size) < 0) { static_cast<Peer *>(ptr)->emit(3, "SDP okunamadı."); return; }
            static_cast<Peer *>(ptr)->emit(1, sdp.data());
        });
        const char *sdp = "m=video 9 UDP/TLS/RTP/SAVPF 102\r\nc=IN IP4 0.0.0.0\r\na=mid:video\r\na=sendonly\r\na=rtcp-mux\r\na=rtpmap:102 H264/90000\r\na=fmtp:102 profile-level-id=42e02a;packetization-mode=1;level-asymmetry-allowed=1\r\na=rtcp-fb:102 nack\r\na=rtcp-fb:102 nack pli\r\na=ssrc:1432778632 cname:macbridge\r\na=ssrc:1432778632 msid:macbridge video\r\n";
        p->track = rtcAddTrack(p->pc, sdp);
        if (p->track < 0) throw 1;
        rtcSetUserPointer(p->track, p);
        rtcPacketizerInit packetizer{};
        packetizer.ssrc = 1432778632; packetizer.cname = "macbridge";
        packetizer.payloadType = 102; packetizer.clockRate = 90000;
        packetizer.nalSeparator = RTC_NAL_SEPARATOR_LONG_START_SEQUENCE;
        packetizer.maxFragmentSize = 1150;
        if (rtcSetH264Packetizer(p->track, &packetizer) < 0 || rtcChainRtcpSrReporter(p->track) < 0 ||
            rtcChainRtcpNackResponder(p->track, 256) < 0 || rtcChainPliHandler(p->track, [](int, void *ptr) { static_cast<Peer *>(ptr)->emit(5); }) < 0) throw 1;
        p->control = rtcCreateDataChannel(p->pc, "display-credit");
        if (p->control < 0) throw 1;
        rtcSetUserPointer(p->control, p);
        rtcSetOpenCallback(p->control, [](int, void *ptr) {
            auto p = static_cast<Peer *>(ptr);
            char address[256]{};
            if (rtcGetRemoteAddress(p->pc, address, sizeof(address)) < 0) { p->emit(3, "WebRTC kaynak adresi doğrulanamadı."); return; }
            p->emit(2, address);
        });
        rtcSetMessageCallback(p->control, [](int, const char *message, int size, void *ptr) {
            auto p = static_cast<Peer *>(ptr);
            if (size != 4) { p->emit(3, "Geçersiz gösterim onayı."); return; }
            auto b = reinterpret_cast<const uint8_t *>(message);
            p->emit(4, nullptr, uint32_t(b[0]) << 24 | uint32_t(b[1]) << 16 | uint32_t(b[2]) << 8 | b[3]);
        });
        return p;
    } catch (...) {
        { std::lock_guard<std::mutex> guard(p->callbackMutex); p->event = nullptr; }
        if (p->control >= 0) rtcDeleteDataChannel(p->control);
        if (p->track >= 0) rtcDeleteTrack(p->track);
        if (p->pc >= 0) rtcDeletePeerConnection(p->pc);
        delete p; rtcCleanup(); activePeer = false; return nullptr;
    }
}
__attribute__((visibility("default"))) int MBRTCOffer(void *peer) {
    try { return rtcSetLocalDescription(static_cast<Peer *>(peer)->pc, "offer"); } catch (...) { return -1; }
}
__attribute__((visibility("default"))) int MBRTCAnswer(void *peer, const char *sdp) {
    if (!peer || !sdp || strlen(sdp) > 65536) return -1;
    try { return rtcSetRemoteDescription(static_cast<Peer *>(peer)->pc, sdp, "answer"); } catch (...) { return -1; }
}
__attribute__((visibility("default"))) int MBRTCSend(void *peer, const uint8_t *bytes, int count, uint32_t timestamp) {
    if (!peer || !bytes || count <= 0 || count > 2097152) return -1;
    try {
        auto p = static_cast<Peer *>(peer);
        if (!rtcIsOpen(p->track) || rtcGetBufferedAmount(p->track) > 2097152) return -1;
        if (rtcSetTrackRtpTimestamp(p->track, timestamp) < 0) return -1;
        return rtcSendMessage(p->track, reinterpret_cast<const char *>(bytes), count);
    } catch (...) { return -1; }
}
__attribute__((visibility("default"))) void MBRTCDestroy(void *peer) {
    if (!peer) return;
    auto p = static_cast<Peer *>(peer);
    { std::lock_guard<std::mutex> guard(p->callbackMutex); p->event = nullptr; p->user = nullptr; }
    if (p->control >= 0) rtcDeleteDataChannel(p->control);
    if (p->track >= 0) rtcDeleteTrack(p->track);
    rtcDeletePeerConnection(p->pc);
    delete p;
    rtcCleanup();
    activePeer = false;
}
}
