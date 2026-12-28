<div align="center">

<img src="assets/brand/padlink-icon-preview.png" alt="PadLink" width="88" height="88" />

# PadLink

**Convierte tus teléfonos en mandos virtuales de baja latencia para multijugador local en Windows.**

[![English](https://img.shields.io/badge/Language-English-181715?style=flat-square)](README.md)
[![Español](https://img.shields.io/badge/Idioma-Espa%C3%B1ol-F47B20?style=flat-square)](README.es.md)

[![CI](https://github.com/Leandro96JG/PulgApp/actions/workflows/ci.yml/badge.svg)](https://github.com/Leandro96JG/PulgApp/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/Leandro96JG/PulgApp?include_prereleases&style=flat-square&logo=github&color=F47B20)](https://github.com/Leandro96JG/PulgApp/releases)
[![Plataformas](https://img.shields.io/badge/Plataformas-Windows%2010%2F11%20x64%20%7C%20Android%208%2B-181715?style=flat-square)](https://github.com/Leandro96JG/PulgApp/releases/latest)
[![Licencia](https://img.shields.io/badge/Licencia-MIT-A6A095?style=flat-square)](LICENSE)
[![Ko-fi](https://img.shields.io/badge/Apoyar-Ko--fi-F47B20?style=flat-square&logo=ko-fi&logoColor=white)](https://ko-fi.com/lgprint)

</div>

---

## Descargas

| Componente | Plataforma | Archivo | Enlace |
| :--- | :--- | :--- | :--- |
| **Instalador Windows** | Windows 10 / 11 (x64) | `PadLink-Setup-win-x64.msi` | [Última Release](https://github.com/Leandro96JG/PulgApp/releases/latest) |
| **Windows Portable** | Windows 10 / 11 (x64) | `PadLink-Portable-win-x64.zip` | [Última Release](https://github.com/Leandro96JG/PulgApp/releases/latest) |
| **App Android** | Android 8.0+ (API 26+) | `PadLink-Android.apk` | [Última Release](https://github.com/Leandro96JG/PulgApp/releases/latest) |
| **Driver Requerido** | Windows | `ViGEmBus_Setup_1.22.0.exe` | [ViGEmBus v1.22.0](https://github.com/nefarius/ViGEmBus/releases/tag/v1.22.0) |

> [!IMPORTANT]
> Instala **[ViGEmBus v1.22.0](https://github.com/nefarius/ViGEmBus/releases/tag/v1.22.0)** en Windows antes de iniciar PadLink. Es obligatorio para crear mandos virtuales Xbox 360 y DualShock 4.

> [!NOTE]
> **Windows SmartScreen:** Al ser software libre sin certificado pago de firma de código, Windows puede mostrar *"Windows protegió su PC"*. Haz clic en **Más información → Ejecutar de todas formas**. Todos los binarios se compilan públicamente en [GitHub Actions](https://github.com/Leandro96JG/PulgApp/actions/workflows/release.yml).

---

## Inicio Rápido

1. Instala **ViGEmBus v1.22.0** en tu PC con Windows.
2. Ejecuta **`PadLink-Setup-win-x64.msi`** (recomendado) o descomprime **`PadLink-Portable-win-x64.zip`** y abre `PadLink.exe`.
3. Instala **`PadLink-Android.apk`** en cada teléfono conectado al mismo Wi-Fi/LAN.
4. Abre PadLink en Android y pulsa **Escanear QR** (haz clic en el QR del PC para el **Modo Sillón**), usa **Buscar servidor** (mDNS) o ingresa la IPv4 y el PIN de 6 dígitos.

---

## Características Principales

- **Hasta 8 jugadores independientes:** Slots **1–4** emulan Xbox 360 (XInput); slots **5–8** emulan DualShock 4 (DirectInput / Raw Input / SDL) para juegos como *Pummel Party*.
- **120 Hz de baja latencia y seguro:** Snapshots UDP binarios (puerto `26761`) + control WebSocket (puerto `26760`). Se neutraliza automáticamente tras **250 ms** sin señal o al desconectar/suspender la app.
- **Mando táctil personalizable:** Joysticks flotantes (doble toque para L3/R3), cruceta deslizable de 8 direcciones, gatillos analógicos/digitales, remapeo de botones, zonas muertas, háptica local, rumble opcional (`rumble_v1`) y **Test Pad** sin conexión.
- **Interfaz bilingüe y orientación inteligente:** Cambio automático **ES / EN** (`AUTO | ES | EN`), emparejamiento en vertical/horizontal y juego a pantalla completa en horizontal.
- **Seguridad solo LAN:** Las reglas de firewall del MSI se limitan a redes **Privadas** / `LocalSubnet`. Nunca abre acceso público ni UPnP y avisa si Windows detecta una red Pública.

---

## Compilar desde Código Fuente

Requiere **.NET 10 SDK** (x64), **Flutter 3.44.8**, **Android SDK + Java 17** y **WiX v5** (`5.0.2`, restaurado vía `.config/dotnet-tools.json`).

```powershell
# Tests Windows (desde la raíz del repo)
dotnet restore windows/Pulgapp.sln --locked-mode
dotnet build windows/Pulgapp.sln --configuration Release --no-restore -p:Platform=x64
dotnet test windows/Pulgapp.sln --configuration Release --no-build -p:Platform=x64

# Tests Mobile (desde mobile/)
flutter pub get
flutter analyze --no-pub
flutter test --no-pub

# Empaquetado local (ZIP + MSI + APK firmado en release/)
powershell -ExecutionPolicy Bypass -File tools/package-release.ps1
```

> Las builds release de Android requieren `mobile/android/key.properties` en local o los 4 secretos `ANDROID_*` en GitHub Actions (`.github/workflows/release.yml`). Usa `-DebugApk` para compilar un APK debug sin firma de producción.

---

## Documentación y Licencia

[DESIGN.md](DESIGN.md) · [Protocolo v1](protocol/protocol-v1.md) · [Arquitectura](docs/architecture.md) · [Desarrollo](docs/development.md) · [Pruebas de compatibilidad](docs/compatibility-test.md) · [Plan](plan.md) · [MEMORY.md](MEMORY.md)

Licencia MIT — consulta [LICENSE](LICENSE).
