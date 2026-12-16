# SARG Backend

Independent control-plane for SARG Desktop. This service owns the SARG Economy ledger, catalog, manual top-up requests and owner pricing configuration. It does **not** replace Telegram's MTProto servers or claim that SARG Stars are Telegram Stars.

## Principles
- No Docker requirement. Run directly with Python 3.11+ and SQLite for a single-instance deployment.
- PostgreSQL can be introduced for multi-instance production; SQLite is the default bootstrap.
- All money-like values are integer minor units (for example IRR); no floating point.
- Wallet changes are append-only ledger entries and must be idempotent.
- Bot-based manual payment is represented as a pending order; an authenticated owner/admin must verify the receipt outside this API before approval.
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

The API intentionally binds to localhost by default. Put Nginx/Caddy in front and enable HTTPS. Configure SARG_ADMIN_TOKEN and SARG_BOT_WEBHOOK_SECRET before exposing any endpoint.

## API
- `GET /healthz`
- `GET /v1/economy/config`
- `GET /v1/gifts`
- `GET /v1/wallet/{user_id}` (requires X-SARG-Client-Token)
- `POST /v1/topups` (requires X-SARG-Client-Token)
- `GET /v1/admin/topups?status=pending` (requires X-SARG-Admin-Token)
- `POST /v1/admin/topups/{id}/approve` (requires X-SARG-Admin-Token)
- `POST /v1/admin/economy/config` (requires X-SARG-Admin-Token)

Client authentication here is a deployment integration point: issue short-lived per-user credentials from your trusted SARG identity service. Do not accept an arbitrary user_id supplied by an unauthenticated desktop client in production.
