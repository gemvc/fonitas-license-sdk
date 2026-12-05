#pragma once

#include <cstdint>
#include <stdexcept>
#include <string>

extern "C" {
std::int32_t fonitas_init(const char *app_slug, const char *storage_dir);
std::int32_t fonitas_activate(const char *license_code);
std::int32_t fonitas_refresh();
bool fonitas_is_valid();
std::int32_t fonitas_get_tier();
bool fonitas_has_feature(const char *feature_key);
std::int32_t fonitas_sync_jwks();
std::int32_t fonitas_deactivate();
void fonitas_free_string(char *ptr);
}

namespace fonitas {

enum class Status : std::int32_t {
    Ok = 0,
    InvalidArg = -1,
    CryptoFail = -2,
    Expired = -3,
    ClockRollback = -4,
    MachineMismatch = -5,
    Network = -6,
    Storage = -7,
    InternalPanic = -99,
};

enum class Tier : std::int32_t {
    None = 0,
    Lite = 1,
    Pro = 2,
    Premium = 3,
    Ultra = 4,
};

inline const char *message(Status status) {
    switch (status) {
    case Status::Ok: return "fonitas: ok";
    case Status::InvalidArg: return "fonitas: invalid argument";
    case Status::CryptoFail: return "fonitas: cryptographic verification failed";
    case Status::Expired: return "fonitas: lease expired";
    case Status::ClockRollback: return "fonitas: clock rollback detected";
    case Status::MachineMismatch: return "fonitas: machine fingerprint mismatch";
    case Status::Network: return "fonitas: network error";
    case Status::Storage: return "fonitas: secure storage error";
    case Status::InternalPanic: return "fonitas: internal panic";
    }
    return "fonitas: internal panic";
}

inline Status status_from(std::int32_t code) {
    switch (code) {
    case 0: return Status::Ok;
    case -1: return Status::InvalidArg;
    case -2: return Status::CryptoFail;
    case -3: return Status::Expired;
    case -4: return Status::ClockRollback;
    case -5: return Status::MachineMismatch;
    case -6: return Status::Network;
    case -7: return Status::Storage;
    default: return Status::InternalPanic;
    }
}

inline Tier tier_from(std::int32_t code) {
    switch (code) {
    case 1: return Tier::Lite;
    case 2: return Tier::Pro;
    case 3: return Tier::Premium;
    case 4: return Tier::Ultra;
    default: return Tier::None;
    }
}

class Error : public std::runtime_error {
public:
    Status status;
    explicit Error(Status status) : std::runtime_error(message(status)), status(status) {}
};

/// Thin wrapper. A second init() replaces the process-wide native runtime.
class Client {
public:
    void init(const std::string &app_slug, const std::string &storage_dir) {
        check(fonitas_init(app_slug.c_str(), storage_dir.c_str()));
    }

    void activate(const std::string &license_code) {
        check(fonitas_activate(license_code.c_str()));
    }

    void refresh() { check(fonitas_refresh()); }

    bool is_valid() const { return fonitas_is_valid(); }

    Tier get_tier() const { return tier_from(fonitas_get_tier()); }

    bool has_feature(const std::string &feature_key) const {
        return fonitas_has_feature(feature_key.c_str());
    }

    void sync_jwks() { check(fonitas_sync_jwks()); }

    void deactivate() { check(fonitas_deactivate()); }

private:
    static void check(std::int32_t code) {
        if (code != 0) {
            throw Error(status_from(code));
        }
    }
};

}  // namespace fonitas
