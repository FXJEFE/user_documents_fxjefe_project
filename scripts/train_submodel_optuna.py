#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Optuna sub-model trainer. Writes ONLY under models/submodels/. Never touches OG."""
from __future__ import annotations
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
from runtime.submodel_registry import register_submodel, refuse_og_write, project_root

def main():
    try:
        import optuna
        import xgboost as xgb
        from sklearn.datasets import make_classification
        from sklearn.model_selection import train_test_split
        from sklearn.metrics import accuracy_score
    except ImportError as e:
        print("Missing dependency:", e)
        print("pip install optuna xgboost scikit-learn")
        return 1

    out_dir = project_root() / "models" / "submodels" / "optuna"
    refuse_og_write(out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    X, y = make_classification(n_samples=800, n_features=17, n_informative=8, random_state=42)
    Xtr, Xte, ytr, yte = train_test_split(X, y, test_size=0.2, random_state=42)

    def objective(trial):
        params = {
            "max_depth": trial.suggest_int("max_depth", 3, 8),
            "learning_rate": trial.suggest_float("learning_rate", 1e-3, 0.2, log=True),
            "subsample": trial.suggest_float("subsample", 0.6, 1.0),
            "colsample_bytree": trial.suggest_float("colsample_bytree", 0.6, 1.0),
            "n_estimators": 200,
            "random_state": 42,
            "verbosity": 0,
        }
        model = xgb.XGBClassifier(**params)
        model.fit(Xtr, ytr)
        pred = model.predict(Xte)
        return accuracy_score(yte, pred)

    study = optuna.create_study(direction="maximize", sampler=optuna.samplers.TPESampler(seed=42))
    study.optimize(objective, n_trials=15, show_progress_bar=False)

    best = study.best_params
    model = xgb.XGBClassifier(**best, n_estimators=200, random_state=42, verbosity=0)
    model.fit(Xtr, ytr)
    artifact = out_dir / f"xgb_optuna_{study.best_trial.number}.json"
    refuse_og_write(artifact)
    model.save_model(str(artifact))

    metrics = {"best_value": study.best_value, "n_trials": len(study.trials)}
    sid = register_submodel(
        tuner="optuna",
        model_type="xgboost",
        artifact_path=artifact,
        params=best,
        metrics=metrics,
        notes="demo synthetic data; replace with aligned FXJEFE features",
    )
    print(json.dumps({"submodel_id": sid, "artifact": str(artifact), "best": best, "metrics": metrics}, indent=2))
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
