package com.fonitas.license;

public final class ClientTest {
    public static void main(String[] args) {
        int failed = 0;
        failed += check(
                new FonitasException(Status.EXPIRED).getMessage().equals("fonitas: lease expired"),
                "expired status message");
        failed += check(Tier.fromCode(99) == Tier.NONE, "unknown tier fails closed");

        String lib = System.getenv("FONITAS_CORE_LIB");
        if (lib == null || lib.isEmpty()) {
            lib = "../../fonitas-license-core/target/debug/libfonitas_core.dylib";
        }

        Client client = new Client(lib);
        failed += check(!client.isValid(), "invalid before init");
        failed += check(!client.hasFeature("ssh_sync"), "feature denied before init");
        failed += check(client.getTier() == Tier.NONE, "tier none before init");

        try {
            client.init("", "");
            failed += check(false, "empty slug should throw");
        } catch (FonitasException ex) {
            failed += check(ex.status == Status.INVALID_ARG, "empty slug is invalid arg");
        }

        client.init("fonitas_sdk_java_test", "");
        failed += check(!client.isValid(), "invalid without a lease");
        failed += check(client.getTier() == Tier.NONE, "tier none without a lease");
        failed += check(!client.hasFeature("pro_export"), "feature denied without a lease");

        try {
            client.activate("");
            failed += check(false, "empty license code should throw");
        } catch (FonitasException ex) {
            failed += check(ex.status == Status.INVALID_ARG, "empty license code is invalid arg");
        }

        client.deactivate();
        failed += check(true, "deactivate without a lease");

        if (failed != 0) {
            throw new AssertionError(failed + " checks failed");
        }
    }

    private static int check(boolean ok, String message) {
        if (ok) {
            System.out.println("ok  " + message);
            return 0;
        }
        System.err.println("FAIL " + message);
        return 1;
    }
}
