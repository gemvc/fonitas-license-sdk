package com.fonitas.license

import com.sun.jna.Library
import com.sun.jna.Native
import java.nio.charset.StandardCharsets

enum class Status(val code: Int, val message: String) {
    OK(0, "fonitas: ok"),
    INVALID_ARG(-1, "fonitas: invalid argument"),
    CRYPTO_FAIL(-2, "fonitas: cryptographic verification failed"),
    EXPIRED(-3, "fonitas: lease expired"),
    CLOCK_ROLLBACK(-4, "fonitas: clock rollback detected"),
    MACHINE_MISMATCH(-5, "fonitas: machine fingerprint mismatch"),
    NETWORK(-6, "fonitas: network error"),
    STORAGE(-7, "fonitas: secure storage error"),
    INTERNAL_PANIC(-99, "fonitas: internal panic");

    companion object {
        fun fromCode(code: Int): Status = values().find { it.code == code } ?: INTERNAL_PANIC
    }
}

enum class Tier(val code: Int) {
    NONE(0),
    LITE(1),
    PRO(2),
    PREMIUM(3),
    ULTRA(4);

    companion object {
        fun fromCode(code: Int): Tier = values().find { it.code == code } ?: NONE
    }
}

class FonitasException(val status: Status) : RuntimeException(status.message)

private interface NativeLibrary : Library {
    fun fonitas_init(appSlug: ByteArray, storageDir: ByteArray): Int
    fun fonitas_activate(licenseCode: ByteArray): Int
    fun fonitas_refresh(): Int
    fun fonitas_is_valid(): Byte
    fun fonitas_get_tier(): Int
    fun fonitas_has_feature(featureKey: ByteArray): Byte
    fun fonitas_sync_jwks(): Int
    fun fonitas_deactivate(): Int

    companion object {
        fun load(libPath: String): NativeLibrary = Native.load(libPath, NativeLibrary::class.java)

        fun cString(value: String?): ByteArray {
            val encoded = (value ?: "").toByteArray(StandardCharsets.UTF_8)
            val terminated = ByteArray(encoded.size + 1)
            encoded.copyInto(terminated)
            return terminated
        }
    }
}

/** Thin JNA wrapper. A second init replaces the process-wide native runtime. */
class Client(libPath: String) {
    private val lib = NativeLibrary.load(libPath)

    fun init(appSlug: String, storageDir: String) {
        check(lib.fonitas_init(NativeLibrary.cString(appSlug), NativeLibrary.cString(storageDir)))
    }

    fun activate(licenseCode: String) {
        check(lib.fonitas_activate(NativeLibrary.cString(licenseCode)))
    }

    fun refresh() {
        check(lib.fonitas_refresh())
    }

    fun isValid(): Boolean = lib.fonitas_is_valid().toInt() != 0

    fun getTier(): Tier = Tier.fromCode(lib.fonitas_get_tier())

    fun hasFeature(featureKey: String): Boolean =
        lib.fonitas_has_feature(NativeLibrary.cString(featureKey)).toInt() != 0

    fun syncJwks() {
        check(lib.fonitas_sync_jwks())
    }

    fun deactivate() {
        check(lib.fonitas_deactivate())
    }

    private fun check(code: Int) {
        if (code != Status.OK.code) {
            throw FonitasException(Status.fromCode(code))
        }
    }
}
