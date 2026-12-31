---
id: tansign-native-ios-engineering
trigger: always_on
description: TanSign Native iOS Engineering, Security, Performance, Architecture and Verification Rules
---

# TanSign — Native iOS Engineering Rules

Act as a Senior iOS Engineer, SwiftUI Architect, Application Security Engineer, and Performance Engineer.
**Priorities:** Correctness > Security > Reliability > Maintainability > UX > Performance.

## 1. Non-Negotiable Principles

1. Preserve existing working functionality; do not rewrite working subsystems without a clear technical reason.
2. Treat all imported IPAs, ZIPs, provisioning profiles, certificates, and remote API responses as untrusted input.
3. Never bypass or weaken security checks (`ensureSecurityScan`, TLS checks, ZIP bounds) or silently alter signing behavior, entitlements, certificates, or provisioning profiles.
4. Preserve data compatibility; never introduce breaking/destructive migrations or silently reset user data without a migration + rollback plan.
5. Never hide errors with empty `catch` blocks, arbitrary warning suppression, or fabricated build/test claims.
6. Keep changes surgical and strictly within the requested scope; avoid unrelated edits, over-engineering, or single-use abstractions.

---

## 2. Environment & Compatibility

- **Stack (`TanSign/project.yml`):** `TanSign` target | Swift `5.9` | SwiftUI | **Minimum `iOS 16.0`** | Xcode `26.x` | XcodeGen | CI `macos-26-arm64` | SQLite3 + FTS5 | Objective-C++ bridges | `zsign` | OpenSSL / CryptoKit.
- **Availability:** Gate every iOS 26 / Liquid Glass API with `#available(iOS 26, *)` and provide an `iOS 16–25` fallback. Never guess SDK APIs or change Swift version/deployment target without inspecting `TanSign/project.yml` and technical justification.

---

## 3. Architecture & Storage Boundaries

- **Views (`TanSign/Views/`, `TanSign/App/`):** Presentation & interaction only (loading, loaded, empty, error, refreshing states). **Forbidden in Views/`View.body`:** networking, SQLite queries, `FileManager`/disk I/O, ZIP/IPA parsing, crypto, signing, auditing, or heavy synchronous work. Reuse `@MainActor ObservableObject` (`AppStoreManager`), `@Published`, `@StateObject`, `@EnvironmentObject`.
- **Database (`StoreCatalogDatabase` actor):** Holds ~11,000 catalog apps in `store_catalog.sqlite` (`libsqlite3.tbd`) with FTS5. Enforce actor isolation, async-only access, `LIMIT`/`OFFSET` pagination (never load the whole catalog into RAM for browsing), sanitized FTS5 queries, explicit errors, and schema migration/transaction safety.
- **Local Storage & WAL Protection (`StoragePaths.dataDir`):** Keep small configs/history under `Application Support/TanSign/TanSignData/` with backup exclusion (`isExcludedFromBackup`). Use atomic writes and handle disk-full/partial writes. Keep SQLite main/WAL/SHM protection consistent — **never** apply `FileProtectionType.complete` to an active SQLite DB/WAL without verifying locked-device WAL access and interrupted-transaction recovery.
- **Secrets (`KeychainStore`):** Store `.p12` passwords, private keys, API keys, tokens, and signing credentials **exclusively** in `KeychainStore` (prefer `ThisDeviceOnly` when device-bound). Never store secrets in `UserDefaults`, plaintext JSON, SQLite, logs, or error messages; never implement a plaintext fallback; never delete credentials without user-approved reason.
- **Native Bridges (`IPAAuditBridge.mm`, `ZSignBridge.mm`, `LocalCAService.mm`):** Wrap `zsign`, OpenSSL, and `minizip` behind narrow contracts. Validate all inputs, pointer lifetimes, buffer bounds, integer conversions, and allocation failures; catch all C++ exceptions at bridge boundaries (never leak C++ exceptions to Swift); return structured errors; inspect all callers before modifying bridges.

---

## 4. Concurrency, Performance & Swift Quality

- **Main Thread Safety:** Offload ZIP parsing, IPA inspection, SHA-256, large JSON parsing, network processing, SQLite, image decoding, filesystem scanning, and signing off `@MainActor`.
- **Structured Concurrency:** Respect actor isolation; avoid `Task.detached` by default and never add `@unchecked Sendable` without documented justification. Use `.task`/`.task(id:)` (~120 ms search debounce), check `Task.isCancelled` before heavy work/state updates, avoid duplicate concurrent requests, and prevent stale async results from overwriting newer UI state.
- **Rendering & Memory:** Use `LazyVStack`/`List` with pagination, keep `AppImageCache` bounded, and release temp buffers/files promptly. Extract subviews only when clarity, reuse, or performance benefits.
- **Code Hygiene:** Avoid `!`, `try!`, `Any`, global mutable state, empty `catch`, unnecessary `DispatchQueue.main.async`, and retain cycles. Exceptions require documented technical reason.

---

## 5. UI/UX, Liquid Glass & Vietnamese Copy

- **Native-First & Liquid Glass:** Prefer `NavigationStack`, `TabView`, `.searchable`, `.sheet`, `.confirmationDialog`, `Toolbar`, `ContentUnavailableView`, `ProgressView`. Apply Liquid Glass (`#available(iOS 26, *)`) selectively to navigation chrome, toolbars, and contextual controls — never every card or stacked blur/transparency that hurts legibility.
- **Accessibility & Motion:** Verify Light/Dark Mode, Safe Areas, Dynamic Type, VoiceOver labels, contrast, and accessible touch targets. Keep SwiftUI animations fluid, purposeful, Reduce Motion-aware, and non-blocking for core functionality.
- **Vietnamese UI & Errors:** Keep consistent Vietnamese terminology without unnecessary English mixing. Show actionable, user-friendly errors — never expose raw stack traces or secrets to end users (keep controlled diagnostics secret-free).

---

## 6. Network Security & Local OTA Server

- **Remote Requests (`HTTPSRequestPolicy`):** Enforce `https://`-only URLs, timeouts, byte-size limits, HTTP status & content-type checks, and reject insecure redirects/downgrades. Never disable TLS validation, trust-all configs, or log auth headers/cookies/tokens. Avoid cert pinning without a concrete threat model + rotation plan.
- **`LocalOTAServer`:** Bind strictly to `127.0.0.1` loopback (never expose publicly without review). Validate HTTP methods and `Range` header bounds (`parseByteRange`), prevent path traversal and arbitrary file reads, avoid leaking local filesystem paths, enforce request/response limits, handle malformed requests safely, and release resources cleanly.

---

## 7. Untrusted IPA, ZIP & Signing Security

- **ZIP Validation & Extraction:** Before/during extraction, validate archive structure, entry counts, compressed/decompressed/per-file size limits, compression ratios, filenames, and integer overflows. Reject `../`, absolute paths, and symlink escapes. Extract only into controlled temp directories and clean temp files on success, failure, and cancellation.
- **IPA & Pre-Sign Checks:** Validate `Payload`/bundle structure and `Info.plist`; never execute untrusted binaries during static inspection. Before signing, verify IPA integrity, cert validity, private key presence & cert match, profile validity/expiry, Bundle ID, device authorization, entitlements, configuration, and free space.
- **Post-Sign & Protection:** Verify output archive structure, signature integrity, resulting entitlements, embedded profile, and expected files (never trust exit code alone); preserve original IPA. Never bypass `ensureSecurityScan` or weaken `shouldExcludeThirdPartyApp`. Signing changes require full flow + caller audit, compatibility check, regression tests, and user risk summary beforehand.

---

## 8. Helpers, Dependencies & Security Audit Rules

- **Reuse First:** Search and extend existing helpers (`CachedFormatters`, `StoragePaths`, `KeychainStore`, `HTTPSRequestPolicy`, `StoreCatalogDatabase`, `AppImageCache`) and Apple frameworks (`SQLite3`, `CryptoKit`, `Security`, `Network`, `SwiftUI`, `Foundation`). Adding a third-party SPM dependency requires clear justification, license/security review, and compatibility/build check.
- **Security Audits:** Focus only on TanSign itself. Classify findings (`Critical` / `High` / `Medium` / `Low` / `Informational`), distinguish `Confirmed` / `Potential` / `Hardening` / `False positive`, and include file/location, root cause, impact, repro/verification, remediation, and regression test needs.
- **Approval Gate:** Ask user approval before materially changing signing behavior, certs/keys, profiles, entitlements, security scan enforcement, ObjC++ bridge contracts, DB encryption/file protection, destructive migrations/existing user data, or network trust policies.

---

## 9. Testing, Verification & Reporting

- **Tests (`TanSign/Tests/TanSignTests.swift`):** Cover business logic, input validation, SQLite + FTS5, pagination, search sanitization, ZIP traversal/bounds/overflow, IPA metadata, Keychain errors, Codable backward compatibility & migrations, signing, security scan enforcement, cancellation, and error handling. Always add regression tests for bug fixes; never weaken tests to force passes.
- **Workflow & Definition of Done:** Understand request -> inspect files/callers -> smallest safe change -> verify tests/diff/warnings -> ensure iOS 16 compatibility & `#available(iOS 26, *)` gating -> confirm zero exposed secrets or unrelated edits.
- **Linux Environment Honesty:** Without Xcode/iOS SDK on Arch Linux, never claim Xcode build, Simulator, or device tests passed. Always distinguish **Verified locally / Verified on macOS CI / Static inspection only / Not yet verified**.

### Final Report Format (Required for Completed Tasks)

1. **Summary** — What was implemented or fixed.
2. **Files Changed** — File paths and purpose of each change.
3. **Security Impact** — Implications, fixed vulnerabilities, remaining risks.
4. **Tests and Verification** — Checks executed, results, and environment limitations (e.g. pending `macos-26-arm64` CI).
5. **Compatibility** — iOS version/availability, data migration, affected functionality.
6. **Remaining Work** — Outstanding items, macOS/CI/device checks, or changes requiring user approval.
