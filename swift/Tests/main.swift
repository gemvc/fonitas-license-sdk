import Darwin

let lib: String = {
    if let env = getenv("FONITAS_CORE_LIB") {
        return String(cString: env)
    }
    return "../../fonitas-license-core/target/debug/libfonitas_core.dylib"
}()

var failed = 0
func check(_ ok: Bool, _ message: String) {
    if ok {
        print("ok  \(message)")
    } else {
        failed += 1
        fputs("FAIL \(message)\n", stderr)
    }
}

check(Status.expired.message == "fonitas: lease expired", "expired status message")
check(Tier.from(code: 99) == .none, "unknown tier fails closed")

let client = Client(libPath: lib)
check(client.isValid() == false, "invalid before init")
check(client.hasFeature("ssh_sync") == false, "feature denied before init")
check(client.getTier() == .none, "tier none before init")

do {
    try client.initRuntime(appSlug: "", storageDir: "")
    check(false, "empty slug should throw")
} catch let status as Status {
    check(status == .invalidArg, "empty slug is invalid arg")
}

do {
    try client.initRuntime(appSlug: "fonitas_sdk_swift_test", storageDir: "")
} catch {
    check(false, "init failed")
    exit(1)
}
check(client.isValid() == false, "invalid without a lease")
check(client.getTier() == .none, "tier none without a lease")
check(client.hasFeature("pro_export") == false, "feature denied without a lease")

do {
    try client.activate(licenseCode: "")
    check(false, "empty license code should throw")
} catch let status as Status {
    check(status == .invalidArg, "empty license code is invalid arg")
}

do {
    try client.deactivate()
} catch {
    check(false, "deactivate failed")
    exit(1)
}
check(true, "deactivate without a lease")

if failed != 0 {
    exit(1)
}
