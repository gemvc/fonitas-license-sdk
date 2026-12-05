package com.fonitas.license;

import com.sun.jna.Library;
import com.sun.jna.Native;
import java.nio.charset.StandardCharsets;

interface NativeLibrary extends Library {
    static NativeLibrary load(String libPath) {
        return Native.load(libPath, NativeLibrary.class);
    }

    int fonitas_init(byte[] appSlug, byte[] storageDir);

    int fonitas_activate(byte[] licenseCode);

    int fonitas_refresh();

    byte fonitas_is_valid();

    int fonitas_get_tier();

    byte fonitas_has_feature(byte[] featureKey);

    int fonitas_sync_jwks();

    int fonitas_deactivate();

    void fonitas_free_string(com.sun.jna.Pointer ptr);

    static byte[] cString(String value) {
        byte[] encoded = (value == null ? "" : value).getBytes(StandardCharsets.UTF_8);
        byte[] terminated = new byte[encoded.length + 1];
        System.arraycopy(encoded, 0, terminated, 0, encoded.length);
        return terminated;
    }
}
