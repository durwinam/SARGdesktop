# SARG Desktop

SARG Desktop is an independent desktop client project based on the Telegram Desktop codebase and protocol. It is developed and branded separately while retaining upstream license notices and third-party attributions.

> SARG is not an official Telegram product. Telegram and related marks remain the property of their respective owners. SARG's internal wallet balance, if enabled, is **SARG Stars** and is not Telegram Stars.

## Project components
- **Desktop client:** C++ / Qt application based on Telegram Desktop.
- **SARG Economy API:** separate service for SARG Stars pricing, gift catalog, manual top-up requests and wallet ledger.
- **Iran VPS deployment:** Docker-free systemd deployment for the Economy API.
- **Linux development build:** [docs/building-linux-sarg.md](docs/building-linux-sarg.md).
- **Independent downloads and update distribution:** [distribution/README.md](distribution/README.md).

## Economy backend
See [sarg-backend/README.md](sarg-backend/README.md). The API currently provides a development foundation, not a fully integrated payment product. A trusted SARG identity/authentication service, Telegram bot webhook/worker, receipt verification process, gift purchase/debit operations, and desktop UI integration are still required before real purchases can be enabled.

SARG Stars are independent internal credits and cannot be described as transferable or equivalent to Telegram Stars.

## Deployment
- [One-command HTTP/IP quick test install](QUICK-TEST-INSTALL.md)
- [Iran VPS / Docker-free deployment](deploy/iran/README.md)
- [SARG deployment overview](SARG-IRAN-DEPLOYMENT.md)
- [Separate downloads and update infrastructure](distribution/README.md)

## Upstream and licensing
This repository is derived from Telegram Desktop. See [LICENSE](LICENSE), [LEGAL](LEGAL), and the upstream source history for the applicable GPLv3 terms, OpenSSL exception, copyright notices, and third-party licenses. Preserve required attribution and make corresponding source available as required by the license.

Upstream project: https://github.com/telegramdesktop/tdesktop
