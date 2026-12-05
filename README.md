# NB Hub Mobile

<p align="center">
  <img src="docs/assets/branding/NB_Hub.svg" alt="NB Hub" width="112" height="112">
</p>

<p align="center">
  <strong>The NB Digital suite, on your phone.</strong>
</p>

<p align="center">
  <a href="LICENSE"><img alt="License: Apache 2.0" src="https://img.shields.io/badge/license-Apache%202.0-blue.svg"></a>
  <img alt="Version 1.0" src="https://img.shields.io/badge/version-1.0-informational.svg">
  <img alt="Zero telemetry" src="https://img.shields.io/badge/telemetry-none-success.svg">
</p>

<p align="center">
  <strong>English</strong> · <a href="README.es.md">Español</a>
</p>

---

NB Hub Mobile is the phone companion of [NB Hub](https://github.com/nb-digital-hq/nb-hub). It shows which NB
Digital apps you have, opens them, links to the official download page of the ones you are missing, and links your PCs
with NB Mesh: TLS 1.3 with Ed25519 identities and a six-digit code you compare on both screens, all inside your local
network. No account, no cloud, no telemetry.

| Tab | What you get |
|---|---|
| **Apps** | NB Books, NB SelfCare and NB Sound with their install state and an Open button; NB Capital, NB Vault and NB Memory listed as upcoming |
| **Connections** | Encrypted NB Mesh link with your PCs (QR or text, six-digit code and confirmation on both sides) with live status; NB Cloud token and status |
| **Settings** | 100 suite themes, language (system, Spanish, English, Portuguese), privacy and about |

## Screenshots and video

[![NB Hub Mobile V1](docs/assets/screenshots/demo-poster.webp)](docs/assets/video/nb-hub-mobile-demo.mp4)

*A visual tour of V1 with Nate’s fictional profile and a simulated NB Mesh pairing.*

| Apps | Connections | Settings |
|---|---|---|
| ![Apps: the suite with install state and Open](docs/assets/screenshots/apps.webp) | ![Connections: linked computers with live status and NB Cloud](docs/assets/screenshots/connections.webp) | ![Settings: appearance, connections and privacy](docs/assets/screenshots/settings.webp) |

| Profile | Themes | NB Cloud |
|---|---|---|
| ![Profile: the name shown across the suite](docs/assets/screenshots/profile.webp) | ![The suite themes, grouped by app](docs/assets/screenshots/themes.webp) | ![NB Cloud token and status](docs/assets/screenshots/cloud.webp) |

| Link a computer |
|---|
| ![The six-digit code to compare with NB Hub on the computer](docs/assets/screenshots/link.webp) |

Rendered from the app itself with a synthetic profile; no personal data.

Android is tested (API 24+). The iOS build is untested on a real device and unsigned.

```bash
just setup && just verify && just apk
```

Documentation (Spanish) starts at [docs/README.md](docs/README.md). Licensed under the
[Apache License 2.0](LICENSE).
