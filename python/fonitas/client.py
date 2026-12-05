"""Zero-logic FFI client for libfonitas_core.

The native library owns lease checks, storage, and cryptography. This module
only loads the shared library and marshals strings and status codes.
"""

from __future__ import annotations

import ctypes
from enum import IntEnum


class Status(IntEnum):
    OK = 0
    INVALID_ARG = -1
    CRYPTO_FAIL = -2
    EXPIRED = -3
    CLOCK_ROLLBACK = -4
    MACHINE_MISMATCH = -5
    NETWORK = -6
    STORAGE = -7
    INTERNAL_PANIC = -99


class Tier(IntEnum):
    NONE = 0
    LITE = 1
    PRO = 2
    PREMIUM = 3
    ULTRA = 4

    @classmethod
    def from_code(cls, code: int) -> "Tier":
        try:
            return cls(code)
        except ValueError:
            return cls.NONE


_STATUS_MESSAGES = {
    Status.OK: "fonitas: ok",
    Status.INVALID_ARG: "fonitas: invalid argument",
    Status.CRYPTO_FAIL: "fonitas: cryptographic verification failed",
    Status.EXPIRED: "fonitas: lease expired",
    Status.CLOCK_ROLLBACK: "fonitas: clock rollback detected",
    Status.MACHINE_MISMATCH: "fonitas: machine fingerprint mismatch",
    Status.NETWORK: "fonitas: network error",
    Status.STORAGE: "fonitas: secure storage error",
    Status.INTERNAL_PANIC: "fonitas: internal panic",
}


class FonitasError(Exception):
    def __init__(self, status: Status):
        self.status = status
        super().__init__(_STATUS_MESSAGES.get(status, f"fonitas: status {int(status)}"))


class FonitasClient:
    """Process-wide client. A second init() replaces the native runtime."""

    def __init__(self, lib_path: str):
        self._lib = ctypes.CDLL(lib_path)
        self._bind()

    def init(self, app_slug: str, storage_dir: str) -> None:
        self._check(self._lib.fonitas_init(_bytes(app_slug), _bytes(storage_dir)))

    def activate(self, license_code: str) -> None:
        self._check(self._lib.fonitas_activate(_bytes(license_code)))

    def refresh(self) -> None:
        self._check(self._lib.fonitas_refresh())

    def is_valid(self) -> bool:
        return bool(self._lib.fonitas_is_valid())

    def get_tier(self) -> Tier:
        return Tier.from_code(int(self._lib.fonitas_get_tier()))

    def has_feature(self, feature_key: str) -> bool:
        return bool(self._lib.fonitas_has_feature(_bytes(feature_key)))

    def sync_jwks(self) -> None:
        self._check(self._lib.fonitas_sync_jwks())

    def deactivate(self) -> None:
        self._check(self._lib.fonitas_deactivate())

    def _bind(self) -> None:
        lib = self._lib
        lib.fonitas_init.argtypes = [ctypes.c_char_p, ctypes.c_char_p]
        lib.fonitas_init.restype = ctypes.c_int32
        lib.fonitas_activate.argtypes = [ctypes.c_char_p]
        lib.fonitas_activate.restype = ctypes.c_int32
        lib.fonitas_refresh.argtypes = []
        lib.fonitas_refresh.restype = ctypes.c_int32
        lib.fonitas_is_valid.argtypes = []
        lib.fonitas_is_valid.restype = ctypes.c_bool
        lib.fonitas_get_tier.argtypes = []
        lib.fonitas_get_tier.restype = ctypes.c_int32
        lib.fonitas_has_feature.argtypes = [ctypes.c_char_p]
        lib.fonitas_has_feature.restype = ctypes.c_bool
        lib.fonitas_sync_jwks.argtypes = []
        lib.fonitas_sync_jwks.restype = ctypes.c_int32
        lib.fonitas_deactivate.argtypes = []
        lib.fonitas_deactivate.restype = ctypes.c_int32
        lib.fonitas_free_string.argtypes = [ctypes.c_void_p]
        lib.fonitas_free_string.restype = None

    @staticmethod
    def _check(code: int) -> None:
        if code != Status.OK:
            try:
                status = Status(code)
            except ValueError:
                status = Status.INTERNAL_PANIC
            raise FonitasError(status)


def _bytes(value: str) -> bytes:
    return (value if value is not None else "").encode("utf-8")
