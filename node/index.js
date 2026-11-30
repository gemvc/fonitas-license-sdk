"use strict";

const fs = require("fs");
const path = require("path");
const koffi = require("koffi");

const HEADER_PATH = path.join(__dirname, "..", "incude", "fonitas_core.h");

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

/**
 * C prototypes taken from ../incude/fonitas_core.h.
 * The header is the ABI contract; this module only marshals values.
 */
const ABI = `
int32_t fonitas_init(const char *app_slug, const char *_storage_dir);
int32_t fonitas_activate(const char *license_code);
bool fonitas_is_valid(void);
int32_t fonitas_get_tier(void);
bool fonitas_has_feature(const char *feature_key);
int32_t fonitas_sync_jwks(void);
int32_t fonitas_deactivate(void);
void fonitas_free_string(char *ptr);
`;

function assertHeaderPresent() {
  if (!fs.existsSync(HEADER_PATH)) {
    throw new Error(`missing C header: ${HEADER_PATH}`);
  }
}

/** Thin Node wrapper. A second init() replaces the process-wide native runtime. */
class FonitasClient {
  constructor(libPath) {
    assertHeaderPresent();
    const lib = koffi.load(libPath);
    for (const line of ABI.trim().split("\n")) {
      const prototype = line.trim().replace(/;$/, "");
      if (!prototype) continue;
      const name = prototype.match(/\b(fonitas_\w+)\s*\(/)[1];
      this[`_${name}`] = lib.func(`${prototype}`);
    }
  }

  init(appSlug, storageDir) {
    this._check(this._fonitas_init(appSlug, storageDir));
  }

  activate(licenseCode) {
    this._check(this._fonitas_activate(licenseCode));
  }

  isValid() {
    return this._fonitas_is_valid();
  }

  getTier() {
    return tierFromCode(this._fonitas_get_tier());
  }

  hasFeature(featureKey) {
    return this._fonitas_has_feature(featureKey);
  }

  syncJwks() {
    this._check(this._fonitas_sync_jwks());
  }

  deactivate() {
    this._check(this._fonitas_deactivate());
  }

  _check(code) {
    if (code !== Status.OK) {
      throw new FonitasError(code);
    }
  }
}

module.exports = {
  FonitasClient,
  FonitasError,
  Status,
  Tier,
  tierFromCode,
  HEADER_PATH,
};
