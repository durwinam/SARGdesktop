import os
import sqlite3
from pathlib import Path
from contextlib import contextmanager

DB_PATH = os.getenv("SARG_DATABASE_PATH", "./data/sarg.sqlite3")

SCHEMA = """
PRAGMA journal_mode=WAL;
PRAGMA foreign_keys=ON;
CREATE TABLE IF NOT EXISTS economy_config (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  currency TEXT NOT NULL,
  star_price_minor INTEGER NOT NULL CHECK (star_price_minor > 0),
  min_topup_minor INTEGER NOT NULL CHECK (min_topup_minor >= 0),
  updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE IF NOT EXISTS gifts (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  price_stars INTEGER NOT NULL CHECK(price_stars > 0),
  enabled INTEGER NOT NULL DEFAULT 1 CHECK(enabled IN (0,1)),
  rarity TEXT NOT NULL DEFAULT 'common'
);
CREATE TABLE IF NOT EXISTS topups (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  amount_minor INTEGER NOT NULL CHECK(amount_minor > 0),
  stars INTEGER NOT NULL CHECK(stars > 0),
  receipt_ref TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','approved','rejected')),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  reviewed_at TEXT,
  reviewed_by TEXT
);
CREATE TABLE IF NOT EXISTS ledger (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id TEXT NOT NULL,
  delta_stars INTEGER NOT NULL CHECK(delta_stars != 0),
  reason TEXT NOT NULL,
  reference_id TEXT NOT NULL UNIQUE,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX IF NOT EXISTS ledger_user_idx ON ledger(user_id,id);
CREATE INDEX IF NOT EXISTS topups_status_idx ON topups(status,created_at);
"""

def connect():
    Path(DB_PATH).expanduser().resolve().parent.mkdir(parents=True, exist_ok=True)
    conn = sqlite3.connect(DB_PATH, timeout=30)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA foreign_keys=ON")
    return conn

def init_db():
    currency = os.getenv("SARG_DEFAULT_CURRENCY", "IRR").upper()
    price = int(os.getenv("SARG_DEFAULT_STAR_PRICE_MINOR", "1000"))
    minimum = int(os.getenv("SARG_DEFAULT_MIN_TOPUP", "10000"))
    if not currency or price <= 0 or minimum < 0:
        raise ValueError("Invalid SARG economy defaults in environment")
    with connect() as conn:
        conn.executescript(SCHEMA)
        conn.execute(
            """INSERT OR IGNORE INTO economy_config
               (id,currency,star_price_minor,min_topup_minor) VALUES(1,?,?,?)""",
            (currency, price, minimum),
        )

@contextmanager
def transaction():
    conn = connect()
    try:
        conn.execute("BEGIN IMMEDIATE")
        yield conn
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()
