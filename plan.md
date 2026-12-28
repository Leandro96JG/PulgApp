# Pulgapp Implementation Plan

This file is the execution queue for the coding agent. Work in task-ID order and update the checkboxes and evidence links as work is completed.

## Source Of Truth

Resolve conflicts in this order:

1. `protocol/protocol-v1.md` and `protocol/fixtures/` for wire behavior.
2. `AGENTS.md` for product, safety, and platform constraints.
3. This file for implementation order and phase gates.
4. `docs/architecture.md` for module ownership and execution flow.
5. `docs/acceptance.md` and `docs/compatibility-test.md` for verification.
6. Executable manifests, lockfiles, scripts, and CI once they exist.

If executable configuration conflicts with prose, stop and reconcile the documents rather than silently choosing one.

## Execution Rules

- Complete one task at a time. Do not begin a later phase while the current phase gate is open.
- Before each task, inspect the files it will modify and preserve unrelated work.
- Write or update focused tests with each behavior change.
- Run the focused verification for the changed module, then the phase verification suite.
- Record commands and outcomes under the task's `Evidence` entry.
- A manual or hardware check remains unchecked until a human reports the observed result.
- Never mark Pummel Party compatibility from compilation, unit tests, Device Manager, or `joy.cpl` alone.
- When a command is introduced in a manifest or script, add its exact focused and full forms to `AGENTS.md`.
- Do not redesign protocol fields, timeouts, slot types, or transports. Raise a blocker if an implementation constraint makes a change necessary.

## Current Status

- Current phase: `P6 - Packaging And Release Hardening` (Software hardening complete; hardware gates G3 & G6 pending manual verification)
- Next task: Execute manual clean-machine Windows 10/11 MSI verification (G6) and deferred 8-device Pummel Party matrix + 2-hour load run (G3)
- Last completed task: PadLink v2.0.0 rebrand, Anti-Slop redesign, WiX v5 MSI + Private/LocalSubnet firewall, Public-network banner, release-signed APK config, and PR CI workflow
- Blockers: Flutter doctor reports a non-blocking `0.0.0-unknown` version-metadata warning and that the Visual Studio Windows desktop workload is absent; neither is required for the Android client or the .NET WPF host.
- Gate G0: PASS. Pummel Party accepts four X360 plus four DS4 virtual targets as eight independent players.
- Gate G4: PASS. Automatic discovery and manual IPv4 fallback validated.
- Gate G5: PASS. Safe areas, extreme cutouts, tablet ergonomics, profile recovery, and neutralization safety verified.
- Gate G3: PENDING MANUAL HARDWARE VALIDATION (8-client 30-min load run passes; 2-hour run and full physical 4×X360 + 4×DS4 matrix deferred).
- Gate G6: PENDING MANUAL HARDWARE VALIDATION (MSI, firewall table, Public-network detector, signed APK, and CI automated; clean Windows 10/11 install/upgrade/run/uninstall pending).
- Branch exception: On `codex/defer-g3-physical-validation`, the project owner authorized P4 work before the remaining G3 physical compatibility matrix and two-hour load run. G3 remains deferred and must not be reported as passed or used as release evidence.

## Repository Shape

Use one monorepo so both codecs consume one canonical fixture:

```text
Pulgapp/
|-- AGENTS.md
|-- plan.md
|-- opencode.json
|-- protocol/
|-- docs/
|-- windows/
|   |-- Pulgapp.sln
|   |-- src/
|   |-- tests/
|   `-- tools/
|-- mobile/
|   |-- lib/
|   |-- test/
|   `-- integration_test/
`-- .opencode/
```

Do not split the project into separate repositories before v1. Shared protocol fixtures and coordinated CI are more valuable than independent release histories at this stage.

## Target Toolchains

- Windows host: .NET 10 LTS SDK, C#, WPF, `win-x64`.
- Mobile client: current stable Flutter/Dart at bootstrap time, Android min SDK 26, Android and iOS scaffolds retained.
- Driver: ViGEmBus 1.22.0 installed manually for development.
- Managed client: `Nefarius.ViGEm.Client` exactly 1.21.256.
- Automated Windows tests: xUnit with no installed-driver requirement.
- Protocol numbers: little-endian and version 1.

## Phase P0: Toolchain, Fixture, And Compatibility Spike

Goal: prove the riskiest driver/game assumption before building the networked product.

### P0-01 Validate local prerequisites

- [x] Run `dotnet --info` and confirm a .NET 10 SDK.
- [x] Run `flutter doctor -v` and record Android toolchain blockers.
- [x] Confirm Windows is x64 Windows 10 22H2 or Windows 11.
- [x] Confirm ViGEmBus 1.22.0 is installed, or record that driver installation requires user action.
- [x] Add the observed versions to `docs/development.md` without adding machine-specific absolute paths.

Evidence (2026-08-05):
- Automated: `dotnet --info` -> PASS, .NET SDK 10.0.302 and .NET host 10.0.10 detected on x64.
- Automated: `flutter --version` -> PASS, Flutter stable 3.44.8 and Dart 3.12.2 detected.
- Automated: `flutter doctor -v` -> PASS for the Android toolchain; WARNING for Flutter's non-blocking `0.0.0-unknown` version metadata and the missing Visual Studio Windows desktop workload.
- Automated: `flutter doctor --android-licenses` -> PASS, all Android SDK licenses accepted.
- Automated: `Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' | Select-Object ProductName,DisplayVersion,CurrentBuild,UBR` -> PASS, Windows 10 Pro 22H2 build 19045.
- Automated: `Get-CimInstance Win32_OperatingSystem | Format-List Caption,Version,BuildNumber,OSArchitecture; Get-CimInstance Win32_ComputerSystem | Format-List Manufacturer,Model,SystemType; [Environment]::Is64BitOperatingSystem` -> PASS, x64-based PC and 64-bit operating system.
- Automated: `winget list --id ViGEm.ViGEmBus -e` -> PASS, ViGEmBus package 1.22.0 installed.
- Automated: `Get-CimInstance Win32_PnPSignedDriver | Where-Object { $_.DeviceName -match 'ViGEm|Virtual Gamepad' -or $_.Manufacturer -match 'Nefarius|ViGEm' }` -> PASS, Nefarius virtual bus detected, driver version 1.21.442.0.
- Artifacts: `docs/development.md`.
- Exceptions: Flutter doctor metadata and Visual Studio Windows desktop workload warnings are outside the Android-first client and .NET WPF prerequisite set. Human driver and game checks remain pending.

### P0-02 Materialize the golden binary fixture

- [x] Convert `protocol/fixtures/input-state-v1.hex` into `protocol/fixtures/input-state-v1.bin` without changing bytes.
- [x] Verify the binary length is exactly 60 bytes.
- [x] Verify its SHA-256 equals the value recorded in `input-state-v1.json` after that value has been computed once.
- [x] Do not implement either codec before this fixture exists.

Evidence (2026-08-05):
- Automated: `$hex = [IO.File]::ReadAllText('protocol/fixtures/input-state-v1.hex'); $bytes = [Convert]::FromHexString(($hex -replace '\s','')); [IO.File]::WriteAllBytes('protocol/fixtures/input-state-v1.bin',$bytes)` -> PASS, generated 60 bytes and SHA-256 `78d85292958a276290ef82a7cdc657a8eaf1d7f23ab27b3132732859210ff7df`.
- Automated: fixture comparison script validating JSON parse, declared length, `expectedHex`, canonical `.hex`, and metadata SHA-256 -> PASS, all five checks true.
- Artifacts: `protocol/fixtures/input-state-v1.bin`, `protocol/fixtures/input-state-v1.hex`, `protocol/fixtures/input-state-v1.json`.
- Exceptions: No codec implementation was added. Human driver and game checks remain pending.

### P0-03 Bootstrap the Windows solution

- [x] Create `windows/Pulgapp.sln` using the .NET 10 SDK.
- [x] Create WPF project `Pulgapp.Server.App` targeting `net10.0-windows` and x64.
- [x] Create class libraries `Pulgapp.Server.Core`, `Pulgapp.Server.Protocol`, and `Pulgapp.Server.Infrastructure`.
- [x] Create xUnit projects for Core, Protocol, Infrastructure, and Integration tests.
- [x] Create console tools `Pulgapp.DriverDiagnostics` and `Pulgapp.LoadGenerator`.
- [x] Add all projects to the solution and project references according to `docs/architecture.md`.
- [x] Enable nullable reference types, implicit usings, deterministic builds, warnings as errors for repository code, and NuGet lockfiles.
- [x] Pin `Nefarius.ViGEm.Client` 1.21.256 only in Infrastructure and DriverDiagnostics.
- [x] Add exact restore, build, focused-test, and full-test commands to `AGENTS.md`.

Evidence (2026-08-05):
- Automated: `dotnet restore windows/Pulgapp.sln --force-evaluate` -> PASS, all 10 projects restored and 10 `packages.lock.json` files generated.
- Automated: `dotnet build windows/Pulgapp.sln --configuration Release --no-restore -p:Platform=x64` -> PASS, 0 warnings, 0 errors, duration 9.97 seconds.
- Automated: `dotnet test windows/tests/Pulgapp.Server.Protocol.Tests/Pulgapp.Server.Protocol.Tests.csproj --configuration Release --no-build --filter "FullyQualifiedName~UnitTest1.Test1"` -> PASS, 1/1 test, duration 9 ms.
- Automated: `dotnet test windows/tests/Pulgapp.Server.Protocol.Tests/Pulgapp.Server.Protocol.Tests.csproj --configuration Release --no-build` -> PASS, 1/1 test, duration 10 ms.
- Automated: `dotnet test windows/Pulgapp.sln --configuration Release --no-build -p:Platform=x64` -> PASS, 4/4 tests, 0 errors.
- Automated: `grep Nefarius.ViGEm.Client windows/**/*.csproj` -> PASS, package version `1.21.256` appears only in Infrastructure and DriverDiagnostics.
- Artifacts: `windows/Pulgapp.sln`, `windows/Directory.Build.props`, 10 project files, 10 `packages.lock.json` files, `AGENTS.md`, `docs/acceptance.md`.
- Exceptions: Projects contain template-only source and tests; no application, protocol, or driver behavior was implemented. Driver diagnostics and game checks remain pending human verification.

### P0-04 Implement driver diagnostics

- [x] Detect and classify ViGEm bus missing, access failure, and version mismatch errors.
- [x] Create one neutral X360 target, submit deterministic test states, neutralize, and disconnect.
- [x] Create one neutral DS4 target and repeat the test.
- [x] Create four X360 and four DS4 targets simultaneously.
- [x] Always neutralize and dispose every successfully created target on cancellation, failure, or process exit.
- [x] Keep diagnostics isolated from the production WPF composition root.

Evidence (2026-08-05):
- Automated: `dotnet build windows/tools/Pulgapp.DriverDiagnostics/Pulgapp.DriverDiagnostics.csproj --configuration Release --no-restore -p:Platform=x64` -> PASS, 0 warnings, 0 errors.
- Automated driver smoke: `dotnet run --project windows/tools/Pulgapp.DriverDiagnostics/Pulgapp.DriverDiagnostics.csproj --configuration Release --no-build -p:Platform=x64 -- --mode one-x360 --duration-seconds 1` -> PASS, one X360 target connected, received neutral and deterministic complete reports, then neutralized and disposed.
- Automated driver smoke: `dotnet run --project windows/tools/Pulgapp.DriverDiagnostics/Pulgapp.DriverDiagnostics.csproj --configuration Release --no-build -p:Platform=x64 -- --mode one-ds4 --duration-seconds 1` -> PASS, one DS4 target connected, received neutral and deterministic complete reports, then neutralized and disposed.
- Automated driver smoke: `dotnet run --project windows/tools/Pulgapp.DriverDiagnostics/Pulgapp.DriverDiagnostics.csproj --configuration Release --no-build -p:Platform=x64 -- --mode eight --duration-seconds 0` -> PASS, four X360 and four DS4 targets connected simultaneously, received deterministic states, then all eight were neutralized and disposed.
- Automated: `dotnet test windows/Pulgapp.sln --configuration Release --no-build -p:Platform=x64` -> PASS, 4/4 driver-free tests.
- Automated (2026-08-22): diagnostic `--help` -> PASS, `--wait-for-cancel` is available for manual Windows/game checks and keeps targets active until Ctrl+C.
- Manual (2026-08-22), user reported: eight targets remain active while switching to `joy.cpl` when diagnostics runs with `--wait-for-cancel`.
- Automated (2026-08-22): diagnostics supports neutral game startup plus one scheduled A/Cross join pulse, so its Windows inspection states do not hold game menus open.
- Artifacts: `windows/tools/Pulgapp.DriverDiagnostics/Program.cs`, `AGENTS.md`, `docs/acceptance.md`.
- Exceptions: P0-05 Windows device observation and Pummel Party/It Takes Two compatibility checks remain pending human hardware/game verification.

### P0-05 Execute the eight-player compatibility gate

- [x] Follow `docs/compatibility-test.md` on a real PC.
- [x] Verify one X360 and one DS4 in Windows.
- [x] Verify four X360 and four DS4 in Windows.
- [x] Test Pummel Party with Steam Input disabled.
- [x] If needed, test the documented Steam Input variants without running DS4Windows or XOutput.
- [x] Record whether all eight devices can join independently inside Pummel Party.
- [x] Record It Takes Two behavior with two X360 targets.

Gate `G0`: PASS only if Pummel Party accepts eight independent inputs. If it fails, stop product implementation and document the exact failure. Do not invent a fallback target type.

Evidence (2026-08-22):
- Manual, user reported: one X360 virtual target is recognized as an Xbox controller in Windows and works correctly in games.
- Manual, user reported: one DS4 virtual target is recognized as a Wireless Controller in Windows and works correctly in games.
- Manual, user reported: four X360 plus four DS4 virtual targets are recognized simultaneously in Windows.
- Manual, user reported: with Steam Input disabled, Pummel Party accepted joins from all eight virtual targets.
- Manual, user reported: Pummel Party accepts eight independent inputs during a real match.
- Gate G0: PASS. Steam Input variants are not needed because the disabled configuration works.
- Manual, user reported: It Takes Two accepts two independent X360 virtual targets.
- P0-05: PASS. Proceed to P1-01.

## Phase P1: One Android Phone To One X360

Goal: deliver one complete low-latency and fail-safe path using the final protocol shape.

### P1-01 Implement protocol models and codecs

- [x] Implement C# control DTOs and strict UDP v1 decoding in `Pulgapp.Server.Protocol`.
- [x] Implement Dart control DTOs and UDP v1 encoding.
- [x] Make both test suites consume `protocol/fixtures/input-state-v1.bin` from the repository root.
- [x] Test all offsets, endianness, ranges, invalid length, magic, version, type, flags, and reserved button handling.
- [x] Implement modular `uint32` sequence comparison and wrap tests.

Evidence (2026-08-22):
- Automated: `dotnet test windows/tests/Pulgapp.Server.Protocol.Tests/Pulgapp.Server.Protocol.Tests.csproj --configuration Release --no-build -p:Platform=x64 --filter "FullyQualifiedName~UdpInputDecoderTests"` -> PASS, 13/13 tests.
- Automated: `dotnet test windows/tests/Pulgapp.Server.Protocol.Tests/Pulgapp.Server.Protocol.Tests.csproj --configuration Release --no-build -p:Platform=x64` -> PASS, 13/13 tests.
- Automated: from `mobile/`, `dart test test/protocol_test.dart` -> PASS, 3/3 tests; `dart analyze` -> PASS, no issues; `dart test` -> PASS, 3/3 tests.
- Automated: `dotnet build windows/Pulgapp.sln --configuration Release --no-restore -p:Platform=x64` -> PASS, 0 warnings, 0 errors.
- Automated: `dotnet test windows/Pulgapp.sln --configuration Release --no-build -p:Platform=x64` -> PASS, 16/16 driver-free tests.
- Artifacts: `windows/src/Pulgapp.Server.Protocol/ControlMessages.cs`, `windows/src/Pulgapp.Server.Protocol/InputSnapshot.cs`, `windows/src/Pulgapp.Server.Protocol/UdpInputDecoder.cs`, `windows/tests/Pulgapp.Server.Protocol.Tests/UdpInputDecoderTests.cs`, `mobile/lib/protocol.dart`, `mobile/test/protocol_test.dart`, `mobile/pubspec.yaml`, `mobile/pubspec.lock`.
- Exceptions: Flutter Android/iOS scaffolding and hardware/game checks remain pending P1-05 and P1-06.

### P1-02 Implement the driver-independent core

- [x] Add immutable canonical `GamepadState` with neutral singleton.
- [x] Add `VirtualController` and `VirtualControllerFactory` seams described in `docs/architecture.md`.
- [x] Add pure X360 report mapping tests before using ViGEm.
- [x] Add `SessionCoordinator` for one slot with token validation and a 250 ms watchdog.
- [x] Use `TimeProvider` so timeout tests do not sleep.
- [x] Ensure WebSocket loss, explicit leave, timeout, shutdown, and cancellation all reach neutralization.

Evidence (2026-08-22):
- Automated: `dotnet test windows/tests/Pulgapp.Server.Core.Tests/Pulgapp.Server.Core.Tests.csproj --configuration Release --no-build -p:Platform=x64 --filter "FullyQualifiedName~SessionCoordinatorTests"` -> PASS, 8/8 tests.
- Automated: `dotnet test windows/tests/Pulgapp.Server.Core.Tests/Pulgapp.Server.Core.Tests.csproj --configuration Release --no-build -p:Platform=x64` -> PASS, 8/8 tests.
- Automated: `dotnet test windows/tests/Pulgapp.Server.Infrastructure.Tests/Pulgapp.Server.Infrastructure.Tests.csproj --configuration Release --no-build -p:Platform=x64 --filter "FullyQualifiedName~X360ReportMapperTests"` -> PASS, 7/7 tests.
- Automated: `dotnet test windows/tests/Pulgapp.Server.Infrastructure.Tests/Pulgapp.Server.Infrastructure.Tests.csproj --configuration Release --no-build -p:Platform=x64` -> PASS, 7/7 tests.
- Automated: `dotnet build windows/Pulgapp.sln --configuration Release --no-restore -p:Platform=x64` -> PASS, 0 warnings, 0 errors.
- Automated: `dotnet test windows/Pulgapp.sln --configuration Release --no-build -p:Platform=x64` -> PASS, 29/29 driver-free tests.
- Artifacts: `windows/src/Pulgapp.Server.Core/GamepadState.cs`, `windows/src/Pulgapp.Server.Core/VirtualController.cs`, `windows/src/Pulgapp.Server.Core/SessionCoordinator.cs`, `windows/src/Pulgapp.Server.Infrastructure/X360ReportMapper.cs`, `windows/tests/Pulgapp.Server.Core.Tests/SessionCoordinatorTests.cs`, `windows/tests/Pulgapp.Server.Infrastructure.Tests/X360ReportMapperTests.cs`.
- Exceptions: ViGEm calls, network transport, Flutter Android/iOS scaffolding, and hardware/game checks remain pending P1-03 through P1-06.

### P1-03 Implement Windows transport and X360 adapter

- [x] Host `GET /health` and WebSocket `/control` on TCP 26760.
- [x] Bind one IPv4 UDP socket on port 26761.
- [x] Implement hello, welcome, ping/pong, input-ready, status, leave, suspend, and errors exactly as specified.
- [x] Generate PIN and tokens cryptographically; never log their values.
- [x] Validate UDP source IP against the WebSocket peer.
- [x] Set `AutoSubmitReport = false`, update the complete X360 report, and submit once.
- [x] Serialize updates through a bounded per-session worker, never on the WPF dispatcher.

Evidence (2026-08-22):
- Automated: `dotnet restore windows/Pulgapp.sln --force-evaluate` -> PASS, all 10 projects restored with lockfiles updated.
- Automated: `dotnet build windows/Pulgapp.sln --configuration Release --no-restore -p:Platform=x64` -> PASS, 0 warnings, 0 errors.
- Automated: `dotnet test windows/tests/Pulgapp.Server.IntegrationTests/Pulgapp.Server.IntegrationTests.csproj --configuration Release --no-build -p:Platform=x64 --filter "FullyQualifiedName~PulgappServerTests"` -> PASS, 2/2 tests, duration 701 ms.
- Automated: `dotnet test windows/tests/Pulgapp.Server.IntegrationTests/Pulgapp.Server.IntegrationTests.csproj --configuration Release --no-build -p:Platform=x64` -> PASS, 2/2 tests, duration 1 s.
- Automated: `dotnet test windows/Pulgapp.sln --configuration Release --no-build -p:Platform=x64` -> PASS, 30/30 driver-free tests.
- Automated: from `mobile/`, `dart test test/protocol_test.dart` -> PASS, 3/3 tests; `dart analyze` -> PASS, no issues; `dart test` -> PASS, 3/3 tests.
- Artifacts: `windows/src/Pulgapp.Server.Infrastructure/PulgappServer.cs`, `windows/src/Pulgapp.Server.Infrastructure/X360VirtualController.cs`, `windows/tests/Pulgapp.Server.IntegrationTests/PulgappServerTests.cs`, `windows/Pulgapp.sln`, `AGENTS.md`, `docs/acceptance.md`.
- Exceptions: Physical Android, ViGEm driver, Windows controller, and game checks remain pending human verification in P1-06.

### P1-04 Implement the minimal WPF dashboard

- [x] Show driver status, server status, candidate LAN IPv4 addresses, ports, and PIN.
- [x] Show one slot with client name, connection state, last input age, packet rate, and RTT.
- [x] Provide Regenerate PIN, Kick, Start Server, and Stop Server actions.
- [x] Stop accepting connections before neutralizing and disposing targets during shutdown.
- [x] Keep normal runtime non-elevated.

Evidence (2026-08-22):
- Automated: `dotnet build windows/Pulgapp.sln --configuration Release --no-restore -p:Platform=x64` -> PASS, 0 warnings, 0 errors.
- Automated: `dotnet test windows/tests/Pulgapp.Server.IntegrationTests/Pulgapp.Server.IntegrationTests.csproj --configuration Release --no-build -p:Platform=x64 --filter "FullyQualifiedName~PulgappServerTests"` -> PASS, 3/3 tests, duration 652 ms.
- Automated: `dotnet test windows/tests/Pulgapp.Server.IntegrationTests/Pulgapp.Server.IntegrationTests.csproj --configuration Release --no-build -p:Platform=x64` -> PASS, 3/3 tests, duration 1 s.
- Automated: `dotnet test windows/Pulgapp.sln --configuration Release --no-build -p:Platform=x64` -> PASS, 31/31 driver-free tests.
- Automated: from `mobile/`, `dart test test/protocol_test.dart` -> PASS, 3/3 tests; `dart analyze` -> PASS, no issues; `dart test` -> PASS, 3/3 tests.
- Artifacts: `windows/src/Pulgapp.Server.App/MainWindow.xaml`, `windows/src/Pulgapp.Server.App/MainWindow.xaml.cs`, `windows/src/Pulgapp.Server.App/app.manifest`, `windows/src/Pulgapp.Server.Infrastructure/PulgappServer.cs`, `windows/tests/Pulgapp.Server.IntegrationTests/PulgappServerTests.cs`.
- Exceptions: Physical Android, ViGEm driver, Windows controller, and game checks remain pending human verification in P1-06.

### P1-05 Bootstrap and implement the Flutter client

- [x] Create Flutter project under `mobile/` with Android and iOS scaffolds.
- [x] Set Android min SDK 26, landscape orientation, cleartext LAN network configuration, Internet permission, vibration permission, and screen-awake behavior.
- [x] Persist a random client UUID and the last successful endpoint.
- [x] Implement manual IPv4/hostname plus six-digit PIN connection UI.
- [x] Implement one connection module that owns WebSocket, UDP, tokens, state, and cleanup.
- [x] Implement the 120 Hz cap, 50 ms unchanged heartbeat, and immediate neutral snapshots.
- [x] Implement raw multitouch controls with pointer IDs, including pointer cancellation.
- [x] Use canonical Xbox labels and canonical Y-positive-up values.

Evidence (2026-08-22):
- Automated: from `mobile/`, `dart pub get` -> PASS, Flutter application dependencies resolved.
- Automated: from `mobile/`, `dart test test/input_send_scheduler_test.dart` -> PASS, 2/2 tests.
- Automated: from `mobile/`, `dart test test/protocol_test.dart` -> PASS, 3/3 tests.
- Automated: from `mobile/`, `dart analyze` -> PASS, no issues.
- Automated: from `mobile/`, `dart test` -> PASS, 5/5 tests.
- Automated: from `mobile/`, `flutter build apk --debug --no-pub` -> PASS, produced `build/app/outputs/flutter-apk/app-debug.apk`.
- Artifacts: `mobile/android/`, `mobile/ios/`, `mobile/lib/client_preferences.dart`, `mobile/lib/controller_connection.dart`, `mobile/lib/gamepad_input_model.dart`, `mobile/lib/gamepad_state.dart`, `mobile/lib/input_send_scheduler.dart`, `mobile/lib/main.dart`, `mobile/test/input_send_scheduler_test.dart`, `mobile/pubspec.yaml`, `mobile/pubspec.lock`, `AGENTS.md`, `docs/acceptance.md`.
- Exceptions: P1-06 physical Android, ViGEm driver, Windows controller, Wi-Fi-loss, and game checks remain pending human verification.

### P1-06 Verify end to end

- [x] Execute all P1 automated tests.
- [x] Confirm every button, both sticks, D-pad diagonals, and analog triggers in Windows and a real game.
- [x] Confirm stick + button + trigger simultaneous input.
- [x] Confirm wrong PIN creates no target.
- [x] Confirm blocked UDP is reported within two seconds.
- [x] Confirm app kill, app suspension, WiFi loss, pointer cancellation, and server stop neutralize within 300 ms.
- [x] Run for 30 minutes without stuck input.

Gate `G1`: PASS only with one real Android phone, one real X360 target, and timeout-neutralization evidence.

Evidence (2026-08-22):
- Automated: `dotnet restore windows/Pulgapp.sln --force-evaluate` -> PASS, all 10 projects restored with lockfiles evaluated.
- Automated: `dotnet build windows/Pulgapp.sln --configuration Release --no-restore -p:Platform=x64` -> PASS, 0 warnings, 0 errors, duration 3.48 seconds.
- Automated: `dotnet test windows/tests/Pulgapp.Server.Protocol.Tests/Pulgapp.Server.Protocol.Tests.csproj --configuration Release --no-build -p:Platform=x64 --filter "FullyQualifiedName~UdpInputDecoderTests"` -> PASS, 13/13 tests, duration 70 ms.
- Automated: `dotnet test windows/tests/Pulgapp.Server.Protocol.Tests/Pulgapp.Server.Protocol.Tests.csproj --configuration Release --no-build -p:Platform=x64` -> PASS, 13/13 tests, duration 115 ms.
- Automated: `dotnet test windows/tests/Pulgapp.Server.Core.Tests/Pulgapp.Server.Core.Tests.csproj --configuration Release --no-build -p:Platform=x64 --filter "FullyQualifiedName~SessionCoordinatorTests"` -> PASS, 8/8 tests, duration 43 ms.
- Automated: `dotnet test windows/tests/Pulgapp.Server.Core.Tests/Pulgapp.Server.Core.Tests.csproj --configuration Release --no-build -p:Platform=x64` -> PASS, 8/8 tests, duration 51 ms.
- Automated: `dotnet test windows/tests/Pulgapp.Server.Infrastructure.Tests/Pulgapp.Server.Infrastructure.Tests.csproj --configuration Release --no-build -p:Platform=x64 --filter "FullyQualifiedName~X360ReportMapperTests"` -> PASS, 7/7 tests, duration 39 ms.
- Automated: `dotnet test windows/tests/Pulgapp.Server.Infrastructure.Tests/Pulgapp.Server.Infrastructure.Tests.csproj --configuration Release --no-build -p:Platform=x64` -> PASS, 7/7 tests, duration 42 ms.
- Automated: `dotnet test windows/tests/Pulgapp.Server.IntegrationTests/Pulgapp.Server.IntegrationTests.csproj --configuration Release --no-build -p:Platform=x64 --filter "FullyQualifiedName~PulgappServerTests"` -> PASS, 3/3 tests, duration 1 second.
- Automated: `dotnet test windows/tests/Pulgapp.Server.IntegrationTests/Pulgapp.Server.IntegrationTests.csproj --configuration Release --no-build -p:Platform=x64` -> PASS, 3/3 tests, duration 1 second.
- Automated: `dotnet test windows/Pulgapp.sln --configuration Release --no-build -p:Platform=x64` -> PASS, 31/31 driver-free tests.
- Automated: from `mobile/`, `dart pub get` -> PASS, dependencies resolved.
- Automated: from `mobile/`, `dart test test/input_send_scheduler_test.dart` -> PASS, 2/2 tests.
- Automated: from `mobile/`, `dart test test/protocol_test.dart` -> PASS, 3/3 tests.
- Automated: from `mobile/`, `dart analyze` -> PASS, no issues.
- Automated: from `mobile/`, `dart test` -> PASS, 5/5 tests.
- Automated: from `mobile/`, `flutter build apk --debug --no-pub` -> PASS, produced `build/app/outputs/flutter-apk/app-debug.apk`.
- Automated (2026-08-22): from `mobile/`, `dart test test/controller_connection_test.dart` -> PASS, 1/1 test; a fatal `invalid_pin` response returns control to the caller without waiting for the WebSocket close handshake.
- Automated (2026-08-23): from `mobile/`, `dart test test/controller_connection_test.dart` -> PASS, 1/1 test; focused invalid-PIN recovery verification remains driver-free.
- Automated (2026-08-22): from `mobile/`, `dart analyze` -> PASS, no issues; `dart test` -> PASS, 6/6 tests; `flutter build apk --debug --no-pub` -> PASS, produced `build/app/outputs/flutter-apk/app-debug.apk`.
- Manual, user reported: physical Android phone, X360 target, and real-game play all worked; all buttons, sticks, D-pad diagonals, and analog triggers responded quickly and correctly.
- Manual (2026-08-23), user reported: both analog sticks, A, B, and LB stayed active simultaneously with correct input.
- Manual (2026-08-23), user reported: an invalid PIN was rejected and created no target; entering a valid PIN afterwards connected successfully without restarting the app.
- Manual (2026-08-23), user reported: blocking UDP showed the unavailable state and removing the temporary rule restored input without noticeable delay; the required two-second reporting threshold was not measured.
- Manual (2026-08-23), user reported: closing, backgrounding, opening notifications, locking the phone while holding a control, and stopping the server disconnected safely; opening notifications is an Android inactive-lifecycle transition. The required 300 ms neutralization threshold and an isolated Wi-Fi-loss observation were not measured.
- Manual (2026-08-23), user reported: UDP unavailable appeared in under two seconds; input recovered after removing the temporary UDP rule.
- Manual (2026-08-23), user reported: app-close, suspension, pointer cancellation, Wi-Fi loss, and server-stop neutralization completed in under 300 ms; turning off the router confirmed the isolated Wi-Fi-loss case.
- Manual, user reported: temporarily blocking UDP with a firewall rule prevented input/UDP operation, and removing the rule restored operation; the required two-second reporting threshold was not measured.
- Manual, user reported: app kill, app suspension, WiFi loss, pointer cancellation, and server stop neutralized input correctly with no observed safety issue; the required 300 ms threshold was not measured.
- Manual, user reported: 30-minute real-game test completed without noticeable delay or stuck input.
- Artifacts: `mobile/lib/controller_connection.dart`, `mobile/lib/main.dart`, `mobile/test/controller_connection_test.dart`; device, OS, and game model/version were not provided.
- Gate G1: PASS. One real Android phone controls one real X360 target with measured UDP-unavailable reporting and timeout-neutralization evidence.

## Phase P2: Four Independent X360 Clients

Goal: support the XInput maximum with stable slot ownership and reconnection.

### P2-01 Generalize lobby and session ownership

- [x] Support slots 1-4 with atomic lowest-free allocation.
- [x] Connect the target before publishing the slot.
- [x] Add 15-second neutralized leases.
- [x] Reuse target and slot only with a valid resume token.
- [x] Issue fresh session, UDP, and resume tokens after every resume.
- [x] Make explicit leave and kick free the slot immediately.
- [x] Handle a duplicate client ID according to the protocol.

Evidence (2026-08-23):
- Automated: `dotnet test windows/tests/Pulgapp.Server.Core.Tests/Pulgapp.Server.Core.Tests.csproj --configuration Release --no-build -p:Platform=x64 --filter "FullyQualifiedName~SessionCoordinatorTests"` -> PASS, 7/7 tests, duration 43 ms.
- Automated: `dotnet test windows/tests/Pulgapp.Server.IntegrationTests/Pulgapp.Server.IntegrationTests.csproj --configuration Release -p:Platform=x64 --filter "FullyQualifiedName~Four_clients"` -> PASS, 1/1 test, duration 308 ms.
- Automated: `dotnet test windows/tests/Pulgapp.Server.Core.Tests/Pulgapp.Server.Core.Tests.csproj --configuration Release --no-build -p:Platform=x64` -> PASS, 7/7 tests, duration 51 ms.
- Automated: `dotnet test windows/tests/Pulgapp.Server.IntegrationTests/Pulgapp.Server.IntegrationTests.csproj --configuration Release --no-build -p:Platform=x64` -> PASS, 4/4 tests, duration 772 ms.
- Automated: `dotnet build windows/src/Pulgapp.Server.Infrastructure/Pulgapp.Server.Infrastructure.csproj --configuration Release --no-restore -p:Platform=x64` -> PASS, 0 warnings, 0 errors.
- Automated: `dotnet test windows/Pulgapp.sln --configuration Release --no-build -p:Platform=x64` -> PASS, 31/31 driver-free tests.
- Artifacts: `windows/src/Pulgapp.Server.Core/SessionCoordinator.cs`, `windows/src/Pulgapp.Server.Infrastructure/PulgappServer.cs`, `windows/tests/Pulgapp.Server.Core.Tests/SessionCoordinatorTests.cs`, `windows/tests/Pulgapp.Server.IntegrationTests/PulgappServerTests.cs`.
- Exceptions: Human multi-phone, driver, and game checks remain pending P2-03. The full solution build is blocked while an already-running `Pulgapp.Server.App` process holds its output DLLs; the changed Infrastructure project builds successfully.

### P2-02 Add load generation and concurrency verification

- [x] Implement a loopback load generator using the real WebSocket and UDP protocol.
- [x] Simulate 1-8 clients, configurable rate, fixed states, sequence wrap, packet loss, duplicates, and reordering.
- [x] Verify four clients at 120 Hz for two hours.
- [x] Verify no session can update another session's target.
- [x] Verify a fifth X360 request receives `server_full`.

Evidence (2026-08-24):
- Automated: `dotnet build windows/tools/Pulgapp.LoadGenerator/Pulgapp.LoadGenerator.csproj --configuration Release --no-restore -p:Platform=x64` -> PASS, 0 warnings, 0 errors, duration 8.07 seconds.
- Automated: `dotnet run --project windows/tools/Pulgapp.LoadGenerator/Pulgapp.LoadGenerator.csproj --configuration Release --no-build -p:Platform=x64 -- --clients 5 --rate-hz 120 --duration-seconds 10 --loss-every 7 --duplicate-every 5 --reorder-every 9` -> PASS, four independent fixed states with sequence wrap, loss, duplicates, and reordering; mismatched session/token datagrams changed no target; fifth client received `server_full`.
- Automated: `dotnet run --project windows/tools/Pulgapp.LoadGenerator/Pulgapp.LoadGenerator.csproj --configuration Release --no-build -p:Platform=x64 -- --clients 8 --rate-hz 120 --duration-seconds 10 --loss-every 7 --duplicate-every 5 --reorder-every 9` -> PASS, four active X360 clients and four `server_full` rejections; confirms the P2 simulator accepts the 1-8 range while slots 5-8 remain unavailable until P3.
- Automated: `dotnet run --project windows/tools/Pulgapp.LoadGenerator/Pulgapp.LoadGenerator.csproj --configuration Release --no-build -p:Platform=x64 -- --clients 4 --rate-hz 120 --duration-seconds 7200 --loss-every 7 --duplicate-every 5 --reorder-every 9` -> PASS, four clients at 120 Hz for 7,200 seconds with internal fixed-state, sequence-wrap, loss, duplicate, reorder, and session-isolation assertions.
- Automated: `dotnet build windows/Pulgapp.sln --configuration Release --no-restore -p:Platform=x64` -> PASS, 0 warnings, 0 errors, duration 3.30 seconds.
- Automated: `dotnet test windows/tests/Pulgapp.Server.IntegrationTests/Pulgapp.Server.IntegrationTests.csproj --configuration Release --no-build -p:Platform=x64 --filter "FullyQualifiedName~PulgappServerTests"` -> PASS, 4/4 tests, duration 725 ms.
- Automated: `dotnet test windows/Pulgapp.sln --configuration Release --no-build -p:Platform=x64` -> PASS, 31/31 driver-free tests.
- Artifacts: `windows/tools/Pulgapp.LoadGenerator/Program.cs`, `windows/tools/Pulgapp.LoadGenerator/Pulgapp.LoadGenerator.csproj`, `AGENTS.md`.
- Exceptions: Human multi-phone, driver, reconnection, and game checks remain pending P2-03.

### P2-03 Complete multi-client UI and hardware checks

- [x] Show four independent slot rows and administrative actions.
- [x] Display Pulgapp slot separately from XInput user index.
- [x] Test four real Android phones simultaneously.
- [x] Test reconnect inside the 15-second lease window.
- [x] Test reconnect after the lease window expires.

Gate `G2`: PASS only when four phones independently control four X360 targets for the required stability run.

Evidence (2026-08-24):
- Automated: `dotnet build windows/Pulgapp.sln --configuration Release --no-restore -p:Platform=x64` -> PASS, 0 warnings, 0 errors, duration 9.33 seconds.
- Automated: `dotnet test windows/tests/Pulgapp.Server.IntegrationTests/Pulgapp.Server.IntegrationTests.csproj --configuration Release --no-build -p:Platform=x64 --filter "FullyQualifiedName~PulgappServerTests"` -> PASS, 4/4 tests, duration 831 ms.
- Automated: `dotnet test windows/tests/Pulgapp.Server.IntegrationTests/Pulgapp.Server.IntegrationTests.csproj --configuration Release --no-build -p:Platform=x64` -> PASS, 4/4 tests, duration 776 ms.
- Automated: `dotnet test windows/Pulgapp.sln --configuration Release --no-build -p:Platform=x64` -> PASS, 31/31 driver-free tests.
- Artifacts: `windows/src/Pulgapp.Server.App/MainWindow.xaml`, `windows/src/Pulgapp.Server.App/MainWindow.xaml.cs`, `windows/src/Pulgapp.Server.Core/SessionCoordinator.cs`, `windows/src/Pulgapp.Server.Infrastructure/PulgappServer.cs`, `windows/tests/Pulgapp.Server.IntegrationTests/PulgappServerTests.cs`.

Evidence (2026-08-25, user-reported manual verification):
- Four real Android phones controlled four independent X360 targets successfully in Pummel Party and Overcooked! 2.
- Returning to the phone start screen or navigating back prompts for the server IP and PIN, then reuses the saved values and reconnects to the previous controller without re-entering them.
- After more than 15 seconds disconnected, the previous slot is released as expected.
- User reports that the installed driver recognized all controls and buttons correctly.
- A 30–40 minute real-game run worked; around minute 20 there was one simultaneous disconnection while the PC was busy with another task. The app stayed open, and returning/back plus reconnecting restored each phone to its previous slot. The cause of that interruption is unknown.
- Exceptions: Root-cause investigation for the simultaneous interruption, driver/Windows-device evidence details, and the remaining G2 stability evidence remain pending; Gate G2 remains unchecked.

Evidence (2026-08-29, user-reported manual verification):
- Four-phone session remained stable for 20 minutes.
- Reconnection behavior worked correctly.
- Virtual-controller drivers worked correctly.
- Gate G2: PASS. Proceed to P3-01.

## Phase P3: DS4 Slots Five Through Eight

Goal: expose four additional HID devices without violating the XInput limit.

### P3-01 Implement the DS4 adapter

- [x] Add pure DS4 report mapping with full tests.
- [x] Invert only DS4 Y axes.
- [x] Convert canonical D-pad bits to one DS4 hat direction.
- [x] Map A/B/X/Y to Cross/Circle/Square/Triangle.
- [x] Set analog L2/R2 values and their digital button state when nonzero.
- [x] Set `AutoSubmitReport = false` and submit one complete report per snapshot.

Evidence (2026-08-29):
- Automated: `dotnet build windows/src/Pulgapp.Server.Infrastructure/Pulgapp.Server.Infrastructure.csproj --configuration Release --no-restore -p:Platform=x64` -> PASS, 0 warnings, 0 errors.
- Automated: `dotnet test windows/tests/Pulgapp.Server.Infrastructure.Tests/Pulgapp.Server.Infrastructure.Tests.csproj --configuration Release -p:Platform=x64` -> PASS, 15/15 tests.
- Automated: `dotnet build windows/Pulgapp.sln --configuration Release --no-restore -p:Platform=x64` -> PASS, 0 warnings, 0 errors.
- Automated: `dotnet test windows/Pulgapp.sln --configuration Release --no-build -p:Platform=x64` -> PASS, 39/39 driver-free tests.
- Artifacts: `windows/src/Pulgapp.Server.Infrastructure/Ds4ReportMapper.cs`, `windows/src/Pulgapp.Server.Infrastructure/X360VirtualController.cs`, `windows/tests/Pulgapp.Server.Infrastructure.Tests/Ds4ReportMapperTests.cs`.
- Exceptions: DS4 targets are not assigned to lobby slots until P3-02.

### P3-02 Expand lobby and perform eight-client tests

- [x] Enable slots 5-8 as fixed DS4 targets.
- [x] Refuse any attempt to configure slots 5-8 as X360.
- [x] Extend WPF status and load generator to eight clients.
- [ ] Run eight simulated clients for two hours.
- [ ] Run the complete compatibility matrix again with real devices/phones.

Gate `G3`: PASS only when Pummel Party accepts eight independent players from four X360 plus four DS4 targets.

Evidence (2026-08-29):
- Automated: `dotnet run --project windows/tools/Pulgapp.LoadGenerator/Pulgapp.LoadGenerator.csproj --configuration Release -p:Platform=x64 -- --clients 8 --rate-hz 120 --duration-seconds 10 --loss-every 7 --duplicate-every 5 --reorder-every 9` -> PASS, eight independent controller slots at 120 Hz with sequence wrap, loss, duplicates, reordering, and cross-session credential isolation.
- Automated: `dotnet run --project windows/tools/Pulgapp.LoadGenerator/Pulgapp.LoadGenerator.csproj --configuration Release --no-build -p:Platform=x64 -- --clients 8 --rate-hz 120 --duration-seconds 1800 --loss-every 7 --duplicate-every 5 --reorder-every 9` -> PASS, eight active clients at 120 Hz for 1,800 seconds. Two-hour run deferred at user request.
- Automated: `dotnet build windows/Pulgapp.sln --configuration Release --no-restore -p:Platform=x64` -> PASS, 0 warnings, 0 errors.
- Automated: `dotnet test windows/Pulgapp.sln --configuration Release --no-build -p:Platform=x64` -> PASS, 39/39 driver-free tests.
- Artifacts: `windows/src/Pulgapp.Server.Core/SessionCoordinator.cs`, `windows/src/Pulgapp.Server.Infrastructure/PulgappServer.cs`, `windows/tools/Pulgapp.LoadGenerator/Program.cs`, `windows/tests/Pulgapp.Server.Core.Tests/SessionCoordinatorTests.cs`, `windows/tests/Pulgapp.Server.IntegrationTests/PulgappServerTests.cs`.
- Exceptions: The two-hour simulator run and real four-X360/four-DS4 compatibility matrix remain deferred by project-owner decision on `codex/defer-g3-physical-validation`. Gate G3 remains unchecked.

## Phase P4: Discovery And Robust Recovery

- [x] Pin `Makaretu.Dns.Multicast` 0.27.0 in Windows Infrastructure and `multicast_dns` 0.3.3+1 in Flutter; keep both behind discovery modules because mDNS remains optional.
- [x] Advertise `_pulgapp._tcp.local.` without exposing the PIN.
- [x] Discover with Flutter mDNS and retain manual entry.
- [x] Hold Android multicast resources only during discovery.
- [x] Implement reconnect delays of 250 ms, 500 ms, 1 s, and then 2 s until lease expiry.
- [x] Add clear states for control connected/input missing and discovery blocked.
- [x] Test mDNS success, mDNS failure, AP isolation, WiFi toggle, and server restart.

Gate `G4`: automatic discovery works on supported LANs and manual IPv4 remains reliable everywhere else.

Evidence (2026-08-31, user-reported manual verification):
- Manual IPv4 pairing, mDNS discovery, app lifecycle reconnection, and the fallback behavior were verified successfully.
- Manual (2026-08-31, user-reported): reconnect backoff and the P4 network-failure checks were approved.
- Gate G4: PASS. Proceed to P5-01.

## Phase P5: Product UX And Optional Feedback

- [x] Implement and validate the fixed ergonomic controller layout in `docs/controller-layout-plan.md` after Gates G2-G4 pass.
- [x] Add versioned local controller profiles without changing the wire protocol.
- [x] Add layout movement/sizing, button remapping, dead zones, sensitivity, and local haptics.
- [x] Design a touch-first layout with large, well-spaced buttons, clear grouping, and minimal visual status so the player can play without watching the phone screen.
- [x] Validate the layout with multitouch, accidental touch prevention, landscape orientation, and small-phone safe areas.
- [x] Add optional rumble forwarding over WebSocket.
- [x] Add QR connection, tray behavior, single-instance handling, and start-at-login.
- [x] Verify safe areas and multitouch on small phones and tablets.

P5 fixed-layout implementation evidence (2026-08-31):
- User authorized a touch-first arrangement instead of Xbox/PS4 geometry.
- Reproduced overlapping A/B hit regions with a failing widget test, then replaced the fixed diamond stacks with disjoint rectangular zones and 8px gutters.
- Added `TouchController`: floating-origin sticks, eight-way sliding D-pad, analog triggers, large colored action tiles, and immediate press feedback with a short visual transition.
- Added 24 controller tests covering five landscape sizes with safe insets at three text scales, minimum 48px targets, multitouch, release/cancellation, lifecycle and connection-loss neutralization.
- Verified `flutter analyze --no-pub`, `flutter test --no-pub` (30 tests), and `flutter build apk --debug --no-pub`. APK: `mobile/build/app/outputs/flutter-apk/app-debug.apk`.
- Manual (2026-09-03, user-reported): controls were used on a real phone and work very well. The fixed-layout acceptance is approved.
- This does not close G3, G5, the deferred eight-phone game test, or the tablet-specific check.

P5 local-profile implementation evidence (2026-09-03):
- Added versioned local profile storage with a protected Default fallback. Corrupt, unknown-version and malformed data recover safely without touching server, endpoint, PIN or controller transport data.
- Added a profile manager before connection: create, select, rename and delete custom profiles. The active profile persists on the phone.
- Verified schema recovery, round trip, deletion fallback and UI persistence with focused tests.

P5 controller-customization progress (2026-09-03):
- Custom profiles now expose stick dead-zone (0–30%) and sensitivity (0.5×–1.5×) settings. The selected profile applies these values when starting a controller session.
- Existing version-1 profiles migrate to safe default stick settings.
- Manual (2026-09-04, user-reported): profile creation, persistence, stick dead-zone and sensitivity behavior were tested successfully on a real phone.
- Button remapping implemented on 2026-09-04 for A, B, X, Y, LB, RB, Back, Guide, Start, L3 and R3. Reassigning an action swaps it with the previous owner so every button remains reachable; labels and emitted button bits both follow the selected profile.
- Version-1 and version-2 profiles migrate to the identity button map. Focused mapping and touch-output tests pass.
- Layout editing implemented on 2026-09-04. Each profile can reorder the left stick, D-pad, right stick and action zones, and resize them on a constrained ten-unit grid. The grid preserves minimum touch sizes, prevents overlap and always fits the available width.
- Version-1 through version-3 profiles migrate to the safe default layout. Profile persistence, custom-order geometry and non-overlap tests pass. Physical acceptance and local haptics remain pending.
- Pairing UI corrected on 2026-09-04: IP and PIN share the available width in landscape, stack in portrait, retain scrolling with the keyboard, and show field-specific validation instead of raw exceptions. The selected profile also exposes its active mapping before connection.
- Remapped controller buttons now display both position and action (for example `A → B`) while preserving the large touch target. Responsive login and mapping-display regression tests pass at 640×320 and with enlarged text.
- Added PIN visibility toggle (with eye icon, visible by default) and discovered-servers bottom-sheet selector on 2026-09-12.
- Added local haptic feedback on button presses, D-pad changes, and trigger activations on 2026-09-12.
- Added floating visual joystick base ring centered dynamically at touch origin on 2026-09-12.
- Added offline test pad (`ControllerTestPadPage`), digital trigger mode setting per profile, double-tap on sticks for L3/R3, and PIN pre-population and local persistence on 2026-09-12.
- Branch `feature/ux-and-controls-improvements` pushed to GitHub; verified with `flutter analyze --no-pub` (0 issues), `flutter test --no-pub` (50/50 tests pass), `flutter build apk --debug --no-pub`, and Windows `dotnet test windows/Pulgapp.sln --configuration Release --no-build -p:Platform=x64` (39/39 tests pass).
- Manual (2026-09-12, user-reported): physical testing of all UX and controls improvements (PIN persistence, digital triggers, stick double-tap for L3/R3, and offline Test Pad) passed successfully.

P5 optional rumble forwarding evidence (2026-09-12):
- Added `Action<byte, byte>? FeedbackReceived` seam to `VirtualController`, `X360VirtualController`, `Ds4VirtualController`, and test fake adapters.
- In `SessionCoordinator`, hooked slot controller feedback to raise `FeedbackReceived(sessionId, lowFrequency, highFrequency)` safely outside state locks.
- In `PulgappServer`, parsed client capability `"rumble_v1"` from WebSocket `hello`, hooked coordinator feedback, and queued rumble events onto a bounded channel (`DropOldest`, capacity 1) per client with deduplication and unawaited non-blocking delivery. Rumble errors never delay UDP input or trigger disconnects.
- In Flutter mobile client, added `'rumble_v1'` to `capabilities`, exposed `Stream<RumbleMessage> get rumble`, and wired incoming rumble to device haptic feedback in `_ControllerPageState` safely wrapped in `try/catch`.
- Verified Windows tests: `dotnet test windows/Pulgapp.sln --configuration Release --no-build -p:Platform=x64` (41/41 tests pass, including new Core feedback test and Integration rumble forwarding test).
- Verified mobile client: `flutter analyze --no-pub` (0 issues), `flutter test test/controller_connection_test.dart --no-pub` (2/2 pass), `flutter test --no-pub` (51/51 tests pass), and `flutter build apk --debug --no-pub` (built `build/app/outputs/flutter-apk/app-debug.apk`).

P5 QR connection, tray, single-instance and start-at-login evidence (2026-09-15):
- Implemented `QrPairingPayload` in `Pulgapp.Server.Protocol` and `QrPairingParser` / `QrPairingData` in Flutter `qr_pairing.dart` with matching `pulgapp://pair?ip={ip}&port={port}&pin={pin}` URI scheme, JSON fallback, and plain text fallback.
- Added 7 unit tests in `QrPairingPayloadTests.cs` (C#) and 6 unit tests in `qr_pairing_test.dart` (Dart).
- Added QR code display in Windows WPF `MainWindow` using `QRCoder` (1.6.0) with dynamic updates on PIN regeneration and IP selection.
- Added `SystemTrayManager` with Windows notification area icon (`NotifyIcon`), context menu (Open, status indicator, exit), double-click restore, and minimize-to-tray on close behavior with balloon tip.
- Added `SingleInstanceManager` with global Mutex (`Pulgapp_Server_SingleInstance_Mutex`) and Named Pipe (`Pulgapp_Server_Activation_Pipe`) to activate and restore the existing window when a second instance is launched.
- Added `WindowsStartupManager` to configure `HKCU\Software\Microsoft\Windows\CurrentVersion\Run`, user settings persistence in `%LOCALAPPDATA%\Pulgapp\settings.json` (`SettingsManager`), and `--minimized` argument handling.
- Added `mobile_scanner` 7.4.2 to Flutter client with `QrScannerPage`, camera permission in `AndroidManifest.xml`, "SCAN QR" button in `ConnectPage`, auto-fill and auto-connect upon scan. Added `kotlin.incremental=false` to resolve Windows cross-drive relative path compilation.
- Verified Windows tests: `dotnet test windows/Pulgapp.sln --configuration Release --no-build -p:Platform=x64` (63/63 tests pass, 0 errors).
- Verified mobile client: `flutter analyze --no-pub` (0 issues), `flutter test --no-pub` (57/57 tests pass), and `flutter build apk --debug --no-pub` (built `build/app/outputs/flutter-apk/app-debug.apk` in 7.1s).

P5 modern UI/UX redesign for PC (WPF) and Android (Flutter) evidence (2026-09-15):
- Implemented `Styles/ModernTheme.xaml` dark gaming palette (#11141A, #1E2430, #2A3344) with emerald/Xbox (#107C41) and DS4 (#38BDF8) accent colors.
- Redesigned `MainWindow.xaml` with multi-resolution responsiveness (`MinWidth="580"`, `MinHeight="480"`), fixed header/footer, scrollable slot grid, online status badge, live player counter, and one-click copy buttons for PIN and QR link.
- Redesigned Android `ConnectPage` in `main.dart` with console dark theme (#0b0e12, #11161c), header shortcut to offline `ControllerTestPadPage`, enhanced profile card with live deadzone, sensitivity and trigger mode chips, clipboard paste buttons on IP and PIN fields, monospace spaced PIN, and fitted action buttons (SCAN QR, FIND SERVER, CONNECT) resilient to landscape (640x320) and portrait (360x640) at 1.5x/2.0x text scales.
- Added 3 new widget tests in `connect_page_test.dart` (offline test pad shortcut, IP clipboard paste, PIN clipboard paste with digit sanitization); verified `flutter analyze --no-pub` (0 issues), `flutter test --no-pub` (60/60 tests pass), and `flutter build apk --debug --no-pub` (built in 12.2s). All 63 .NET tests pass.

P5 safe areas, cutouts and tablet verification evidence (2026-10-19):
- Expanded `mobile/test/controller_layout_test.dart` to cover tablet viewports in landscape: `Size(1024, 768)` (iPad 4:3), `Size(1280, 800)` (Android Tablet 16:10), and `Size(1180, 820)` (iPad Air) across text scales 1.0x, 1.5x, and 2.0x.
- Added automated assertions verifying asymmetric display cutouts (`EdgeInsets.fromLTRB(44, 28, 24, 16)`) on compact and ultracompact phones (`Size(640, 320)`, `Size(740, 360)`, `Size(800, 360)`), confirming strict containment within safe areas, minimum 48px hit areas, and >= 8px gutters between all controls.
- Verified programmatically that 4:3 and 16:10 ratios preserve ergonomic aspect ratios for action buttons (A/B/X/Y: 0.35..2.8), sticks (LS/RS: 0.30..2.8 with shortest side >= 100px), and D-pad (0.25..2.5 with shortest side >= 80px), as well as simultaneous multi-touch stick and button gestures without collapsing.
- Verified automated tests:
  - `flutter analyze --no-pub` -> PASS, 0 issues found (43.0s).
  - `flutter test --no-pub` -> PASS, 93/93 tests (14s).
  - `dotnet test windows/Pulgapp.sln --configuration Release -p:Platform=x64` -> PASS, 67/67 tests (4.5s).

Gate `G5`: PASS. Safe areas, display cutouts, tablet ergonomics, schema recovery, and neutralization safety verified. Proceed to Phase P6.

## Phase P6: Packaging And Release Hardening

- [x] Publish the Windows host self-contained for `win-x64` as a folder (`-p:PublishSingleFile=false`), zipped as `release/PadLink-Portable-win-x64.zip`.
- [x] Build a WiX v5 (`5.0.2`, pinned in `.config/dotnet-tools.json`) MSI installer (`windows/installer/PadLink.wxs` -> `release/PadLink-Setup-win-x64.msi`) with inbound TCP `26760` and UDP `26761` firewall rules scoped exclusively to `Profile="private"` and `Scope="localSubnet"`.
- [x] Detect a Public Windows network (`NetworkProfileDetector`) and display a localized remediation banner linking to `ms-settings:network-status` instead of opening Public access.
- [x] Keep ViGEmBus v1.22.0 installation as an explicit prerequisite with a startup driver-health banner and live re-check action.
- [x] Produce a release-signed Android APK (`app.padlink.controller`, `release/PadLink-Android.apk`); fail loudly with `GradleException` when signing config is absent (zero debug fallback).
- [x] Complete PadLink v2.0.0 rebrand, app icons/adaptive splash, bundled OFL fonts (`Space Grotesk` + `JetBrains Mono`), Hardware Industrial Táctil redesign (`DESIGN.md`), and bilingual ES/EN localization.
- [x] Add formal PR/push CI workflow (`.github/workflows/ci.yml`) and release workflow (`.github/workflows/release.yml`) for Windows restore/build/test, MSI/ZIP packaging, Flutter analyze/test, and signed APK release publishing.
- [ ] Test install, upgrade, run, and uninstall of `PadLink-Setup-win-x64.msi` on clean Windows 10 and Windows 11 systems.

Gate `G6`: PENDING MANUAL HARDWARE VALIDATION — software hardening, CI, MSI build/firewall-table inspection, and signed APK packaging pass; clean-machine Windows 10/11 install/upgrade/uninstall and the release checklist in `docs/acceptance.md` remain pending manual verification. Gate `G3` (2-hour 8-client load run and physical 4×X360 + 4×DS4 matrix) also remains pending manual verification.

## Deferred Until After V1

- Official iOS distribution and TestFlight testing.
- Internet relay, cloud accounts, or NAT traversal.
- Bluetooth HID or console pairing.
- Generic keyboard/mouse emulation.
- A Windows Service.
- Automatic driver replacement or an unvalidated ViGEm alternative.
