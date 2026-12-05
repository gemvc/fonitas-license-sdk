package com.fonitas.license;

/**
 * Thin JNA wrapper around the process-wide libfonitas_core runtime.
 * A second init replaces the native runtime for the whole process.
 */
public final class Client {
    private final NativeLibrary lib;

    public Client(String libPath) {
        this.lib = NativeLibrary.load(libPath);
    }

    public void init(String appSlug, String storageDir) {
        check(lib.fonitas_init(NativeLibrary.cString(appSlug), NativeLibrary.cString(storageDir)));
    }

    public void activate(String licenseCode) {
        check(lib.fonitas_activate(NativeLibrary.cString(licenseCode)));
    }

    public void refresh() {
        check(lib.fonitas_refresh());
    }

    public boolean isValid() {
        return lib.fonitas_is_valid() != 0;
    }

    public Tier getTier() {
        return Tier.fromCode(lib.fonitas_get_tier());
    }

    public boolean hasFeature(String featureKey) {
        return lib.fonitas_has_feature(NativeLibrary.cString(featureKey)) != 0;
    }

    public void syncJwks() {
        check(lib.fonitas_sync_jwks());
    }

    public void deactivate() {
        check(lib.fonitas_deactivate());
    }

    private static void check(int code) {
        if (code == Status.OK.code) {
            return;
        }
        throw new FonitasException(Status.fromCode(code));
    }
}
