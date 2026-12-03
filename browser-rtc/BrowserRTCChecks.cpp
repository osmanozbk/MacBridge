#include <chrono>
#include <condition_variable>
#include <cstdint>
#include <iostream>
#include <mutex>
#include <string>
extern "C" void *MBRTCCreate(const char *, void (*)(void *, int, const char *, uint32_t), void *);
extern "C" int MBRTCOffer(void *);
extern "C" void MBRTCDestroy(void *);
struct State { std::mutex lock; std::condition_variable changed; bool offered=false; };
int main() {
    for (int i=0; i<3; ++i) {
        State state;
        auto peer=MBRTCCreate("127.0.0.1", [](void *ptr, int event, const char *text, uint32_t) {
            if(event!=1)return;
            auto s=static_cast<State *>(ptr);
            std::lock_guard<std::mutex> lock(s->lock);
            s->offered=text && std::string(text).find("UDP/TLS/RTP/SAVPF")!=std::string::npos;
            s->changed.notify_one();
        }, &state);
        if(!peer || MBRTCOffer(peer)!=0)return 1;
        {
            std::unique_lock<std::mutex> lock(state.lock);
            if(!state.changed.wait_for(lock,std::chrono::seconds(5),[&]{return state.offered;}))return 2;
        }
        MBRTCDestroy(peer);
    }
    std::cout << "3 native create/gather/destroy cycles passed; no STUN/TURN configured\n";
}
