"use strict";

const koffi = require("koffi");

const Status = Object.freeze({
  OK: 0,
  INVALID_ARG: -1,
  CRYPTO_FAIL: -2,
  EXPIRED: -3,
  CLOCK_ROLLBACK: -4,
  MACHINE_MISMATCH: -5,
  NETWORK: -6,
  STORAGE: -7,
  INTERNAL_PANIC: -99,
});

const Tier = Object.freeze({
  NONE: 0,
  LITE: 1,
  PRO: 2,
  PREMIUM: 3,
  ULTRA: 4,
});

const STATUS_MESSAGES = {
  [Status.OK]: "fonitas: ok",
  [Status.INVALID_ARG]: "fonitas: invalid argument",
  [Status.CRYPTO_FAIL]: "fonitas: cryptographic verification failed",
  [Status.EXPIRED]: "fonitas: lease expired",
  [Status.CLOCK_ROLLBACK]: "fonitas: clock rollback detected",
  [Status.MACHINE_MISMATCH]: "fonitas: machine fingerprint mismatch",
  [Status.NETWORK]: "fonitas: network error",
  [Status.STORAGE]: "fonitas: secure storage error",
  [Status.INTERNAL_PANIC]: "fonitas: internal panic",
};

class FonitasError extends Error {
  constructor(status) {
    super(STATUS_MESSAGES[status] || `fonitas: status ${status}`);
    this.status = status;
  }
}

function tierFromCode(code) {
  return Object.values(Tier).includes(code) ? code : Tier.NONE;
}

/** Thin wrapper. A second init() replaces the process-wide native runtime. */
class FonitasClient {
  constructor(libPath) {
    const lib = koffi.load(libPath);
    this._init = lib.func("int32_t fonitas_init(const char *app_slug, const char *storage_dir)");
    this._activate = lib.func("int32_t fonitas_activate(const char *license_code)");
    this._isValid = lib.func("bool fonitas_is_valid()");
    this._getTier = lib.func("int32_t fonitas_get_tier()");
    this._hasFeature = lib.func("bool fonitas_has_feature(const char *feature_key)");
    this._syncJwks = lib.func("int32_t fonitas_sync_jwks()");
    this._deactivate = lib.func("int32_t fonitas_deactivate()");
  }

  init(appSlug, storageDir) {
    this._check(this._init(appSlug, storageDir));
  }

  activate(licenseCode) {
    this._check(this._activate(licenseCode));
  }

  isValid() {
    return this._isValid();
  }

  getTier() {
    return tierFromCode(this._getTier());
  }

  hasFeature(featureKey) {
    return this._hasFeature(featureKey);
  }

  syncJwks() {
    this._check(this._syncJwks());
  }

  deactivate() {
    this._check(this._deactivate());
  }

  _check(code) {
    if (code !== Status.OK) {
      throw new FonitasError(code);
    }
  }
}

module.exports = { FonitasClient, FonitasError, Status, Tier, tierFromCode };
