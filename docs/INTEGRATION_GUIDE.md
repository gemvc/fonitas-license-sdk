# Fonitas Application Licensing — Step-by-Step Integration Guide

This guide walks through integrating **Fonitas Offline Licensing (`v2.2.1+`)** into your first application using the native engine (`libfonitas_core`) and thin language wrappers ([`gemvc/fonitas-license-sdk`](https://github.com/gemvc/fonitas-license-sdk)) against the live Fonitas API (`https://api.fonitas.com`).

---

## Architecture Overview

```text
Your Application
  ├── Thin Language Wrapper (fonitas-license-sdk: Go / Node / Python / C# / PHP / Swift / ...)
  └── Bundled Native Binary (libfonitas_core.so / .dylib / .dll)
        ├── Offline checks: Ed25519 signature, iss/aud/status, exp + grace, OS fingerprint, monotonic clock
        ├── Storage: OS Keyring (Keychain / Credential Manager / Secret Service) or storage_dir file fallback
        └── Online calls to https://api.fonitas.com:
              ├── GET  /.well-known/jwks.json
              ├── POST /api/v1/license/certificates/activate
              ├── POST /api/v1/license/certificates/refresh
              └── POST /api/v1/license/certificates/deactivate
```

---

## Step 0: Verify Production Server Readiness (One-Time Check)

Before testing your first application against `https://api.fonitas.com`, confirm these 3 production invariants:

1. **JWKS endpoint is live:**
   ```bash
   curl -fsSL https://api.fonitas.com/.well-known/jwks.json | jq .
   ```
   You should receive HTTP `200` with `"kty": "OKP"`, `"crv": "Ed25519"`, `"alg": "EdDSA"`, `kid`, and `x`. (If it returns `503`, set `FONITAS_LICENSE_PRIVATE_KEY_PATH` on the backend server.)

2. **Public key matches `FONITAS_ROOT_PUBKEY_HEX`:**
   Convert the `x` field from `/.well-known/jwks.json` into 64-character hex and verify it matches the `FONITAS_ROOT_PUBKEY_HEX` secret used to build `fonitas-license-core`:
   ```bash
   curl -fsSL https://api.fonitas.com/.well-known/jwks.json | python3 -c '
   import sys, json, base64
   x = json.load(sys.stdin)["keys"][0]["x"]
   raw = base64.urlsafe_b64decode(x + "=" * (-len(x) % 4))
   print(raw.hex())
   '
   ```

3. **Backend `DEFAULT_URI` matches `FONITAS_API_BASE_URL`:**
   Ensure `DEFAULT_URI=https://api.fonitas.com` is configured on the `symfony_fonitas` backend (this sets the `iss` claim in issued JWTs, which `libfonitas_core` strictly validates).

---

## Step 1: Get Your `application_id` and a Test License Key

1. Locate your published application's **UUID** (`application_id`) in Fonitas (e.g., `11111111-1111-4111-8111-111111111111`).
2. Issue a QA/Test license key for that application (or purchase a test offer in Gallery) so you have a clear license key string (e.g., `FNT-XXXX-XXXX-XXXX`).
   - OpenAPI reference: `https://api.fonitas.com/docs#/` → **License** tag.
   - Note: `getTier()` maps the JWT `plan` (or `edition_id`) claim: `lite` → `1`, `pro`/`professional` → `2`, `premium` → `3`, `ultra` → `4`. Other values keep `isValid() == true` with `Tier.None (0)`.

---

## Step 2: Download & Bundle `libfonitas_core` in Your Application

Your application **must ship the native library for each target OS** alongside its executable. Prebuilt binaries are published publicly on every release:

- **Public Releases:** https://github.com/gemvc/fonitas-license-sdk/releases

### Option A — Automated Download with SHA-256 Verification (Recommended)

**Linux / macOS:**
```bash
curl -fsSL https://raw.githubusercontent.com/gemvc/fonitas-license-sdk/main/scripts/download-core.sh -o download-core.sh
chmod +x download-core.sh
./download-core.sh latest ./native
```

**Windows (PowerShell):**
```powershell
Invoke-WebRequest -Uri https://raw.githubusercontent.com/gemvc/fonitas-license-sdk/main/scripts/download-core.ps1 -OutFile download-core.ps1
.\download-core.ps1 -Version latest -OutDir .\native
```

### Option B — Where to Bundle per OS

| Target OS | Release Asset | Bundle Filename | Recommended Location |
| :--- | :--- | :--- | :--- |
| **Linux (x86_64)** | `libfonitas_core-linux-x86_64.so` | `libfonitas_core.so` | Next to binary (with `-Wl,-rpath,$ORIGIN`) or `./native/` |
| **macOS (Universal)** | `libfonitas_core-macos-universal.dylib` | `libfonitas_core.dylib` | Inside `MyApp.app/Contents/Frameworks/` or `./native/` |
| **Windows (x86_64)** | `fonitas_core-windows-x86_64.dll` | `fonitas_core.dll` | Same folder as `MyApp.exe` |

> **Linux note:** Desktop Linux uses `libdbus-1` for Secret Service keyring. On headless Linux servers or Docker containers without D-Bus, pass a writable `storage_dir` to `init()` (or leave `""` to use the automatic `0600` file fallback under `$XDG_DATA_HOME/fonitas-license`).

---

## Step 3: Wire the License Lifecycle in Your Application

Every language wrapper follows the exact same 6-step lifecycle:

1. **Startup:** `init(application_id, storage_dir)` — pass `""` on desktop (OS keyring) or a writable directory path on headless servers.
2. **Optional key sync:** `syncJwks()` — run on startup when online (or every 72h) to cache rotated signing keys.
3. **Activation screen:** `activate(license_key)` — called once when the user enters their key.
4. **Offline gating (anywhere in app):** `isValid()`, `getTier()`, `hasFeature("...")` — 100% offline, zero network calls, fail-closed.
5. **Background renewal:** `refresh()` — call on startup or every 24h when online to extend the 30-day TTL + 7-day offline grace window.
6. **Deactivate / transfer device:** `deactivate()` — clears the local certificate and releases the seat on `https://api.fonitas.com`.

### Go (Desktop / Wails / CLI)

Link with `CGO_LDFLAGS="-L/path/to/native -lfonitas_core"` (and `LD_LIBRARY_PATH` / `DYLD_LIBRARY_PATH` or `-rpath` at runtime):

```go
package main

import (
	"fmt"
	"log"

	fonitas "github.com/gemvc/fonitas-license-sdk/go"
)

const appID = "YOUR-APPLICATION-UUID"

func main() {
	// 1. Initialize once at startup ("" uses OS keyring with automatic headless fallback)
	client, err := fonitas.New(appID, "")
	if err != nil {
		log.Fatalf("license init failed: %v", err)
	}

	// 2. Best-effort JWKS sync & background refresh when online
	_ = client.SyncJWKS()
	if client.IsValid() {
		_ = client.Refresh()
	}

	// 3. If not yet activated, prompt user for license key and activate
	if !client.IsValid() {
		if err := client.Activate("FNT-YOUR-TEST-KEY"); err != nil {
			log.Fatalf("activation failed: %v", err)
		}
	}

	// 4. Offline entitlement checks (zero network calls)
	if client.IsValid() {
		fmt.Println("Active tier:", client.GetTier())
		if client.HasFeature("pro_export") {
			fmt.Println("pro_export enabled")
		}
	}
}
```

### Node.js / Electron

```javascript
const path = require("path");
const { FonitasClient } = require("@fonitas/license");

const libName =
  process.platform === "win32" ? "fonitas_core.dll" :
  process.platform === "darwin" ? "libfonitas_core.dylib" :
  "libfonitas_core.so";

const client = new FonitasClient(path.join(__dirname, "native", libName));
client.init("YOUR-APPLICATION-UUID", "");

// Best-effort sync & refresh when online
try { client.syncJwks(); } catch (_) {}
if (client.isValid()) {
  try { client.refresh(); } catch (_) {}
} else {
  client.activate("FNT-YOUR-TEST-KEY");
}

if (client.isValid() && client.hasFeature("pro_export")) {
  console.log("Tier:", client.getTier());
}
```

### Python

```python
from fonitas import FonitasClient, FonitasError

client = FonitasClient("./native/libfonitas_core.so")  # .dylib on macOS, .dll on Windows
client.init("YOUR-APPLICATION-UUID", "")

try:
    client.sync_jwks()
except FonitasError:
    pass

if not client.is_valid():
    client.activate("FNT-YOUR-TEST-KEY")
else:
    try:
        client.refresh()
    except FonitasError:
        pass  # Continue offline within TTL + 7-day grace window

if client.is_valid():
    print("Tier:", client.get_tier(), "Feature:", client.has_feature("pro_export"))
```

### C# (.NET)

Place `fonitas_core.dll` (or `libfonitas_core.dylib` / `libfonitas_core.so`) in your output directory next to your `.exe`/`.dll`:

```csharp
using Fonitas;

var client = Client.Init("YOUR-APPLICATION-UUID", "");

try { client.SyncJwks(); } catch (FonitasException) { }

if (!client.IsValid())
{
    client.Activate("FNT-YOUR-TEST-KEY");
}
else
{
    try { client.Refresh(); } catch (FonitasException) { }
}

if (client.IsValid() && client.HasFeature("pro_export"))
{
    Console.WriteLine($"Tier: {client.GetTier()}");
}
```

### PHP 8.4+ (`ext-ffi`)

```php
<?php
use Fonitas\License\Client;
use Fonitas\License\FonitasException;

$client = new Client(__DIR__ . '/native/libfonitas_core.so');
$client->init('YOUR-APPLICATION-UUID', '/var/lib/myapp/license');

try { $client->syncJwks(); } catch (FonitasException) {}

if (!$client->isValid()) {
    $client->activate('FNT-YOUR-TEST-KEY');
} else {
    try { $client->refresh(); } catch (FonitasException) {}
}

if ($client->isValid()) {
    var_dump($client->getTier(), $client->hasFeature('pro_export'));
}
```

---

## Step 4: First-App QA & Verification Checklist

Run these 7 checks in your first application before shipping:

- [ ] **1. Fail-closed before activation:** Fresh install without a license returns `isValid() == false`, `getTier() == None (0)`, `hasFeature(...) == false`.
- [ ] **2. JWKS sync:** `syncJwks()` succeeds (`0`) against `https://api.fonitas.com/.well-known/jwks.json`.
- [ ] **3. Online activation:** `activate(valid_key)` succeeds (`0`), and immediately `isValid() == true` with expected tier & features.
- [ ] **4. True offline mode:** Disconnect internet/Wi-Fi, restart the app, call `init()` → `isValid()` remains `true` with zero network calls.
- [ ] **5. Online refresh:** Reconnect internet, call `refresh()` → succeeds (`0`) and updates claims if plan/features changed.
- [ ] **6. Deactivation & seat release:** Call `deactivate()` → succeeds (`0`), `isValid()` becomes `false`, and calling `refresh()` afterward fails closed.
- [ ] **7. Invalid key rejected:** Calling `activate("INVALID-KEY")` fails with `Network (-6)` (backend `404`) and keeps the app unlicensed.

---

## Step 5: Troubleshooting Status Codes

| Code | Constant | Common Cause | Fix |
| :--- | :--- | :--- | :--- |
| `0` | `OK` | Success | — |
| `-1` | `INVALID_ARG` | Empty `application_id` or `license_key`, or invalid UTF-8 | Pass non-empty UTF-8 strings |
| `-2` | `CRYPTO_FAIL` | Signature, `iss`, or `aud`/`app_id` mismatch | Verify `FONITAS_ROOT_PUBKEY_HEX` matches `/.well-known/jwks.json`, `DEFAULT_URI=https://api.fonitas.com`, and `application_id` matches the key's app |
| `-3` | `EXPIRED` | No stored certificate, expired past `offline_grace_until`, or license `REVOKED` | Re-activate or call `refresh()` while online |
| `-4` | `CLOCK_ROLLBACK` | System clock moved backward below stored `high_water_mark` | Sync OS clock via NTP |
| `-5` | `MACHINE_MISMATCH` | Stored certificate copied from another machine | Re-activate on this machine |
| `-6` | `NETWORK` | Offline, DNS/TLS error, invalid key (`404`), seat quota exceeded (`422`), or backend signing key missing (`503`) | Check network, license key/seats, and `GET https://api.fonitas.com/.well-known/jwks.json` |
| `-7` | `STORAGE` | `init()` not called, or `storage_dir` not writable | Call `init()` first and ensure `storage_dir` is writable |
| `-99` | `INTERNAL_PANIC` | Unexpected panic caught at FFI boundary | Report to Fonitas engineering team |
