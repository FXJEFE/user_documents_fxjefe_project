#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""FXJEFE sub-model registry + OG write guard.
Never allows writes into models/og_early_2025/.
"""
from __future__ import annotations
import hashlib
import json
import sqlite3
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Dict, Optional

OG_PATH_FRAGMENT = "og_early_2025"

def project_root() -> Path:
    return Path(__file__).resolve().parent.parent

def db_path() -> Path:
    p = project_root() / "data" / "db" / "submodels.sqlite"
    p.parent.mkdir(parents=True, exist_ok=True)
    return p

def init_db(conn: sqlite3.Connection) -> None:
    conn.execute("""
    CREATE TABLE IF NOT EXISTS submodels (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        created_at TEXT NOT NULL,
        tuner TEXT NOT NULL,
        model_type TEXT NOT NULL,
        parent_og_hash TEXT,
        feature_contract_hash TEXT,
        params_json TEXT,
        metrics_json TEXT,
        artifact_path TEXT,
        status TEXT DEFAULT 'experiment',
        notes TEXT
    )
    """)
    conn.commit()

def get_conn() -> sqlite3.Connection:
    conn = sqlite3.connect(str(db_path()))
    init_db(conn)
    return conn

def is_og_path(path: Path) -> bool:
    return OG_PATH_FRAGMENT in path.as_posix()

def refuse_og_write(path: Path) -> None:
    if is_og_path(path):
        raise PermissionError(f"Refusing write into OG tree: {path}")

def sha256_file(path: Path) -> Optional[str]:
    if not path.is_file():
        return None
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()

def register_submodel(
    tuner: str,
    model_type: str,
    artifact_path: Path,
    params: Dict[str, Any],
    metrics: Dict[str, Any],
    parent_og_hash: Optional[str] = None,
    feature_contract_hash: Optional[str] = None,
    notes: str = "",
) -> int:
    refuse_og_write(artifact_path)
    artifact_path.parent.mkdir(parents=True, exist_ok=True)
    conn = get_conn()
    cur = conn.execute(
        """
        INSERT INTO submodels
        (created_at, tuner, model_type, parent_og_hash, feature_contract_hash,
         params_json, metrics_json, artifact_path, notes)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        (
            datetime.now(timezone.utc).isoformat(),
            tuner,
            model_type,
            parent_og_hash,
            feature_contract_hash,
            json.dumps(params, default=str),
            json.dumps(metrics, default=str),
            str(artifact_path),
            notes,
        ),
    )
    conn.commit()
    return int(cur.lastrowid)

def list_submodels(limit: int = 50) -> list:
    conn = get_conn()
    rows = conn.execute(
        "SELECT id, created_at, tuner, model_type, status, artifact_path FROM submodels ORDER BY id DESC LIMIT ?",
        (limit,),
    ).fetchall()
    return [dict(zip(["id", "created_at", "tuner", "model_type", "status", "artifact_path"], r)) for r in rows]
