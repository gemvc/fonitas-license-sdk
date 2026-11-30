package com.fonitas.license;

public final class FonitasException extends RuntimeException {
    public final Status status;

    public FonitasException(Status status) {
        super(status.message);
        this.status = status;
    }
}
