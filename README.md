# fonitas-license-sdk
Official multi-language thin FFI SDK wrappers (Go, Python, C#/.NET, Swift, PHP) for the Fonitas License System (v2.0.0), powered by the panic-safe Rust native core (libfonitas_core) with offline Ed25519 verification.
# fonitas-license-sdk

![Spec Version](https://img.shields.io/badge/spec-v2.0.0-0284c7?style=flat-square)
![Core Engine](https://img.shields.io/badge/core-Rust%20C--ABI-ea580c?style=flat-square)
![Crypto](https://img.shields.io/badge/crypto-Ed25519%20Offline-16a34a?style=flat-square)
![Architecture](https://img.shields.io/badge/wrappers-Zero--Logic%20FFI-334155?style=flat-square)
![License](https://img.shields.io/badge/license-MIT-0f172a?style=flat-square)

**`fonitas-license-sdk`** is the official multi-language SDK monorepo for the **Fonitas License System (`v2.0.0`)**. It provides lightweight, idiomatic, **zero-logic FFI wrappers** for **Go**, **Python**, **C# (.NET)**, **Swift**, and **PHP**, all backed by a single compiled Rust native engine (`libfonitas_core`).

---

## Table of Contents

- [Architectural Philosophy](#architectural-philosophy)
- [How It Works](#how-it-works)
- [Supported Languages & Directory Structure](#supported-languages--directory-structure)
- [Core Security Guarantees](#core-security-guarantees)
- [Standardized API Surface](#standardized-api-surface)
- [Quick Start Examples](#quick-start-examples)
- [Status Codes & License Tiers](#status-codes--license-tiers)
- [Native Core Binaries (`libfonitas_core`)](#native-core-binaries-libfonitas_core)
- [Security & Reporting](#security--reporting)
- [License](#license)

---

## Architectural Philosophy

Maintaining separate cryptographic verifiers, clock-tampering guards, and offline lease parsers across five programming languages leads to subtle security bugs and behavioral drift. The Fonitas SDK follows three strict principles:

1. **Single Source of Truth (Rust Core):** All Ed25519 signature verification, 14-day offline lease evaluation, monotonic clock checking, and OS secure storage access live exclusively inside the compiled Rust binary (`libfonitas_core`).
2. **Zero-Logic Wrapper Rule:** Every language folder in this repository is a **thin FFI bridge**. Wrappers never parse JWTs, perform cryptographic math, or make entitlement decisions—they only marshal strings and primitive types across the C-ABI boundary.
3. **Fail-Closed by Default:** Any missing binary, null pointer, invalid UTF-8 string, expired lease, clock rollback, or internal error immediately resolves to an invalid (`false` / `Tier::None`) state.

---

## How It Works

```mermaid
flowchart LR
    subgraph App["Your Application"]
        Code["Host App\n(Go / Python / C# / Swift / PHP)"]
        SDK["fonitas-license-sdk\n(Thin Zero-Logic Wrapper)"]
        Core["libfonitas_core\n(Compiled Rust Binary)"]
        Store[("OS Secure Storage\nKeychain / DPAPI / Secret Service")]

        Code --> SDK
        SDK <-->|"Panic-Safe C-ABI / FFI"| Core
        Core <--> Store
    end

    API["Fonitas License API\n(Ed25519 Authority)"] -.->|"1. Online Activation (14-Day Lease)"| Core
    API -.->|"2. Periodic JWKS Sync (72h)"| Core
```

1. **Online Activation (Once):** Your app calls `activate(license_code)`. The Rust core binds the device fingerprint, contacts the Fonitas API, verifies the Ed25519-signed lease token, and persists it in OS secure storage.
2. **Offline Verification (Daily / `< 0.2ms`):** Your app calls `is_valid()`, `get_tier()`, or `has_feature("...")`. The Rust core verifies the signature, expiration, hardware fingerprint, and monotonic clock completely offline.
3. **Background Sync (Every 72h):** Calling `sync_jwks()` refreshes public keys and checks revocations against the pinned Fonitas root key.

---

## Supported Languages & Directory Structure

| Directory | Language / Runtime | Binding Mechanism | Target Platforms |
| :--- | :--- | :--- | :--- |
| [`go/`](./go) | **Go** (Wails, CLI, Desktop) | `cgo` (`libfonitas_core`) | macOS, Windows, Linux |
| [`python/`](./python) | **Python** (Desktop & Android) | `ctypes` (`.so` / `.dll` / `.dylib`) | macOS, Windows, Linux, Android |
| [`dotnet/`](./dotnet) | **C# / .NET** | P/Invoke (`[DllImport]`) | Windows, macOS, Linux |
| [`swift/`](./swift) | **Swift** (macOS / iOS) | C-Bridge / `XCFramework` | macOS (Universal), iOS (ARM64) |
| [`php/`](./php) | **PHP 8.4+** (Server / CLI) | `FFI::cdef()` (+ Pure PHP `ext-sodium` fallback for shared hosting) | Linux, macOS, Windows |

---

## Core Security Guarantees

* **Ed25519 Asymmetric Verification:** Fast, constant-time signature verification with a pinned root public key compiled directly into the Rust binary.
* **14-Day Offline Lease Window:** Applications work reliably offline while still enforcing subscription renewals and revocations.
* **Anti-Rollback Clock Guard:** Persists a monotonic `high_water_mark` in OS-protected storage (macOS Keychain, Windows DPAPI, Linux Secret Service, Android Keystore) to detect and block system clock manipulation.
* **Panic-Safe FFI Boundary:** Every `extern "C"` call is wrapped in `std::panic::catch_unwind`, ensuring a Rust panic never crashes or corrupts the host language runtime.

---

## Standardized API Surface

Every language SDK exposes the same minimal, consistent interface mapped directly to `include/fonitas_core.h`:

| Operation | C-ABI Function | Purpose |
| :--- | :--- | :--- |
| **Initialize** | `fonitas_init(app_slug, storage_dir)` | Initializes the runtime and binds to OS secure storage for your `app_slug`. |
| **Activate** | `fonitas_activate(license_code)` | Activates a license key online, verifies the Ed25519 lease, and stores it securely. |
| **Validate** | `fonitas_is_valid()` | Performs full offline verification (signature, expiry, clock guard, machine fingerprint). |
| **Get Tier** | `fonitas_get_tier()` | Returns the active license tier (`0=None`, `1=Lite`, `2=Pro`, `3=Premium`, `4=Ultra`). |
| **Check Feature** | `fonitas_has_feature(feature_key)` | Returns `true` if the verified lease grants the requested feature flag. |
| **Sync JWKS** | `fonitas_sync_jwks()` | Performs the 72-hour JWKS refresh and validates `meta_sig` against the pinned root key. |
| **Deactivate** | `fonitas_deactivate()` | Clears local secure storage and releases the local seat. |

---

## Quick Start Examples

### Go (Wails / Desktop)
```go
if err := fonitas.Init("infrasible_desktop", "/tmp/fonitas"); err != nil {
    log.Fatal(err)
}

if fonitas.IsValid() && fonitas.HasFeature("ssh_sync") {
    // Unlock Pro/Ultra feature
}
```

### Python (Desktop & Android)
```python
from fonitas import FonitasClient

client = FonitasClient(lib_path="./libfonitas_core.so")
client.init("my_python_app", "/tmp/fonitas")

if client.is_valid() and client.has_feature("pro_export"):
    print("License valid, tier:", client.get_tier())
```

### C# (.NET)
```csharp
FonitasCore.Init("my_dotnet_app", AppContext.BaseDirectory);

if (FonitasCore.IsValid() && FonitasCore.HasFeature("multi_vault"))
{
    var tier = FonitasCore.GetTier();
}
```

### PHP 8.4+ (FFI)
```php
$license = new \Fonitas\License\Client(__DIR__ . '/libfonitas_core.so');
$license->init('my_php_app', sys_get_temp_dir());

if (!$license->isValid()) {
    throw new \RuntimeException('Invalid or expired Fonitas license.');
}
```
> **Shared Hosting Note:** On PHP environments where `ext-ffi` is disabled, use the Pure PHP Ed25519 verifier included in `php/` backed by native `ext-sodium`.

---

## Status Codes & License Tiers

### Status & Error Codes
| Code | Constant | Meaning |
| :--- | :--- | :--- |
| `0` | `FONITAS_OK` | Operation succeeded. |
| `-1` | `FONITAS_ERR_INVALID_ARG` | Null pointer or invalid UTF-8 argument. |
| `-2` | `FONITAS_ERR_CRYPTO_FAIL` | Ed25519 signature or JWKS `meta_sig` verification failed. |
| `-3` | `FONITAS_ERR_EXPIRED` | Lease token or license has expired. |
| `-4` | `FONITAS_ERR_CLOCK_ROLLBACK` | System clock rollback detected against `high_water_mark`. |
| `-5` | `FONITAS_ERR_MACHINE_MISMATCH` | Hardware fingerprint does not match the bound lease. |
| `-6` | `FONITAS_ERR_NETWORK` | Unable to reach Fonitas API during activation or sync. |
| `-7` | `FONITAS_ERR_STORAGE` | Failed to read or write OS secure storage. |
| `-99` | `FONITAS_ERR_INTERNAL_PANIC` | Internal panic caught safely at the FFI boundary (fail-closed). |

### License Tiers
| Value | Tier |
| :--- | :--- |
| `0` | `None` (Unlicensed / Invalid) |
| `1` | `Lite` |
| `2` | `Pro` |
| `3` | `Premium` |
| `4` | `Ultra` |

---

## Native Core Binaries (`libfonitas_core`)

This repository contains **only** the public thin language wrappers and the C header (`include/fonitas_core.h`). Precompiled native binaries for each platform are distributed via official Fonitas releases with `SHA256SUMS.txt`:

* **Linux (x86_64 / ARM64):** `libfonitas_core.so`
* **macOS (Universal — Apple Silicon + Intel):** `libfonitas_core.dylib`
* **Windows (x86_64):** `fonitas_core.dll`
* **iOS (ARM64):** `FonitasCore.xcframework`
* **Android (ARM64):** `libfonitas_core.so`

Always verify the SHA-256 checksum of downloaded binaries before bundling them into your application.

---

## Security & Reporting

* **No Private Keys:** This public repository never contains private signing keys, customer tokens, or proprietary server logic.
* **Vulnerability Disclosure:** If you discover a security issue in any wrapper or FFI binding, please report it privately to the Fonitas security team instead of opening a public GitHub issue.

---

## License

The thin language wrappers in this repository are licensed under the **MIT License**.
The compiled native core engine (`libfonitas_core`) is **Proprietary** — Copyright © 2026 **Fonitas**. All rights reserved.
