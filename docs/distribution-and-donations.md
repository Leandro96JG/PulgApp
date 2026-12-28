# Guía de Donaciones y Distribución — PadLink v2.0.0

Guía práctica lista para copiar y pegar en cada canal. Todos los hashes y URLs corresponden a la release real `v2.0.0`:

| Artefacto | URL | SHA-256 |
| :--- | :--- | :--- |
| `PadLink-Setup-win-x64.msi` | `https://github.com/Leandro96JG/PulgApp/releases/download/v2.0.0/PadLink-Setup-win-x64.msi` | `26e29b0c1611c9b1f54477e9e386262e4c5a74ce3dd6edca3aba75609da316c8` |
| `PadLink-Portable-win-x64.zip` | `https://github.com/Leandro96JG/PulgApp/releases/download/v2.0.0/PadLink-Portable-win-x64.zip` | `dc9a3e113a337b5838eee8ad373c6a74c7a366672784c840c8fa9e9c2e81cbca` |
| `PadLink-Android.apk` | `https://github.com/Leandro96JG/PulgApp/releases/download/v2.0.0/PadLink-Android.apk` | `de31a31dcf4c617725d74da7c75ed70176e89cdc6e925c2a65c8698cf3cf80fa` |

---

## 1. Donaciones con Ko-fi (GitHub)

Ya configurado con [`https://ko-fi.com/lgprint`](https://ko-fi.com/lgprint):
- **`.github/FUNDING.yml`** (`ko_fi: lgprint`) activa el botón **Sponsor** en la cabecera del repo de GitHub.
- **`README.md` y `README.es.md`** incluyen el botón directo de **Ko-fi**.
*(También puedes usar el mismo enlace en Itch.io y en las notas de cada release de GitHub.)*

---

## 2. Itch.io (Ideal para público gamer / *Pummel Party*)

Itch.io es gratis, permite descargas con opción **"Pay what you want"** ($0 o donación sugerida) y posiciona muy bien herramientas de multijugador local.

- **Clasificación:** `Tool`
- **Precio:** `$0 or donate` (sugerido `$2–$5`)
- **Archivos a subir:**
  - `PadLink-Setup-win-x64.msi` (marcar como *Windows*)
  - `PadLink-Portable-win-x64.zip` (marcar como *Windows*)
  - `PadLink-Android.apk` (marcar como *Android*)
- **Tags:** `gamepad`, `controller`, `local-multiplayer`, `party-game`, `android`, `windows`, `lan`, `open-source`, `pummel-party`, `couch-coop`
- **Icono / Cover:** usa `assets/brand/padlink-icon-preview.png` y añade capturas de la UI de Windows (rack 2×4 + Couch Mode) y del mando móvil.
- **Descripción sugerida (EN):**
  > Turn smartphones into low-latency virtual gamepads for local multiplayer on Windows — up to **8 independent players** over Wi-Fi/LAN.
  >
  > - Slots 1–4: Virtual **Xbox 360 (XInput)**
  > - Slots 5–8: Virtual **DualShock 4** (DirectInput / Raw Input / SDL) for games like *Pummel Party*
  > - 120 Hz binary UDP snapshots + 250 ms fail-safe neutralization
  > - QR pairing (with full-screen Couch Mode), mDNS discovery, customizable touch controls, button remapping, rumble (`rumble_v1`), and offline Test Pad
  > - Bilingual **ES / EN** UI, LAN-only firewall rules (**Private / LocalSubnet**)
  >
  > **Required on Windows:** [ViGEmBus v1.22.0](https://github.com/nefarius/ViGEmBus/releases/tag/v1.22.0)  
  > **Source code (MIT):** https://github.com/Leandro96JG/PulgApp
- **Nota de donación:** activa *"Accept donations"* en la configuración del proyecto y enlaza tu Ko-fi en la descripción.

---

## 3. Tiendas Android Gratis (IzzyOnDroid / Obtainium / F-Droid)

### A. Obtainium (cero aprobación, funciona hoy mismo)
Los usuarios de Obtainium pueden instalar y auto-actualizar `PadLink-Android.apk` directamente desde GitHub Releases agregando:
```text
https://github.com/Leandro96JG/PulgApp
```

### B. IzzyOnDroid (recomendado antes que F-Droid)
IzzyOnDroid distribuye tu **APK firmado desde GitHub Releases** y se actualiza solo en cada release `v*`.

- **Antes de enviar el issue a `IzzyOnDroid/repo`:**
  1. Revisa el aviso de dependencia propietaria: `mobile_scanner` (`7.4.2`) usa **Google ML Kit** en Android para escanear QR.
     - En **IzzyOnDroid**, verifica con su escáner si lo aceptan con la etiqueta `NonFreeDep` (al ser una librería embebida/Play Services).
     - En **F-Droid oficial**, suelen **rechazar** apps con Google ML Kit / Play Services; si algún día quieres entrar a F-Droid oficial, habría que reemplazar `mobile_scanner` por un lector 100% FOSS (ej. basado en ZXing).
  2. (Opcional pero muy recomendable) Crea metadata Fastlane en el repo:
     - `fastlane/metadata/android/en-US/title.txt` (`PadLink`)
     - `fastlane/metadata/android/en-US/short_description.txt`
     - `fastlane/metadata/android/en-US/full_description.txt`
     - `fastlane/metadata/android/es-ES/...`
     - `fastlane/metadata/android/en-US/images/icon.png` y `phoneScreenshots/`
  3. Abre una solicitud en [gitlab.com/IzzyOnDroid/repo/-/issues](https://gitlab.com/IzzyOnDroid/repo/-/issues) usando su plantilla de *"App Submission"*.

---

## 4. Windows: Winget y Scoop (instalación en un comando)

### A. Winget (`winget install Leandro96JG.PadLink`)
Nota clave: el instalador MSI **ya incluye** `UpgradeCode`, reglas de firewall `Private`/`LocalSubnet` y además podemos declarar `ViGEm.ViGEmBus` como dependencia para que **Winget instale ViGEmBus automáticamente**.

Usa [`wingetcreate`](https://github.com/microsoft/winget-create) para generar y validar los 3 manifiestos en `microsoft/winget-pkgs`:

```powershell
winget install Microsoft.WingetCreate
wingetcreate new https://github.com/Leandro96JG/PulgApp/releases/download/v2.0.0/PadLink-Setup-win-x64.msi
```

Datos recomendados:
- **PackageIdentifier:** `Leandro96JG.PadLink`
- **PackageName:** `PadLink`
- **Publisher:** `PadLink`
- **License:** `MIT`
- **LicenseUrl:** `https://github.com/Leandro96JG/PulgApp/blob/main/LICENSE`
- **PackageUrl:** `https://github.com/Leandro96JG/PulgApp`
- **InstallerType:** `wix`
- **InstallerSha256:** `26E29B0C1611C9B1F54477E9E386262E4C5A74CE3DD6EDCA3ABA75609DA316C8`
- **Dependencies → PackageDependencies:** `PackageIdentifier: ViGEm.ViGEmBus`
- **ProductCode / UpgradeCode:** `{7B6C82B3-5A91-4E42-9C71-4A1E6A58F200}` (de `windows/installer/PadLink.wxs`)

### B. Scoop (`scoop bucket add padlink ...` o envío a `Extras`)
Manifiesto listo para `padlink.json` (versión portable ZIP):

```json
{
  "version": "2.0.0",
  "description": "Turn smartphones into low-latency virtual gamepads (up to 8 players: 4x Xbox 360 + 4x DualShock 4) over Wi-Fi/LAN.",
  "homepage": "https://github.com/Leandro96JG/PulgApp",
  "license": "MIT",
  "architecture": {
    "64bit": {
      "url": "https://github.com/Leandro96JG/PulgApp/releases/download/v2.0.0/PadLink-Portable-win-x64.zip",
      "hash": "dc9a3e113a337b5838eee8ad373c6a74c7a366672784c840c8fa9e9c2e81cbca"
    }
  },
  "bin": "PadLink.exe",
  "shortcuts": [
    [
      "PadLink.exe",
      "PadLink"
    ]
  ],
  "notes": "Requires ViGEmBus v1.22.0: https://github.com/nefarius/ViGEmBus/releases/tag/v1.22.0",
  "checkver": "github",
  "autoupdate": {
    "architecture": {
      "64bit": {
        "url": "https://github.com/Leandro96JG/PulgApp/releases/download/v$version/PadLink-Portable-win-x64.zip"
      }
    }
  }
}
```

---

## 5. AlternativeTo

Envía PadLink en [alternativeto.net](https://alternativeto.net/software/add/) como alternativa gratis y open-source a:
- **Monect PC Remote**
- **BetterJoy** / **DS4Windows** (solo como herramienta relacionada)
- **Steam Remote Play** / **AirConsole** / **Touch Portal** (categoría *Virtual Gamepad*)

Campos clave:
- **Nombre:** `PadLink`
- **Licencia:** `Open Source (MIT)`
- **Plataformas:** `Windows`, `Android`
- **Etiquetas:** `gamepad`, `virtual-controller`, `local-multiplayer`, `lan`, `xinput`, `dualshock-4`, `open-source`
- **Web oficial:** `https://github.com/Leandro96JG/PulgApp`

---

## 6. Posts listos para Reddit (sin tono spam)

> **Consejo:** sube siempre un **GIF o video corto (15–30 s)** mostrando el QR en PC + 2 teléfonos jugando a la vez. Los posts con video rinden 5–10× más que solo texto. Lee las reglas de autopromoción de cada subreddit antes de publicar y espacia los posts (no todos el mismo día).

### `r/localmultiplayergames`
**Título:**
`I built an open-source tool to turn up to 8 phones into low-latency virtual gamepads on Windows (4x X360 + 4x DS4 over LAN)`

**Texto:**
> Hey everyone! I got tired of not having enough physical controllers for party nights (*Pummel Party*, *Overcooked! 2*, etc.), so I built **PadLink** — an open-source (MIT) Windows + Android app that turns phones into virtual controllers over your local Wi-Fi.
>
> **How it works:**
> - **Slots 1–4:** Virtual Xbox 360 (XInput)
> - **Slots 5–8:** Virtual DualShock 4 (DirectInput / Raw Input / SDL) — tested with 8 independent players in *Pummel Party*
> - **Low latency & fail-safe:** 120 Hz idempotent UDP binary snapshots + automatic neutralization after 250 ms if a phone disconnects or sleeps (no stuck buttons)
> - **Fast pairing:** QR scan (with full-screen Couch Mode on PC), mDNS discovery, or manual IP + 6-digit PIN
> - **Customizable touch controls:** floating sticks, double-tap L3/R3, sliding 8-way D-pad, analog/digital triggers, button remapping, optional rumble, and offline Test Pad
> - **LAN-only security:** MSI installer limits firewall rules strictly to Private / `LocalSubnet` (no cloud, no accounts, no UPnP)
>
> It uses ViGEmBus v1.22.0 on Windows. Bilingual UI (EN / ES).
>
> GitHub / Downloads (v2.0.0): https://github.com/Leandro96JG/PulgApp
>
> Happy to hear feedback or bug reports!

### `r/emulation` / `r/software`
Enfoca el título en la arquitectura técnica y privacidad:
- `r/software`: `PadLink v2.0.0 — Open-source (MIT) LAN-only tool that turns Android phones into up to 8 virtual Xbox 360 / DS4 controllers for Windows (no cloud, no ads, 120 Hz UDP)`
- Destaca en el primer párrafo: **MIT open-source, cero cuentas/nube/anuncios, solo LAN (`Private`/`LocalSubnet`), 194 tests automatizados, neutralización anti-botones-atascados en 250 ms.**
- Para `r/emulation`, pregunta también qué emuladores (RetroArch, Dolphin, PCSX2, etc.) les interesaría probar con la mezcla X360 + DS4.

---

## 7. Checklist rápido antes de difundir
- [x] Configurar cuenta Ko-fi (`https://ko-fi.com/lgprint`) en `.github/FUNDING.yml` y botones en los READMEs.
- [ ] Grabar un clip corto (15–30 s) y 3–4 capturas limpias (PC rack + Couch Mode + Android pairing + Android mando).
- [ ] Completar prueba manual limpia de MSI en Windows 10/11 (**Gate G6** en `plan.md`).
- [ ] Publicar en Itch.io y AlternativeTo.
- [ ] Enviar PR a `microsoft/winget-pkgs` (con `wingetcreate`).
- [ ] Abrir submission en IzzyOnDroid (y añadir `fastlane/metadata/` si hace falta).
- [ ] Compartir en Reddit (1 subreddit cada par de días).
