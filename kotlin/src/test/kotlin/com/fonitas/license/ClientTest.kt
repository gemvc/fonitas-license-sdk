package com.fonitas.license

fun main() {
    var failed = 0
    fun check(ok: Boolean, message: String) {
        if (ok) {
            println("ok  $message")
        } else {
            failed += 1
            System.err.println("FAIL $message")
        }
    }

    check(FonitasException(Status.EXPIRED).message == "fonitas: lease expired", "expired status message")
    check(Tier.fromCode(99) == Tier.NONE, "unknown tier fails closed")

    val lib = System.getenv("FONITAS_CORE_LIB")
        ?: "../../fonitas-license-core/target/debug/libfonitas_core.dylib"
    val client = Client(lib)
    check(!client.isValid(), "invalid before init")
    check(!client.hasFeature("ssh_sync"), "feature denied before init")
    check(client.getTier() == Tier.NONE, "tier none before init")

    try {
        client.init("", "")
        check(false, "empty slug should throw")
    } catch (ex: FonitasException) {
        check(ex.status == Status.INVALID_ARG, "empty slug is invalid arg")
    }

    client.init("fonitas_sdk_kotlin_test", "")
    check(!client.isValid(), "invalid without a lease")
    check(client.getTier() == Tier.NONE, "tier none without a lease")
    check(!client.hasFeature("pro_export"), "feature denied without a lease")

    try {
        client.activate("")
        check(false, "empty license code should throw")
    } catch (ex: FonitasException) {
        check(ex.status == Status.INVALID_ARG, "empty license code is invalid arg")
    }

    client.deactivate()
    check(true, "deactivate without a lease")
    if (failed != 0) {
        kotlin.system.exitProcess(1)
    }
}
