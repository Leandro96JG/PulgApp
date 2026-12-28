<div align="center">

<img src="assets/brand/padlink-icon-preview.png" alt="PadLink" width="88" height="88" />

# PadLink

**Turn smartphones into low-latency virtual gamepads for local multiplayer on Windows.**

[![English](https://img.shields.io/badge/Language-English-F47B20?style=flat-square)](README.md)
[![Español](https://img.shields.io/badge/Idioma-Espa%C3%B1ol-181715?style=flat-square)](README.es.md)

[![CI](https://github.com/Leandro96JG/PulgApp/actions/workflows/ci.yml/badge.svg)](https://github.com/Leandro96JG/PulgApp/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/Leandro96JG/PulgApp?include_prereleases&style=flat-square&logo=github&color=F47B20)](https://github.com/Leandro96JG/PulgApp/releases)
[![Platforms](https://img.shields.io/badge/Platforms-Windows%2010%2F11%20x64%20%7C%20Android%208%2B-181715?style=flat-square)](https://github.com/Leandro96JG/PulgApp/releases/latest)
[![License](https://img.shields.io/badge/License-MIT-A6A095?style=flat-square)](LICENSE)
[![Ko-fi](https://img.shields.io/badge/Support-Ko--fi-F47B20?style=flat-square&logo=ko-fi&logoColor=white)](https://ko-fi.com/lgprint)

</div>

---

## Downloads

| Component | Platform | File | Link |
| :--- | :--- | :--- | :--- |
| **Windows Installer** | Windows 10 / 11 (x64) | `PadLink-Setup-win-x64.msi` | [Latest Release](https://github.com/Leandro96JG/PulgApp/releases/latest) |
| **Windows Portable** | Windows 10 / 11 (x64) | `PadLink-Portable-win-x64.zip` | [Latest Release](https://github.com/Leandro96JG/PulgApp/releases/latest) |
| **Android App** | Android 8.0+ (API 26+) | `PadLink-Android.apk` | [Latest Release](https://github.com/Leandro96JG/PulgApp/releases/latest) |
| **Required Driver** | Windows | `ViGEmBus_Setup_1.22.0.exe` | [ViGEmBus v1.22.0](https://github.com/nefarius/ViGEmBus/releases/tag/v1.22.0) |

> [!IMPORTANT]
> Install **[ViGEmBus v1.22.0](https://github.com/nefarius/ViGEmBus/releases/tag/v1.22.0)** on Windows before starting PadLink. It is required to expose virtual Xbox 360 and DualShock 4 controllers.

> [!NOTE]
> **Windows SmartScreen:** Because PadLink is free open-source software without a paid code-signing certificate, Windows may show *"Windows protected your PC"*. Click **More info → Run anyway**. All release binaries are built publicly via [GitHub Actions](https://github.com/Leandro96JG/PulgApp/actions/workflows/release.yml).

---

## Quick Start

1. Install **ViGEmBus v1.22.0** on Windows.
2. Run **`PadLink-Setup-win-x64.msi`** (recommended) or extract **`PadLink-Portable-win-x64.zip`** and launch `PadLink.exe`.
3. Install **`PadLink-Android.apk`** on each phone on the same Wi-Fi/LAN.
4. Open PadLink on Android and **Scan QR** (click the QR on PC for full-screen **Couch Mode**), use **Find Server** (mDNS), or type the IPv4 and 6-digit PIN.

---

## Key Features

- **Up to 8 independent players:** Slots **1–4** emulate Xbox 360 (XInput); slots **5–8** emulate DualShock 4 (DirectInput / Raw Input / SDL) for games like *Pummel Party*.
- **120 Hz low-latency & fail-safe:** Binary UDP snapshots (port `26761`) + WebSocket control (port `26760`). Auto-neutralizes after **250 ms** without input or immediately on disconnect/suspend.
- **Customizable touch gamepad:** Floating sticks (double-tap L3/R3), 8-way D-pad, analog/digital triggers, button remapping, dead zones, local haptics, optional rumble (`rumble_v1`), and offline **Test Pad**.
- **Bilingual UI & smart orientation:** Automatic **ES / EN** switching (`AUTO | ES | EN`), portrait/landscape pairing, and full-screen landscape gameplay.
- **LAN-only security:** MSI firewall rules are restricted to **Private** / `LocalSubnet`. Never opens Public access or UPnP, and warns if your PC is on a Public network.

---

## Build from Source

Requires **.NET 10 SDK** (x64), **Flutter 3.44.8**, **Android SDK + Java 17**, and **WiX v5** (`5.0.2`, restored via `.config/dotnet-tools.json`).

```powershell
# Windows tests (from repo root)
dotnet restore windows/Pulgapp.sln --locked-mode
dotnet build windows/Pulgapp.sln --configuration Release --no-restore -p:Platform=x64
dotnet test windows/Pulgapp.sln --configuration Release --no-build -p:Platform=x64

# Mobile tests (from mobile/)
flutter pub get
flutter analyze --no-pub
flutter test --no-pub

# Local release packaging (ZIP + MSI + signed APK in release/)
powershell -ExecutionPolicy Bypass -File tools/package-release.ps1
```

> Release APK builds require `mobile/android/key.properties` locally or the 4 `ANDROID_*` repository secrets in GitHub Actions (`.github/workflows/release.yml`). Use `-DebugApk` for unsigned local debug packaging.

---

## Documentation & License

[DESIGN.md](DESIGN.md) · [Protocol v1](protocol/protocol-v1.md) · [Architecture](docs/architecture.md) · [Development](docs/development.md) · [Compatibility Test](docs/compatibility-test.md) · [Plan](plan.md) · [MEMORY.md](MEMORY.md)

MIT License — see [LICENSE](LICENSE).
