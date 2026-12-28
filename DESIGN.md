# PadLink v2.0.0 — Design System (`DESIGN.md`)

**Aesthetic**: *Hardware Industrial Táctil* (Anti-Slop) — warm machined graphite, recessed instrument wells, hairline bezels, and a single signal-amber accent inspired by precision handhelds and broadcast consoles. Zero cold navy/slate (`#111827`, `#09090b`), zero violet/indigo gradients, zero emojis in chrome.

**Version**: `2.0.0` (`versionCode` `200`, `2.0.0+200`)  
**Rename boundary**: User-facing copy, QR URI `padlink://pair?...` (legacy `pulgapp://` accepted), and mDNS `_padlink._tcp`. Internal `.sln`/`.csproj` names, `Pulgapp.Server.*` namespaces, and UDP v1 wire magic `PULG` remain untouched.

## 1. Color Tokens (OKLCH + Hex)

| Token | Hex | OKLCH | Role |
| :--- | :--- | :--- | :--- |
| `bg-recessed` | `#0C0C0B` | `0.145 0.003 80` | Input wells, slot bays, QR tray frame |
| `bg-base` | `#111110` | `0.175 0.004 80` | Window / screen canvas, Android splash |
| `bg-surface` | `#181715` | `0.205 0.005 80` | Panels, control housings, icon plate |
| `bg-elevated` | `#22201D` | `0.245 0.007 78` | Cards, keycaps, hover planes, modals |
| `border-subtle` | `#312E29` | `0.303 0.009 78` | Hairline dividers and module bezels |
| `border-strong` | `#45413A` | `0.379 0.012 78` | Active keycap edges, focus outlines |
| `text-primary` | `#F2EFE9` | `0.952 0.009 85` | Primary labels, bone icon mark |
| `text-secondary` | `#A6A095` | `0.706 0.015 80` | Supporting copy, slot metadata |
| `text-muted` | `#6F6A61` | `0.526 0.013 80` | Disabled states, captions, inactive LEDs |
| `accent` | `#F47B20` | `0.713 0.177 50` | Single dominant action: Signal Amber |
| `accent-hover` | `#FF923F` | `0.768 0.165 52` | Primary hover / active highlight |
| `accent-pressed` | `#D66612` | `0.640 0.165 48` | Tactile detent press state |
| `accent-soft` | `#2A1D12` | `0.248 0.036 52` | Selected pill tint, QR badge backdrop |

**Semantic Micro-LEDs** (indicators and compact pills only, never full backgrounds):

| Token | Hex | OKLCH | Meaning |
| :--- | :--- | :--- | :--- |
| `led-x360` | `#34C77B` | `0.735 0.155 152` | Online / X360 slot (1–4) |
| `led-ds4` | `#3B82F6` | `0.623 0.188 260` | DS4 slot (5–8) |
| `led-danger` | `#E5484D` | `0.616 0.194 22` | Error / public network / disconnected |
| `led-warning` | `#EAB308` | `0.805 0.166 86` | Lease grace (15 s) / degraded health |

## 2. Typography (SIL OFL, bundled locally)

- **UI / Display**: **Space Grotesk** — static TTF weights `400 Regular`, `500 Medium`, `600 SemiBold`, `700 Bold`.
- **Telemetry / Codes / PIN / IP / Slots**: **JetBrains Mono** — static TTF weights `400 Regular`, `500 Medium`, `600 SemiBold` (`tabular-nums` / monospace).
- Bundled in `mobile/assets/fonts/` and `windows/src/Pulgapp.Server.App/Resources/Fonts/` with `OFL.txt` notices. Zero CDN runtime fetches.

## 3. Brand Mark & Icon Spec

- **Master**: `assets/brand/padlink-icon.svg` (`viewBox="0 0 108 108"`).
- **Composition**: Precision geometric **Hardware D-pad** (`#F2EFE9`) with recessed `#181715` pivot well + **Signal Amber (`#F47B20`)** core dot and two concentric `90°` wireless link arcs seated in the upper-right elbow, kept inside the Android 66 dp adaptive safe circle (`r ≤ 33` around `54,54`).
- **Plate**: Rounded machined graphite square `#181715` with `#312E29` bezel (`rx="24"`).
- **Windows ICOs**: `PadLink.ico` (16–256 px), `PadLinkTrayOnline.ico` (16–48 px, `#34C77B` corner LED), `PadLinkTrayOffline.ico` (16–48 px, muted graphite `#6F6A61`).
- **Android**: Adaptive foreground + monochrome (themed icon) + `#181715` background + `#111110` dark splash + 48–192 px mipmap fallbacks.

## 4. Motion & Intensity Tier

- **Tier**: **N1 Refinado** (crisp hardware detent — no ambient bouncing, no glass blur spam).
- **Timings**: Micro press/hover `100–140 ms` ease-out; panel/state transitions `180–240 ms`; LED status pulse optional low-frequency only when waiting for pairing. Respect `prefers-reduced-motion` / OS animations.

## 5. Element Signature

- Flat beveled planes (`1 px` `#312E29` border, subtle recessed wells `#0C0C0B` for numeric readouts, PINs, IPv4, QR frames, and the 8-slot hardware rack).
- One corner radius ladder: `4 px` micro badges, `8 px` keycaps/inputs, `12 px` panels, `24 px` icon plate (or `999 px` micro-LED dots only).
- Consistent `6 px` / `8 px` micro-LED dot paired with monospace slot ID (`S01`–`S08`) and explicit controller type (`X360` / `DS4`).

## 6. Anti-Slop Guardrails

- No neon glows, purple/indigo/blue hero gradients, or fake glassmorphism blur cards.
- No emojis in UI chrome, tray tooltips, buttons, or headers — vector/geometric icons only.
- One dominant accent (`#F47B20`). Reserve `#34C77B`, `#3B82F6`, `#E5484D`, `#EAB308` strictly for semantic status LEDs and compact badges.
- Never log PINs, UDP tokens, or resume tokens in UI logs, diagnostics, or telemetry.
