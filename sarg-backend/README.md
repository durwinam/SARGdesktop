# SARG Backend

Independent control-plane for SARG Desktop. This service owns SARG Economy configuration, gift catalog, manual top-up requests and wallet ledger. It does not replace Telegram MTProto infrastructure or represent SARG Stars as Telegram Stars.

## Status: prototype foundation
Implemented: configurable Star price/minimum top-up, gift catalog read model/storage, pending manual top-ups, admin review, duplicate-protected append-only wallet credit, SQLite persistence.

Not yet implemented: Telegram bot webhook/worker, per-user identity tokens, gift CRUD and purchase/debit/delivery, desktop UI integration, PostgreSQL migrations, tests, production receipt verification, monitoring and backup/restore. Do not use for real payments until those items are completed and independently tested.

The bootstrap client token is shared and the prototype accepts a user_id in request data. This is intentionally a development-only integration seam, not production authentication. Before public deployment, replace it with middleware that derives the user subject from a signed, short-lived credential and ignores client-supplied identity.

## Run
```bash
cd sarg-backend
python3 -m venv .venv
. .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
uvicorn app.main:app --host 127.0.0.1 --port 8787
```

Configure unique secrets. Never commit `.env` or bot tokens.

## Endpoints
- `GET /healthz`
- `GET /v1/economy/config`
- `GET /v1/gifts`
- `GET /v1/wallet/{user_id}` (prototype shared client token)
- `POST /v1/topups` (prototype shared client token)
- `GET /v1/admin/topups?status=pending` (admin token)
- `POST /v1/admin/topups/{id}/review` (admin token)
- `POST /v1/admin/economy/config` (admin token)

See [Iran deployment](../deploy/iran/README.md).