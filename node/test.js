"use strict";

const path = require("path");
const { FonitasClient, FonitasError, Status, Tier, tierFromCode, HEADER_PATH } = require("./index");

const lib =
  process.env.FONITAS_CORE_LIB ||
  path.resolve(__dirname, "../../fonitas-license-core/target/debug/libfonitas_core.dylib");

let failed = 0;
function check(ok, message) {
  if (ok) {
    console.log(`ok  ${message}`);
    return;
  }
  failed += 1;
  console.error(`FAIL ${message}`);
}

check(require("fs").existsSync(HEADER_PATH), "shared header is present");
check(new FonitasError(Status.EXPIRED).message === "fonitas: lease expired", "expired status message");
check(tierFromCode(99) === Tier.NONE, "unknown tier fails closed");

const client = new FonitasClient(lib);
check(client.isValid() === false, "invalid before init");
check(client.hasFeature("ssh_sync") === false, "feature denied before init");
check(client.getTier() === Tier.NONE, "tier none before init");

try {
  client.init("", "");
  check(false, "empty slug should throw");
} catch (err) {
  check(err instanceof FonitasError && err.status === Status.INVALID_ARG, "empty slug is invalid arg");
}

client.init("fonitas_sdk_node_test", "");
check(client.isValid() === false, "invalid without a lease");
check(client.getTier() === Tier.NONE, "tier none without a lease");
check(client.hasFeature("pro_export") === false, "feature denied without a lease");

try {
  client.activate("");
  check(false, "empty license code should throw");
} catch (err) {
  check(err instanceof FonitasError && err.status === Status.INVALID_ARG, "empty license code is invalid arg");
}

client.deactivate();
check(true, "deactivate without a lease");

if (failed !== 0) {
  process.exit(1);
}
