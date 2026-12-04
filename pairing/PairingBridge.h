#pragma once
#include <stdint.h>
#if defined(_WIN32) && defined(MBPAIR_BUILD)
#define MBPAIR extern "C" __declspec(dllexport)
#elif defined(_WIN32)
#define MBPAIR extern "C" __declspec(dllimport)
#else
#define MBPAIR extern "C" __attribute__((visibility("default")))
#endif
// Caller serializes access; opaque context is bounded to one first-pairing session.
MBPAIR void* MBPairCreate(int initiator);
MBPAIR void MBPairDestroy(void* handle);
MBPAIR int MBPairNext(void* handle, uint8_t* output, int capacity);
MBPAIR int MBPairRead(void* handle, const uint8_t* input, int length);
MBPAIR int MBPairCode(void* handle, uint32_t* code);
MBPAIR int MBPairConfirm(void* handle);
MBPAIR int MBPairEncrypt(void* handle, const uint8_t* input, int length, uint8_t* output, int capacity);
MBPAIR int MBPairDecrypt(void* handle, const uint8_t* input, int length, uint8_t* output, int capacity);
#ifdef __APPLE__
MBPAIR int MBIdentityCreate(const char* password, uint8_t* output, int capacity);
#endif
