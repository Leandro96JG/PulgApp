# MEMORY - Pulgapp

Living memory, architectural decisions, and current state of the Pulgapp project.

---

## 1. Architectural Decisions (ADR)

- **Transport Architecture**:
  - **TCP / WebSocket (Puerto 26760)**: Handshake, PIN auth, lobby state, heartbeat de control, renegociación de sesión, reconexión y eventos de rumble (`rumble_v1`).
  - **UDP (Puerto 26761)**: Snapshots binarios de entrada idempotentes de 60 bytes a 120 Hz (`input-state-v1.bin`). Los deltas están prohibidos por diseño. Descarte de paquetes duplicados o desordenados mediante números de secuencia Little-Endian de 64 bits.
- **Topología de Mandos Virtuales (8 jugadores locales)**:
  - **Slots 1 a 4**: Mandos virtuales Xbox 360 / XInput (limitación externa de XInput en Windows).
  - **Slots 5 a 8**: Mandos virtuales DualShock 4 HID (vía DirectInput / Raw Input / SDL).
  - Emulación gestionada con `Nefarius.ViGEm.Client` (1.21.256) sobre ViGEmBus (1.22.0).
- **Seguridad y Neutralización de Entrada**:
  - Neutralización automática tras 250 ms sin recibir paquetes UDP válidos.
  - Neutralización inmediata ante pérdida de WebSocket, suspensión de la app, salida explícita o cierre del servidor.
  - Los reportes a ViGEm se envían completos con `AutoSubmitReport = false` para evitar reportes inconsistentes o botones atascados.
- **Cliente Mobile (Android-First con Flutter)**:
  - Layout táctil touch-first con joysticks flotantes dinámicos, D-Pad deslizable de 8 direcciones, gatillos analógicos/digitales y zonas de botones con gutters seguros.
  - Soporte de estilos de control intercambiables: Xbox (A/B/X/Y) y PlayStation 4 (Cross/Circle/Square/Triangle/L1/R1/L2/R2).
  - Emparejamiento rápido mediante escaneo QR (`pulgapp://pair?ip={ip}&port={port}&pin={pin}`) vía `mobile_scanner`.
- **Servidor Windows (.NET 10 WPF)**:
  - Interfaz moderna oscura tipo consola con panel de 8 slots en tiempo real, generador de QR, bandeja del sistema (`SystemTrayManager`), soporte de instancia única con named pipes (`SingleInstanceManager`) e inicio con Windows (`WindowsStartupManager`).
  - Badges temáticos para controladores: `XboxBadge` (#107C41 con borde #22C55E) para slots 1-4 y `Ds4Badge` (#0070D1 con borde #38BDF8) para slots 5-8.
  - Indicadores visuales de estado por slot: `Free` (gris), `Active` (verde), `InputTimedOut` (ámbar), `Reserved/Leased` (púrpura).
  - Monitor de entrada en vivo a ~30 FPS: radares 2D para sticks LS/RS (desplazamiento normalizado de punto), barras analógicas de gatillos LT/RT y píldora de actividad de botones BTN con brillo neon, renderizados mediante pinceles congelados (`Freeze()`) e `INotifyPropertyChanged` para 0 asignaciones de memoria en el Dispatcher.
  - Botón de identificación "Vibrar / Ping" por slot conectado que envía un pulso de vibración háptica de 150ms (`RumbleMessage`) sobre WebSocket para que los jugadores identifiquen físicamente su mando.
  - Modal "Modo Sillón / Couch Mode" a pantalla completa (overlay con backdrop oscurecido) activable con un clic sobre el código QR, mostrando el código QR a 310x310 px, el PIN en tamaño 36pt y la IP/puerto para facilitar el escaneo desde el sillón a distancia, con cierre por botón, clic exterior o tecla Escape.
- **Optimización de Worker a 120 Hz**:
  - En `Ds4VirtualController`, las 9 instancias de `DualShock4DPadDirection` están cacheadas en campos estáticos de solo lectura, eliminando completamente la reflexión en caliente (`GetNestedType`/`Activator.CreateInstance`) y garantizando 0 asignaciones por reporte en el hilo del worker.
- **Haptics y Modo Inmersivo en Mobile**:
  - Rumble bidireccional sobre WebSocket conectado al canal nativo `pulgapp/vibrate`, con cálculo de amplitud `max(low, high).coerceIn(1, 255)` y pulsos continuos cortos de 60ms vía `VibrationEffect.createOneShot`.
  - Blindaje en `MainActivity.kt` con liberación de `multicastLock` y cancelación de vibrador en `onDestroy`, más prevención de `ClassCastException` en `pulgapp/preferences` con `it.value?.toString()`.
  - Modo inmersivo `SystemUiMode.immersiveSticky` activo durante gameplay en `ControllerPage` para prevenir interrupción de gestos de borde del SO, restaurando `SystemUiMode.edgeToEdge` al salir.

- **Rediseño UI/UX Gaming Táctil en Mobile**:
  - Joysticks analógicos (`LS` / `RS`) con telemetría visual concéntrica (`_StickTelemetryPainter`), vector lumínico dinámico al pulgar y capuchón con gradiente radial y glow de activación.
  - Gatillos analógicos con barra de progreso vertical interna (fill gradiente) reflejando el porcentaje analógico 0%..100% en tiempo real.
  - Botones de acción y bumpers con gradiente lineal oscuro 3D, bisel semitransparente, micro-escala animada (0.95) y `BoxShadow` de brillo con el color de acento.
  - D-Pad deslizable con `_DpadCrossPainter` que ilumina individualmente cada brazo activo (cardinales y diagonales).
  - Status HUD tipo cápsula flotante con indicador led multicolor (verde/ámbar) y tipografía monoespaciada tabular.
  - `ConnectPage` moderna con tarjetas `#181D26`, badges distintivos para perfiles Xbox/PS4 y botón QR destacado.

---

## 2. Estado Actual & Roadmap

### Fase Actual: P6 (Packaging And Release Hardening)
- [x] **P0**: Validación de toolchains, spike de compatibilidad ViGEm/Pummel Party (Gate G0: PASS).
- [x] **P1**: Conexión end-to-end 1 cliente -> 1 X360 con neutralización por timeout (Gate G1: PASS).
- [x] **P2**: Soporte de 4 mandos X360 independientes y gestión de leases/reconexión (Gate G2: PASS).
- [x] **P3**: Soporte de mandos DS4 en slots 5-8 (Gate G3: simulador 8 clientes superado; prueba física de 2 horas aplazada por excepción autorizada).
- [x] **P4**: Descubrimiento mDNS y reconexión resiliente (Gate G4: PASS).
- [x] **P5-01 a P5-05**: Rediseño táctil ergonómico, perfiles locales, remapeo de botones, dead zones, vibración táctil nativa, rumble sobre WebSocket, emparejamiento QR, bandeja del sistema, single-instance y rediseño visual moderno.
- [x] **Mejoras Técnicas y Hardening**: Caching sin reflexión de DPad DS4 a 120 Hz, rumble bidireccional completo, blindaje de `MainActivity` y modo inmersivo sticky en gameplay.
- [x] **Rediseño Visual Gaming UI/UX (Mobile)**: Sticks con telemetría/glow, gatillos analógicos con fill bar reactiva, botones táctiles 3D, D-Pad iluminado y HUD tipo cápsula.
- [x] **Servidor Console Dashboard & Couch Mode (WPF)**: Badges temáticos Xbox/DS4, monitor de entrada en vivo a 30 FPS sin saturación del Dispatcher, botón de vibración/ping por slot y modal Couch Mode para escaneo a distancia.
- [x] **Release v1.0.0**: Tag y rama empujados a GitHub (`v1.0.0`), README moderno publicado y pipeline de CI/CD para compilación de ejecutables activo.
- [x] **P5-06**: Verificación de áreas seguras, cutouts extremos y multitouch en teléfonos pequeños y tablets (Gate G5: PASS).
- [x] **PadLink v2.0.0 Rebrand, Anti-Slop UI & P6 Software Hardening**: Rebrand a **PadLink v2.0.0** (`PadLink.exe`, `app.padlink.controller`, `padlink://` con compatibilidad legacy `pulgapp://`, mDNS `_padlink._tcp`), diseño **Hardware Industrial Táctil** (`DESIGN.md`, tipografía SIL OFL `Space Grotesk` + `JetBrains Mono`), iconos adaptativos Android + ICO multi-resolución Windows, localización bilingüe automática ES/EN (`AUTO | ES | EN`), orientación inteligente móvil, migración silenciosa de `%LOCALAPPDATA%\Pulgapp\settings.json` a `%LOCALAPPDATA%\PadLink\settings.json`, detector de red Pública con banner de remediación, instalador WiX v5 (`5.0.2`, `PadLink-Setup-win-x64.msi`) con firewall `Private`/`LocalSubnet` (TCP `26760` / UDP `26761`), firma release obligatoria Android (fail-fast sin fallback debug), registro de `Pulgapp.Server.App.Tests` en `windows/Pulgapp.sln` (88 tests .NET + 106 tests Flutter = 194 total) y workflows de CI (`.github/workflows/ci.yml`) y Release (`.github/workflows/release.yml`).
- [ ] **Gates Físicos Pendientes**: Gate **G3** (prueba física de 8 dispositivos 4×X360 + 4×DS4 en Pummel Party y carga de 2 horas) y Gate **G6** (instalación, upgrade, ejecución y desinstalación de `PadLink-Setup-win-x64.msi` en máquinas limpias Windows 10 y Windows 11).

### ADR: Frontera de Rebrand PadLink v2.0.0
- Se renombraron artefactos, UI, executable (`PadLink.exe`), `applicationId` (`app.padlink.controller`), esquema QR primario (`padlink://`), servicio mDNS (`_padlink._tcp`), Mutex/Pipe y ruta de settings (`%LOCALAPPDATA%\PadLink\settings.json`).
- Se mantuvieron intactos `windows/Pulgapp.sln`, nombres `.csproj`, namespaces `Pulgapp.Server.*` y magic bytes UDP v1 `PULG` para preservar historial y compatibilidad de protocolo.
- WiX se fijó en `5.0.2` (`.config/dotnet-tools.json`) porque `7.0.1` introduce el gate `WIX7015` de EULA OSMF en entornos automatizados.

---

## 3. Lecciones Aprendidas (Learnings)

- **ViGEm Threading**: Todas las actualizaciones a un target de ViGEm deben serializarse; llamar a `SubmitReport()` concurrentemente corrompe el estado interno del controlador.
- **Ejes Y del Stick**: La especificación canónica de Pulgapp define Y positivo hacia arriba. El mapeador DS4 debe invertir Y en su capa de adaptación, mientras que X360 no lo hace.
- **Cross-drive en Flutter/Gradle**: En Windows, compilar con Gradle a través de rutas relativas entre unidades distintas puede fallar si la compilación incremental de Kotlin está activa; `kotlin.incremental=false` en `android/gradle.properties` garantiza compilaciones deterministas.
- **Aislamiento de Tests sin Driver**: Toda la lógica de protocolo, orquestación y mapeo se valida con fakes (`FakeVirtualController`), lo que permite que el 100% de los tests unitarios y de integración se ejecuten sin requerir el driver físico ViGEmBus en CI.
- **Android SharedPreferences en Flutter**: `preferences.all` puede contener valores de tipos primitivos mixtos si se reutiliza storage; invocar `?.toString() ?: ""` previene `ClassCastException` frente a suposiciones de `as String`.
- **Flutter FakeAsync y Timers en Tests**: Al probar componentes que llaman a métodos de desconexión o desecho (`leave()`) con secuencias de neutralización retardadas (`sendNeutralRedundantly`), se debe bombear el reloj virtual (`tester.pump(Duration)`) para drenar los timers pendientes y evitar fallos por invariantes de `!timersPending`.
- **Hit-Testing y Escala Visual en Flutter**: Al aplicar efectos de pulsación táctil tipo `AnimatedScale` o micro-animaciones a controles con contratos de hit-test estrictos (ej. gutters y áreas mínimas de 48px), la escala debe aplicarse exclusivamente al `child` visual interno y nunca al contenedor o listener externo que delimita el `RenderBox`.
- **Geometría Responsiva en Tablets (4:3 y 16:10)**: En viewports altos de tablets tipo iPad (1024x768 / 1180x820), los sticks y D-pad conservan una superficie táctil amplia (>100px y >80px de lado menor respectivamente) con un ratio de aspecto de ~0.30..0.57 que garantiza comodidad para el pulgar sin colapsar ni solapar el gutter de 8px.

---

## 4. Convenciones y Comandos Clave del Proyecto

### Windows (.NET 10, x64)
- Restauración: `dotnet restore windows/Pulgapp.sln --force-evaluate`
- Compilación: `dotnet build windows/Pulgapp.sln --configuration Release --no-restore -p:Platform=x64`
- Tests Unitarios e Integración: `dotnet test windows/Pulgapp.sln --configuration Release --no-build -p:Platform=x64`
- Herramienta de Carga: `dotnet run --project windows/tools/Pulgapp.LoadGenerator/Pulgapp.LoadGenerator.csproj --configuration Release --no-build -p:Platform=x64 -- --clients 8 --rate-hz 120 --duration-seconds 10`

### Mobile (Flutter / Dart)
- Dependencias: `flutter pub get` (desde `mobile/`)
- Análisis estático: `flutter analyze --no-pub`
- Tests unitarios y de widgets: `flutter test --no-pub`
- Compilación debug APK: `flutter build apk --debug --no-pub`

### Distribución y Empaquetado de Releases (PadLink v2.0.0)
- Empaquetado Completo Local: `powershell -ExecutionPolicy Bypass -File tools/package-release.ps1` (genera `PadLink-Portable-win-x64.zip`, `PadLink-Setup-win-x64.msi` y `PadLink-Android.apk` firmado en `release/`).
- CI de PR/Push: `.github/workflows/ci.yml` (`dotnet restore --locked-mode`, build & 88 tests Windows; `dart test`, `flutter analyze`, 106 tests Flutter).
- GitHub Actions Release: `.github/workflows/release.yml` compila ZIP + MSI (WiX v5.0.2) y APK release firmado (requiere secrets `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`) y publica en GitHub Releases al crear tags `v*` o vía `workflow_dispatch`.
- Nunca subir `mobile/android/key.properties`, `mobile/android/keystore/`, `*.jks` ni `*.keystore` a Git.
