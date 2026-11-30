package com.fonitas.license;

public enum Status {
    OK(0, "fonitas: ok"),
    INVALID_ARG(-1, "fonitas: invalid argument"),
    CRYPTO_FAIL(-2, "fonitas: cryptographic verification failed"),
    EXPIRED(-3, "fonitas: lease expired"),
    CLOCK_ROLLBACK(-4, "fonitas: clock rollback detected"),
    MACHINE_MISMATCH(-5, "fonitas: machine fingerprint mismatch"),
    NETWORK(-6, "fonitas: network error"),
    STORAGE(-7, "fonitas: secure storage error"),
    INTERNAL_PANIC(-99, "fonitas: internal panic");

    public final int code;
    public final String message;

    Status(int code, String message) {
        this.code = code;
        this.message = message;
    }

    public static Status fromCode(int code) {
        for (Status status : values()) {
            if (status.code == code) {
                return status;
            }
        }
        return INTERNAL_PANIC;
    }
}
