package com.fonitas.license;

public enum Tier {
    NONE(0),
    LITE(1),
    PRO(2),
    PREMIUM(3),
    ULTRA(4);

    public final int code;

    Tier(int code) {
        this.code = code;
    }

    public static Tier fromCode(int code) {
        for (Tier tier : values()) {
            if (tier.code == code) {
                return tier;
            }
        }
        return NONE;
    }
}
