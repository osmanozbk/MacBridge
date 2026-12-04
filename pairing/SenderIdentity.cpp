#include "PairingBridge.h"
#ifdef __APPLE__
#include <openssl/bn.h>
#include <openssl/ec_key.h>
#include <openssl/evp.h>
#include <openssl/mem.h>
#include <openssl/pkcs8.h>
#include <openssl/rand.h>
#include <openssl/x509.h>
#include <openssl/x509v3.h>
#include <cstring>
#include <utility>

int MBIdentityCreate(const char* password, uint8_t* output, int capacity) {
    if (!password || std::strlen(password) != 64 || !output || capacity < 4096 || capacity > 16384) return -1;
    try {
        bssl::UniquePtr<EC_KEY> ec(EC_KEY_new_by_curve_name(NID_X9_62_prime256v1));
        bssl::UniquePtr<EVP_PKEY> key(EVP_PKEY_new());
        bssl::UniquePtr<X509> certificate(X509_new());
        if (!ec || !key || !certificate || !EC_KEY_generate_key(ec.get()) ||
            !EVP_PKEY_set1_EC_KEY(key.get(), ec.get())) return -1;
        uint8_t serial[16];
        if (!RAND_bytes(serial, sizeof(serial))) return -1;
        serial[0] = (serial[0] & 0x7f) | 1;
        bssl::UniquePtr<BIGNUM> number(BN_bin2bn(serial, sizeof(serial), nullptr));
        auto* name = X509_get_subject_name(certificate.get());
        if (!number || !BN_to_ASN1_INTEGER(number.get(), X509_get_serialNumber(certificate.get())) ||
            !X509_set_version(certificate.get(), 2) ||
            !X509_gmtime_adj(X509_getm_notBefore(certificate.get()), -300) ||
            !X509_gmtime_adj(X509_getm_notAfter(certificate.get()), 365L * 24 * 60 * 60) ||
            !X509_NAME_add_entry_by_txt(name, "CN", MBSTRING_ASC,
                reinterpret_cast<const uint8_t*>("MacBridge Sender TLS v1"), -1, -1, 0) ||
            !X509_set_issuer_name(certificate.get(), name) || !X509_set_pubkey(certificate.get(), key.get())) return -1;
        for (auto entry : {std::pair{NID_basic_constraints, "critical,CA:FALSE"},
                           std::pair{NID_key_usage, "critical,digitalSignature"},
                           std::pair{NID_ext_key_usage, "critical,clientAuth"}}) {
            bssl::UniquePtr<X509_EXTENSION> extension(X509V3_EXT_nconf_nid(nullptr, nullptr, entry.first, entry.second));
            if (!extension || !X509_add_ext(certificate.get(), extension.get(), -1)) return -1;
        }
        if (!X509_sign(certificate.get(), key.get(), EVP_sha256())) return -1;
        // PKCS#12 is an in-memory handoff to Security.framework, never a file.
        bssl::UniquePtr<PKCS12> bundle(PKCS12_create(password, "MacBridge Sender TLS v1", key.get(),
            certificate.get(), nullptr, NID_pbe_WithSHA1And3_Key_TripleDES_CBC,
            NID_pbe_WithSHA1And3_Key_TripleDES_CBC, 2048, 2048, 0));
        if (!bundle) return -1;
        const int size = i2d_PKCS12(bundle.get(), nullptr);
        if (size <= 0 || size > capacity) return -1;
        auto* cursor = output;
        return i2d_PKCS12(bundle.get(), &cursor) == size ? size : -1;
    } catch (...) { return -1; }
}
#endif
