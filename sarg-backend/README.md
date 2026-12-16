# SARG Backend

Independent control-plane for SARG Desktop. This service owns the SARG Economy ledger, catalog, manual top-up requests and owner pricing configuration. It does **not** replace Telegram's MTProto servers or claim that SARG Stars are Telegram Stars.

## Current implementation status
This is an initial development foundation, **not production-ready commerce**.

Implemented in this branch:
- Configurable SARG Star price and minimum top-up.
- Gift catalog read endpoint and catalog storage.
- Pending manual top-up requests.
- Admin review of pending top-ups.
- Append-only wallet credit on approved top-ups with a unique reference to prevent duplicate credit.
- SQLite single-instance persistence.

Not implemented yet:
- Dedicated Telegram bot webhook/worker and bot-side order flow.
- User identity integration and scoped short-lived credentials.
- Gift management CRUD, gift purchase/debit and delivery.
- Desktop client UI/API integration.
- PostgreSQL migrations, automated tests, monitoring and backup/restore.
- Payment provider verification. Receipt media/reference is not proof of payment; never automatically credit a wallet based only on client submission.

## Principles
- No Docker requirement. Run directly with Python 3.11+ and SQLite for a single-instance deployment.
- PostgreSQL is required before multi-instance production.
- Store money-like values as integer minor units, never floating point.
- Never store Telegram bot tokens in source control.

## Local / Iran VPS installation
See [deploy/iran/README.md](../deploy/iran/README.md).

## Start
```bash
cd sarg-backend
python3 -m venv .venv
. .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
uvicorn app.main:app --host 127.0.0.1 --port 8787
```

Configure unique secrets in `.env`; keep the service on localhost behind an HTTPS reverse proxy.

## API
- `GET /healthz`
- `GET /v1/economy/config`
- `GET /v1/gifts`
- `GET /v1/wallet/{user_id}` (requires X-SARG-Client-Token)
- `POST /v1/topups` (requires X-SARG-Client-Token)
- `GET /v1/admin/topups?status=pending` (requires X-SARG-Admin-Token)
- `POST /v1/admin/topups/{id}/review` (requires X-SARG-Admin-Token)
- `POST /v1/admin/economy/config` (requires X-SARG-Admin-Token)

Client authentication is a deployment integration point: issue short-lived per-user credentials from a trusted SARG identity service. The bootstrap static client token is for initial integration testing only. Do not trust an arbitrary user_id supplied by an unauthenticated desktop client in production.
