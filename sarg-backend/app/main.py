import os
import secrets
import uuid
from typing import Optional
from fastapi import FastAPI, Header, HTTPException, Depends
from pydantic import BaseModel, Field
from .db import init_db, connect, transaction

app = FastAPI(title="SARG Economy API", version="0.1.1", docs_url="/docs")

@app.on_event("startup")
def startup():
    init_db()

def require_admin(token: Optional[str] = Header(default=None, alias="X-SARG-Admin-Token")):
    expected = os.getenv("SARG_ADMIN_TOKEN", "")
    if not expected or not token or not secrets.compare_digest(token, expected):
        raise HTTPException(401, "admin authentication required")

def require_client(token: Optional[str] = Header(default=None, alias="X-SARG-Client-Token")):
    # Bootstrap-only shared secret. Replace with short-lived per-user credentials
    # issued by the trusted SARG identity service before public production use.
    expected = os.getenv("SARG_CLIENT_TOKEN", "")
    if not expected or not token or not secrets.compare_digest(token, expected):
        raise HTTPException(401, "client authentication required")

class TopupCreate(BaseModel):
    # The current shared-token prototype trusts this user_id. Do not expose publicly
    # until identity middleware binds user_id to the authenticated subject.
    user_id: str = Field(min_length=1, max_length=128)
    amount_minor: int = Field(gt=0, le=10**12)
    receipt_ref: str = Field(min_length=5, max_length=2048)

class EconomyUpdate(BaseModel):
    currency: str = Field(min_length=3, max_length=8)
    star_price_minor: int = Field(gt=0, le=10**9)
    min_topup_minor: int = Field(ge=0, le=10**12)

class Review(BaseModel):
    decision: str = Field(pattern="^(approve|reject)$")
    reviewer: str = Field(min_length=1, max_length=128)

@app.get("/healthz")
def health():
    return {"ok": True, "service": "sarg-economy", "version": "0.1.1"}

@app.get("/v1/economy/config")
def economy_config():
    with connect() as conn:
        row = conn.execute("SELECT currency,star_price_minor,min_topup_minor,updated_at FROM economy_config WHERE id=1").fetchone()
        return dict(row)

@app.get("/v1/gifts")
def gifts():
    with connect() as conn:
        rows = conn.execute("SELECT id,title,description,price_stars,rarity FROM gifts WHERE enabled=1 ORDER BY price_stars").fetchall()
        return {"items": [dict(row) for row in rows]}

@app.get("/v1/wallet/{user_id}")
def wallet(user_id: str, _: str = Depends(require_client)):
    with connect() as conn:
        row = conn.execute("SELECT COALESCE(SUM(delta_stars),0) AS balance FROM ledger WHERE user_id=?", (user_id,)).fetchone()
        entries = conn.execute("SELECT delta_stars,reason,reference_id,created_at FROM ledger WHERE user_id=? ORDER BY id DESC LIMIT 50", (user_id,)).fetchall()
        return {"user_id": user_id, "balance_stars": row["balance"], "entries": [dict(x) for x in entries]}

@app.post("/v1/topups", status_code=201)
def create_topup(data: TopupCreate, _: str = Depends(require_client)):
    with transaction() as conn:
        config = conn.execute("SELECT * FROM economy_config WHERE id=1").fetchone()
        if data.amount_minor < config["min_topup_minor"]:
            raise HTTPException(422, "amount below configured minimum")
        stars = data.amount_minor // config["star_price_minor"]
        if stars < 1:
            raise HTTPException(422, "amount is insufficient for one star")
        topup_id = str(uuid.uuid4())
        conn.execute("INSERT INTO topups(id,user_id,amount_minor,stars,receipt_ref) VALUES(?,?,?,?,?)",
                     (topup_id,data.user_id,data.amount_minor,stars,data.receipt_ref))
        return {"id": topup_id, "status": "pending", "amount_minor": data.amount_minor,
                "currency": config["currency"], "stars_requested": stars,
                "message": "Top-up is pending manual verification. No wallet credit is issued yet."}

@app.get("/v1/admin/topups")
def pending_topups(status: str = "pending", _: None = Depends(require_admin)):
    if status not in ("pending","approved","rejected"):
        raise HTTPException(422, "invalid status")
    with connect() as conn:
        rows = conn.execute("SELECT * FROM topups WHERE status=? ORDER BY created_at", (status,)).fetchall()
        return {"items": [dict(row) for row in rows]}

@app.post("/v1/admin/topups/{topup_id}/review")
def review_topup(topup_id: str, data: Review, _: None = Depends(require_admin)):
    with transaction() as conn:
        row = conn.execute("SELECT * FROM topups WHERE id=?", (topup_id,)).fetchone()
        if row is None:
            raise HTTPException(404, "top-up not found")
        if row["status"] != "pending":
            raise HTTPException(409, "top-up already reviewed")
        new_status = "approved" if data.decision == "approve" else "rejected"
        conn.execute("UPDATE topups SET status=?,reviewed_at=CURRENT_TIMESTAMP,reviewed_by=? WHERE id=?",
                     (new_status,data.reviewer,topup_id))
        if new_status == "approved":
            conn.execute("INSERT INTO ledger(user_id,delta_stars,reason,reference_id) VALUES(?,?,?,?)",
                         (row["user_id"],row["stars"],"manual_topup",f"topup:{topup_id}"))
        return {"id": topup_id, "status": new_status, "credited_stars": row["stars"] if new_status == "approved" else 0}

@app.post("/v1/admin/economy/config")
def update_config(data: EconomyUpdate, _: None = Depends(require_admin)):
    with transaction() as conn:
        conn.execute("""UPDATE economy_config SET currency=?,star_price_minor=?,min_topup_minor=?,
                     updated_at=CURRENT_TIMESTAMP WHERE id=1""",
                     (data.currency.upper(),data.star_price_minor,data.min_topup_minor))
    return {"ok": True, "config": data.model_dump()}
