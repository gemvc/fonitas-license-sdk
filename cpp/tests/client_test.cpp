#include "fonitas.hpp"

#include <cstdlib>
#include <iostream>
#include <string>

namespace {
int failed = 0;

void check(bool ok, const char *message) {
    if (ok) {
        std::cout << "ok  " << message << "\n";
        return;
    }
    ++failed;
    std::cerr << "FAIL " << message << "\n";
}
}  // namespace

int main() {
    check(std::string(fonitas::message(fonitas::Status::Expired)) == "fonitas: lease expired",
          "expired status message");
    check(fonitas::tier_from(99) == fonitas::Tier::None, "unknown tier fails closed");

    fonitas::Client client;
    check(!client.is_valid(), "invalid before init");
    check(!client.has_feature("ssh_sync"), "feature denied before init");
    check(client.get_tier() == fonitas::Tier::None, "tier none before init");

    try {
        client.init("", "");
        check(false, "empty slug should throw");
    } catch (const fonitas::Error &ex) {
        check(ex.status == fonitas::Status::InvalidArg, "empty slug is invalid arg");
    }

    client.init("fonitas_sdk_cpp_test", "");
    check(!client.is_valid(), "invalid without a lease");
    check(client.get_tier() == fonitas::Tier::None, "tier none without a lease");
    check(!client.has_feature("pro_export"), "feature denied without a lease");

    try {
        client.activate("");
        check(false, "empty license code should throw");
    } catch (const fonitas::Error &ex) {
        check(ex.status == fonitas::Status::InvalidArg, "empty license code is invalid arg");
    }

    client.deactivate();
    check(true, "deactivate without a lease");
    return failed == 0 ? 0 : 1;
}
