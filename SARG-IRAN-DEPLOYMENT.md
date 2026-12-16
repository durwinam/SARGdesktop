# SARG deployment and economy foundation

SARG Desktop is a desktop client. The SARG Economy API is a separate control-plane service and does not replace Telegram's MTProto infrastructure.

- Docker-free deployment instructions: [deploy/iran/README.md](deploy/iran/README.md)
- Backend API and ledger: [sarg-backend/README.md](sarg-backend/README.md)
- Quick installer: `sudo bash deploy/iran/install-backend.sh`

This foundation provides configurable SARG Stars pricing, a gifts catalog, pending manual top-ups, admin review, and an append-only wallet ledger. It is not yet a production payment integration: connect a dedicated Telegram bot webhook/worker, issue authenticated user tokens from the SARG identity layer, and complete client UI integration before enabling real purchases.

SARG Stars are a separate internal balance and must not be presented as Telegram Stars or as transferable into Telegram's official balance.
