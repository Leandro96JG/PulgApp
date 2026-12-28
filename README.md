<div align="center">

<img src="assets/brand/padlink-icon-preview.png" alt="PadLink" width="96" height="96" />

# PadLink

**Turn smartphones into low-latency virtual gamepads for local multiplayer on Windows.**

Play **Pummel Party**, Steam local co-op games, and emulators with up to **8 independent players** over Wi-Fi/LAN — powered by a **Hardware Industrial Táctil** interface, bilingual **ES / EN** localization, and **120 Hz** UDP input snapshots.

[![CI](https://github.com/Leandro96JG/PulgApp/actions/workflows/ci.yml/badge.svg)](https://github.com/Leandro96JG/PulgApp/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/Leandro96JG/PulgApp?include_prereleases&style=flat-square&logo=github&color=F47B20)](https://github.com/Leandro96JG/PulgApp/releases)
[![Platforms](https://img.shields.io/badge/Platforms-Windows%2010%2F11%20x64%20%7C%20Android%208%2B-181715?style=flat-square)](https://github.com/Leandro96JG/PulgApp/releases/latest)
[![.NET 10 LTS](https://img.shields.io/badge/.NET%2010%20LTS-WPF%20x64-181715?style=flat-square&logo=dotnet)](https://dotnet.microsoft.com/)
[![Flutter](https://img.shields.io/badge/Flutter-Android%20Client-181715?style=flat-square&logo=flutter)](https://flutter.dev/)
[![Automated Tests](https://img.shields.io/badge/Tests-194%2F194%20PASS-34C77B?style=flat-square)](https://github.com/Leandro96JG/PulgApp/actions/workflows/ci.yml)
[![License](https://img.shields.io/badge/License-MIT-A6A095?style=flat-square)](#license)

[Downloads](#downloads-v200) · [Quick Start](#quick-start) · [Highlights](#highlights) · [Architecture](#architecture-overview) · [Build & CI](#building--packaging-from-source) · [Docs](#documentation)

</div>

---

## Downloads (v2.0.0)

| Component | Platform | Artifact | Download | Notes |
| :--- | :--- | :--- | :--- | :--- |
| **Windows Installer** | Windows 10 / 11 (x64) | `PadLink-Setup-win-x64.msi` | [Releases](https://github.com/Leandro96JG/PulgApp/releases/latest) | Self-contained WiX v5 MSI, Start Menu shortcut, Private/`LocalSubnet` firewall rules for TCP `26760` and UDP `26761`. |
| **Windows Portable** | Windows 10 / 11 (x64) | `PadLink-Portable-win-x64.zip` | [Releases](https://github.com/Leandro96JG/PulgApp/releases/latest) | Extract and run `PadLink.exe` without installing. Configure Private/`LocalSubnet` firewall rules manually if prompted. |
| **Android Client** | Android 8.0+ (API 26+) | `PadLink-Android.apk` | [Releases](https://github.com/Leandro96JG/PulgApp/releases/latest) | Release-signed APK (`app.padlink.controller`), smart portrait/landscape pairing and immersive landscape gamepad. |
| **Required Driver** | Windows | `ViGEmBus_Setup_1.22.0.exe` | [ViGEmBus v1.22.0](https://github.com/nefarius/ViGEmBus/releases/tag/v1.22.0) | Explicit prerequisite required before Windows can expose virtual controllers. |

> [!IMPORTANT]
> **Windows Prerequisite — ViGEmBus v1.22.0:**
> Install [ViGEmBus v1.22.0](https://github.com/nefarius/ViGEmBus/releases/tag/v1.22.0) on your PC before creating virtual gamepads. PadLink checks driver health on startup and displays a localized remediation banner with a live re-check action if the driver is missing or incompatible.

> [!NOTE]
> **Firewall Scope & Public Networks:**
> The MSI installer restricts inbound rules strictly to **Private** network profiles and **LocalSubnet** (TCP `26760`, UDP `26761`). PadLink never opens Public firewall rules or UPnP. If Windows reports any active network as Public, the desktop host surfaces a warning banner linking to Windows Network settings with a live re-check action.

---

## Quick Start

1. **Install ViGEmBus v1.22.0** on your Windows PC.
2. **Install or launch PadLink on Windows:**
   - **Installer (recommended):** Run `PadLink-Setup-win-x64.msi` and launch **PadLink** from the Start Menu.
   - **Portable:** Extract `PadLink-Portable-win-x64.zip` and run `PadLink.exe`.
3. **Install `PadLink-Android.apk`** on each phone connected to the same Wi-Fi/LAN.
4. **Pair in seconds:**
   - Open **PadLink** on Android and tap **Scan QR** (supports `padlink://pair?...` and legacy `pulgapp://pair?...` payloads).
   - Point at the desktop QR code (click it on Windows for full-screen **Couch Mode**).
   - Alternatively, use **Find Server** (mDNS `_padlink._tcp` / `_padlink._tcp.local`), or enter the IPv4 address and 6-digit PIN manually.

---

## Highlights

### Hardware Industrial Táctil UI & Bilingual Localization
- **Machined dark graphite design system** ([`DESIGN.md`](DESIGN.md)): warm graphite surfaces (`#111110` / `#181715`), recessed instrument wells, hairline bezels, **Signal Amber** (`#F47B20`) accent, semantic micro-LEDs (`#34C77B` Xbox 360, `#3B82F6` DualShock 4, `#E5484D` alerts), and locally bundled **Space Grotesk** + **JetBrains Mono** (`tabular-nums`) fonts.
- **Automatic ES / EN localization** on both Windows and Android following OS locale (`auto`), with instant live `AUTO | ES | EN` switching without restarting.
- **Smart mobile orientation:** portrait and landscape support with `edgeToEdge` on pairing, profile manager, and QR scanner screens; automatic landscape lock with `immersiveSticky` mode during active gameplay and offline test pad sessions.
- **Touch-first customization:** floating-origin analog sticks with double-tap L3/R3, 8-way sliding D-pad, analog or digital triggers, per-profile button remapping, adjustable dead zone (0–30%) and sensitivity (0.5×–1.5×), layout editing, local haptics, and an offline **Test Pad**.

### 8-Player Virtual Gamepad Architecture
- **Bank A — Slots 1–4:** Virtual **Xbox 360 / XInput** controllers (compatible with virtually every PC game).
- **Bank B — Slots 5–8:** Virtual **DualShock 4** HID controllers (DirectInput / Raw Input / SDL) for games such as *Pummel Party* that support more than four local controllers.
- **120 Hz hybrid LAN transport:**
  - **TCP / WebSocket `26760`:** PIN pairing, session handshake, lobby state, 15-second resume leases, ping/RTT, and optional `rumble_v1` haptic feedback.
  - **UDP `26761`:** Idempotent 60-byte little-endian binary state snapshots (`PULG` v1 magic) with modular `uint32` sequence deduplication and wrap handling.
- **Fail-safe input neutralization:** automatic neutralization after **250 ms** without valid input and immediate neutralization on WebSocket drop, app suspend, leave, kick, pointer cancellation, or server shutdown.
- **Desktop console host:** 2×4 visual slot rack with live ~30 FPS stick/trigger telemetry, per-slot vibration ping, **Couch Mode** QR overlay, system tray status icons, single-instance activation, optional start-at-login, and automatic migration from legacy `%LOCALAPPDATA%\Pulgapp\settings.json` to `%LOCALAPPDATA%\PadLink\settings.json`.

---

## Architecture Overview

```mermaid
sequenceDiagram
    autonumber
    actor Player as Player (Android)
    participant Phone as PadLink Mobile (Flutter)
    participant Host as PadLink Host (.NET 10 WPF)
    participant ViGEm as ViGEmBus v1.22.0
    participant Game as PC Game

    Phone-->>Host: Optional mDNS discovery (_padlink._tcp.local)
    Player->>Phone: Scan QR (padlink://) or enter IPv4 + 6-digit PIN
    Phone->>Host: WebSocket handshake (TCP 26760)
    Host-->>Phone: Welcome (slot 1-8, session + UDP + resume tokens)
    Host->>ViGEm: Connect virtual X360 (1-4) or DS4 (5-8)

    loop 120 Hz full-state snapshots
        Player->>Phone: Touch input
        Phone->>Host: 60-byte UDP snapshot (UDP 26761)
        Host->>ViGEm: Atomic report submit (AutoSubmitReport = false)
        ViGEm->>Game: Native controller input
    end

    Host-->>Phone: Optional rumble_v1 feedback (WebSocket)
    Note over Phone,Host: Missing input >250 ms or disconnect neutralizes immediately.
```

### Repository Structure

```text
.
├── .config/dotnet-tools.json   # Pinned WiX v5 CLI (5.0.2)
├── .github/workflows/          # ci.yml (PR/push) and release.yml (tag packaging)
├── assets/brand/               # Brand icon SVG & PNG preview
├── docs/                       # Architecture, acceptance, compatibility & dev guides
├── mobile/                     # Flutter Android-first client (app.padlink.controller)
├── protocol/                   # Normative UDP v1 spec & golden 60-byte binary fixture
├── tools/package-release.ps1   # Local Windows ZIP + MSI + Android APK packager
└── windows/                    # .NET 10 solution (11 projects + WiX v5 installer)
```

> **Internal naming boundary:** To preserve build history and wire compatibility, `windows/Pulgapp.sln`, `.csproj` filenames, `Pulgapp.Server.*` C# namespaces, and the `PULG` UDP v1 magic bytes remain unchanged.

---

## Verification Status & Open Hardware Gates

| Gate | Scope | Status |
| :--- | :--- | :--- |
| **G0** | ViGEmBus + 4×X360 / 4×DS4 compatibility in *Pummel Party* & *It Takes Two* | **PASS** |
| **G1** | End-to-end 1 Android phone → 1 X360 with timeout neutralization | **PASS** |
| **G2** | 4 independent X360 clients + 15-second lease/reconnection | **PASS** |
| **G4** | mDNS automatic discovery + manual IPv4 fallback | **PASS** |
| **G5** | Safe areas, extreme cutouts, tablet layouts & multitouch safety | **PASS** |
| **G3** | 2-hour 8-client load run + full physical 4×X360 / 4×DS4 matrix | **Pending manual verification** (30-min 8-client run passes) |
| **G6** | Clean Windows 10/11 MSI install / upgrade / run / uninstall | **Pending manual verification** (MSI build & firewall table pass) |

All **194 automated tests** run driver-free across CI and local builds (88 Windows .NET tests + 106 Flutter tests).

---

## Building & Packaging from Source

### Prerequisites
- **Windows:** .NET 10 SDK (x64). ViGEmBus v1.22.0 is only needed for live virtual controllers, not for automated tests.
- **Mobile:** Flutter SDK (stable), Android SDK, and Java 17.
- **MSI Packaging:** WiX Toolset v5 CLI (`5.0.2`), pinned in `.config/dotnet-tools.json`.

### Automated Tests

```powershell
# Windows (from repository root)
dotnet restore windows/Pulgapp.sln --locked-mode
dotnet build windows/Pulgapp.sln --configuration Release --no-restore -p:Platform=x64
dotnet test windows/Pulgapp.sln --configuration Release --no-build -p:Platform=x64

# Mobile (from mobile/)
flutter pub get
dart test test/protocol_test.dart
flutter analyze --no-pub
flutter test --no-pub
```

### Local Release Packaging

Run from the repository root to produce `release/PadLink-Portable-win-x64.zip`, `release/PadLink-Setup-win-x64.msi`, and `release/PadLink-Android.apk`:

```powershell
powershell -ExecutionPolicy Bypass -File tools/package-release.ps1
```

Optional flags: `-Configuration Release`, `-SkipWindows`, `-SkipMsi`, `-SkipMobile`, `-DebugApk`.

### Android Release Signing (Local & GitHub Actions)

Release APK builds fail loudly if signing credentials are missing (zero debug-key fallback).

- **Local builds:** Place a gitignored keystore at `mobile/android/keystore/padlink-release.jks` and create `mobile/android/key.properties`:
  ```properties
  storeFile=keystore/padlink-release.jks
  storePassword=<your-store-password>
  keyAlias=<your-key-alias>
  keyPassword=<your-key-password>
  ```
- **GitHub Actions (`.github/workflows/release.yml`):** Add these repository secrets under **Settings → Secrets and variables → Actions**:
  - `ANDROID_KEYSTORE_BASE64` — Base64-encoded contents of your `.jks` keystore file
  - `ANDROID_KEYSTORE_PASSWORD` — Keystore password (exported as `PADLINK_KEYSTORE_PASSWORD`)
  - `ANDROID_KEY_ALIAS` — Signing key alias (exported as `PADLINK_KEY_ALIAS`)
  - `ANDROID_KEY_PASSWORD` — Signing key password (exported as `PADLINK_KEY_PASSWORD`)

  Generate the Base64 value on Windows PowerShell:
  ```powershell
  [Convert]::ToBase64String([IO.File]::ReadAllBytes("mobile/android/keystore/padlink-release.jks")) | Set-Clipboard
  ```

Never commit `key.properties`, `.jks`, or `.keystore` files to Git.

---

## GitHub Actions Workflows

| Workflow | File | Triggers | Output |
| :--- | :--- | :--- | :--- |
| **CI** | `.github/workflows/ci.yml` | `push` / `pull_request` on `main` | Windows locked restore, Release x64 build & tests; Flutter protocol fixture test, analyze & full test suite. |
| **Build & Release** | `.github/workflows/release.yml` | `push` tag `v*`, `workflow_dispatch` | Windows portable ZIP + WiX v5 MSI, release-signed Android APK (requires the 4 signing secrets above), and GitHub Release publication. |

---

## Documentation

- [DESIGN.md](DESIGN.md) — PadLink *Hardware Industrial Táctil* design tokens and typography spec.
- [protocol/protocol-v1.md](protocol/protocol-v1.md) — Normative UDP v1 binary and WebSocket control protocol.
- [docs/architecture.md](docs/architecture.md) — Module boundaries and runtime architecture.
- [docs/development.md](docs/development.md) — Local environment setup and observed toolchain versions.
- [docs/compatibility-test.md](docs/compatibility-test.md) — *Pummel Party* and multi-controller compatibility procedure.
- [docs/acceptance.md](docs/acceptance.md) — Release acceptance checklist.
- [plan.md](plan.md) — Phased implementation plan, gates, and verification evidence.
- [MEMORY.md](MEMORY.md) — Architecture decision records (ADRs) and project milestones.

## License

MIT License. See [LICENSE](LICENSE) for details.
