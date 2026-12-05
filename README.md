# fonitas-license-sdk

![Version](https://img.shields.io/badge/version-v2.2.1-0284c7?style=flat-square)
![Core Engine](https://img.shields.io/badge/core-Rust%20C--ABI-ea580c?style=flat-square)
![Crypto](https://img.shields.io/badge/crypto-Ed25519%20Offline-16a34a?style=flat-square)
![Architecture](https://img.shields.io/badge/wrappers-Zero--Logic%20FFI-334155?style=flat-square)
![License](https://img.shields.io/badge/license-Apache%202.0-0f172a?style=flat-square)

**`fonitas-license-sdk`** is the official multi-language SDK for the **Fonitas License System (`v2.2.1`)**. Every language folder is a thin, zero-logic FFI wrapper over one native engine, `libfonitas_core` (connecting to `https://api.fonitas.com`).

Wrappers: **Go**, **Python**, **C# (.NET Standard 2.0 and .NET 10)**, **PHP**, **Java**, **Node.js**, **Swift**, **Kotlin**, **C++**, **Ruby**, **Dart**, and **Rust**.

> **First-time setup?** Follow the step-by-step [**Application Integration Guide**](./docs/INTEGRATION_GUIDE.md) for downloading, bundling, wiring, and QA testing `libfonitas_core` in your app.

---

## Table of Contents

- [Architectural Philosophy](#architectural-philosophy)
- [How It Works](#how-it-works)
- [Supported Languages](#supported-languages)
- [Core Security Guarantees](#core-security-guarantees)
- [Standardized API Surface](#standardized-api-surface)
- [Quick Start Examples](#quick-start-examples)
- [Status Codes & License Tiers](#status-codes--license-tiers)
- [Native Core Binaries](#native-core-binaries)
- [Security & Reporting](#security--reporting)
- [License](#license)

---

## Architectural Philosophy

The native core is the only place that verifies signatures, evaluates leases, checks the clock, or touches OS secure storage. Wrappers do not parse JWTs or decide entitlements. They load `libfonitas_core`, pass UTF-8 strings in, and return the status code, bool, or tier that the core produced.

A missing library, empty argument, expired lease, clock rollback, or native error fails closed: `isValid` is false and the tier is none. Methods that return a status throw (or, in Go, return an error) when the code is not zero. The native runtime is process-wide, so a second init replaces it.

`storage_dir` is forwarded to `fonitas_init`. Pass an empty string `""` to use OS secure storage (Keychain / Credential Manager / Secret Service), or a writable directory path to use `0600` file-backed storage (recommended for headless Linux servers and containers without D-Bus).

---

## How It Works

```mermaid
flowchart LR
    subgraph App["Your Application"]
        Code["Host App"]
        SDK["fonitas-license-sdk"]
        Core["libfonitas_core"]
        Store[("OS Secure Storage")]

        Code --> SDK
        SDK <-->|"C-ABI"| Core
        Core <--> Store
    end

    API["Fonitas License API"] -.->|"Activation"| Core
    API -.->|"JWKS sync"| Core
```

1. **Activate once.** `activate(license_code)` asks the core to bind this machine, fetch a signed lease, and store it.
2. **Check offline.** `isValid()`, `getTier()`, and `hasFeature(...)` run inside the core with no network call.
3. **Sync keys.** `syncJwks()` asks the core to refresh the JSON Web Key Set.

---

## Supported Languages

| Directory | Language | Binding | Requirements |
| :--- | :--- | :--- | :--- |
| [`go/`](./go) | Go | cgo | `CGO_LDFLAGS` includes `-lfonitas_core` |
| [`python/`](./python) | Python | ctypes | Python 3.9+ |
| [`dotnet/Fonitas.License`](./dotnet/Fonitas.License) | C# | P/Invoke | .NET Standard 2.0 (.NET Framework 4.6.1+ and .NET Core 2.0+) |
| [`dotnet/Fonitas.License.Core`](./dotnet/Fonitas.License.Core) | C# | P/Invoke | .NET 10 |
| [`php/`](./php) | PHP | `FFI::cdef()` | PHP 8.4+, `ext-ffi` |
| [`java/`](./java) | Java | JNA 5.16.0 | Java 17 |
| [`node/`](./node) | Node.js | [koffi](https://koffi.dev/) | Node.js 18+ |
| [`javascript/`](./javascript) | JavaScript | re-exports [`node/`](./node) | Node.js 18+ |
| [`swift/`](./swift) | Swift | `dlopen` | Swift 6 |
| [`kotlin/`](./kotlin) | Kotlin | JNA 5.16.0 | Kotlin/JVM, Java 17 |
| [`cpp/`](./cpp) | C++ | direct link | C++17, link `-lfonitas_core` |
| [`ruby/`](./ruby) | Ruby | Fiddle | Ruby standard library |
| [`dart/`](./dart) | Dart | `dart:ffi` | Dart 3.3+ |
| [`rust/`](./rust) | Rust | [`libloading`](https://crates.io/crates/libloading) | Rust 1.80+ |

Place `libfonitas_core.so`, `libfonitas_core.dylib`, or `fonitas_core.dll` where the binding can load it. Pass that path to the client constructor, except in Go and C++, which link the library at build time. On Linux the shared library also needs `libdbus-1`.

The shared C ABI header is [`include/fonitas_core.h`](./include/fonitas_core.h) (from the core cbindgen output). Go also keeps a copy under [`go/include/fonitas_core.h`](./go/include/fonitas_core.h). The C++ wrapper declares the same symbols in [`cpp/include/fonitas.hpp`](./cpp/include/fonitas.hpp).

---

## Core Security Guarantees

* **Ed25519 verification** uses the root public key compiled into `libfonitas_core` and cached JWKS keys (`kid`).
* **Offline certificate.** The core enforces issuer, audience, active status, expiry + offline grace window, and machine fingerprint from the stored certificate.
* **Clock guard.** The core stores a monotonic high-water mark in OS secure storage (macOS Keychain, Windows Credential Manager, Linux Secret Service) or `storage_dir`.
* **Panic-safe FFI.** Every exported C function catches a Rust panic and returns a failure code.

---

## Standardized API Surface

| Operation | C function | Wrapper behavior |
| :--- | :--- | :--- |
| Initialize | `fonitas_init(app_slug, storage_dir)` | Prepares the native runtime for `application_id` (`app_slug`). |
| Activate | `fonitas_activate(license_code)` | Exchanges a license key for a signed offline certificate and stores it. |
| Refresh | `fonitas_refresh()` | Renews the stored certificate online using the stored license key. |
| Validate | `fonitas_is_valid()` | Offline check. False on any failure. |
| Get tier | `fonitas_get_tier()` | `0` none, `1` lite, `2` pro, `3` premium, `4` ultra. Unknown values are none. |
| Check feature | `fonitas_has_feature(feature_key)` | True only when the verified certificate lists that feature. |
| Sync JWKS | `fonitas_sync_jwks()` | Fetches, validates, and caches `/.well-known/jwks.json`. |
| Deactivate | `fonitas_deactivate()` | Clears the local certificate and releases the seat on the backend. |
| Free string | `fonitas_free_string(ptr)` | Frees a string allocated by the core. Current wrappers do not receive such strings. |

---

## Quick Start Examples

Library filenames below use the macOS build. On Linux use `libfonitas_core.so`. On Windows use `fonitas_core.dll`.

### Go

Link with `CGO_LDFLAGS="-L/path/to/lib -lfonitas_core"`.

```go
client, err := fonitas.New("infrasible_desktop", "")
if err != nil {
    log.Fatal(err)
}
if client.IsValid() && client.HasFeature("ssh_sync") {
    tier := client.GetTier()
    _ = tier
}
```

`fonitas.Init`, `fonitas.IsValid`, and `fonitas.HasFeature` call the same process-wide runtime.

### Python

```python
from fonitas import FonitasClient

client = FonitasClient(lib_path="./libfonitas_core.dylib")
client.init("my_python_app", "")
if client.is_valid() and client.has_feature("pro_export"):
    print(client.get_tier())
```

### C#

Reference `Fonitas.License` (.NET Standard 2.0) or `Fonitas.License.Core` (.NET 10). The public API is the same.

```csharp
var client = Fonitas.Client.Init("my_dotnet_app", "");
if (client.IsValid() && client.HasFeature("multi_vault"))
{
    var tier = client.GetTier();
}
```

`Fonitas.FonitasCore.Init` stores a process-wide client for the same calls.

### PHP

Requires `ext-ffi`.

```php
$license = new \Fonitas\License\Client(__DIR__ . '/libfonitas_core.dylib');
$license->init('my_php_app', '');
if ($license->isValid() && $license->hasFeature('pro_export')) {
    $tier = $license->getTier();
}
```

### Java

```java
var client = new com.fonitas.license.Client("./libfonitas_core.dylib");
client.init("my_java_app", "");
if (client.isValid() && client.hasFeature("pro_export")) {
    Tier tier = client.getTier();
}
```

### Node.js

Package: `@fonitas/license` in [`node/`](./node). It loads the native library with koffi matching [`include/fonitas_core.h`](./include/fonitas_core.h).

```javascript
const { FonitasClient } = require("@fonitas/license");

const client = new FonitasClient("./libfonitas_core.dylib");
client.init("my_node_app", "");
if (client.isValid() && client.hasFeature("pro_export")) {
    console.log(client.getTier());
}
```

### Swift

```swift
let client = Client(libPath: "./libfonitas_core.dylib")
try client.initRuntime(appSlug: "my_swift_app", storageDir: "")
if client.isValid() && client.hasFeature("pro_export") {
    let tier = client.getTier()
}
```

### Kotlin

```kotlin
val client = Client("./libfonitas_core.dylib")
client.init("my_kotlin_app", "")
if (client.isValid() && client.hasFeature("pro_export")) {
    val tier = client.getTier()
}
```

### C++

Include `cpp/include/fonitas.hpp` and link `-lfonitas_core`.

```cpp
fonitas::Client client;
client.init("my_cpp_app", "");
if (client.is_valid() && client.has_feature("pro_export")) {
    fonitas::Tier tier = client.get_tier();
}
```

### Ruby

```ruby
require "fonitas"

client = Fonitas::Client.new("./libfonitas_core.dylib")
client.init("my_ruby_app", "")
if client.valid? && client.feature?("pro_export")
  puts client.tier
end
```

### Dart

```dart
import 'package:fonitas/fonitas.dart';

final client = FonitasClient('./libfonitas_core.dylib');
client.init('my_dart_app', '');
if (client.isValid() && client.hasFeature('pro_export')) {
  print(client.getTier());
}
```

### Rust

Loads the same shared library as the other wrappers (does not embed the core crate).

```rust
use fonitas::Client;

let client = Client::open("./libfonitas_core.dylib")?;
client.init("my_rust_app", "")?;
if client.is_valid() && client.has_feature("pro_export") {
    let tier = client.get_tier();
}
```

---

## Status Codes & License Tiers

### Status codes

| Code | Name | Meaning |
| :--- | :--- | :--- |
| `0` | OK | The call succeeded. |
| `-1` | Invalid argument | Null, empty, or invalid UTF-8 input. |
| `-2` | Crypto failure | Signature or key verification failed. |
| `-3` | Expired | No lease is stored, or the lease has expired. |
| `-4` | Clock rollback | The clock moved behind the stored high-water mark. |
| `-5` | Machine mismatch | The machine fingerprint does not match the lease. |
| `-6` | Network | Activation or JWKS sync could not reach the API. |
| `-7` | Storage | Secure storage could not be read or written, or init has not run. |
| `-99` | Internal panic | A Rust panic was caught at the FFI boundary. |

### Tiers

| Value | Tier |
| :--- | :--- |
| `0` | None |
| `1` | Lite |
| `2` | Pro |
| `3` | Premium |
| `4` | Ultra |

---

## Native Core Binaries

This repository does not commit prebuilt binaries to git. Every release of `fonitas-license-core` automatically publishes prebuilt binaries, the C header, and `SHA256SUMS.txt` as **public GitHub Release assets** in this repository:

**Public Releases:** https://github.com/gemvc/fonitas-license-sdk/releases

Each release publishes:

* `libfonitas_core-linux-x86_64.so`
* `fonitas_core-windows-x86_64.dll`
* `libfonitas_core-macos-universal.dylib`
* `fonitas_core.h`
* `SHA256SUMS.txt`

### Downloading & Bundling in Your Application

Your application must bundle the native binary for each target OS alongside your executable (or link against it at build time for Go/C++).

**Linux / macOS:**
```bash
./scripts/download-core.sh latest ./native
```

**Windows (PowerShell):**
```powershell
.\scripts\download-core.ps1 -Version latest -OutDir .\native
```

Both scripts download the matching binary from the public GitHub Release, verify its SHA-256 checksum against `SHA256SUMS.txt`, and save it under its standard platform filename (`libfonitas_core.so`, `libfonitas_core.dylib`, or `fonitas_core.dll`).

---

## Security & Reporting

This repository does not contain private signing keys or customer tokens. Report a vulnerability in a wrapper privately to the Fonitas security team rather than in a public issue.

---

## License

The wrappers in this repository are under the **Apache License 2.0**. See [LICENSE](./LICENSE).

`libfonitas_core` is proprietary. Copyright © 2026 Fonitas. All rights reserved.
