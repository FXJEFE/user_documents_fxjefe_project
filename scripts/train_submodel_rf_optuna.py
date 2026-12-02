#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Optuna Random Forest sub-model trainer.
Writes ONLY under models/submodels/. Never touches OG models.
"""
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
        from sklearn.ensemble import RandomForestClassifier
        from sklearn.datasets import make_classification
        from sklearn.model_selection import train_test_split
        from sklearn.metrics import accuracy_score
        import joblib
    except ImportError as e:
        print("Missing dependency:", e)
        print("pip install optuna scikit-learn joblib")
        return 1

    out_dir = project_root() / "models" / "submodels" / "optuna"
    refuse_og_write(out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    # Synthetic stand-in (replace with aligned FXJEFE features)
    X, y = make_classification(n_samples=1000, n_features=17, n_informative=8, random_state=42)
    Xtr, Xte, ytr, yte = train_test_split(X, y, test_size=0.2, random_state=42)

    def objective(trial):
        params = {
            "n_estimators": trial.suggest_int("n_estimators", 50, 300),
            "max_depth": trial.suggest_int("max_depth", 3, 20),
            "min_samples_split": trial.suggest_int("min_samples_split", 2, 20),
            "min_samples_leaf": trial.suggest_int("min_samples_leaf", 1, 10),
            "max_features": trial.suggest_categorical("max_features", ["sqrt", "log2", None]),
            "random_state": 42,
            "n_jobs": -1,
        }
        model = RandomForestClassifier(**params)
        model.fit(Xtr, ytr)
        pred = model.predict(Xte)
        return accuracy_score(yte, pred)

    study = optuna.create_study(direction="maximize", sampler=optuna.samplers.TPESampler(seed=42))
    study.optimize(objective, n_trials=20, show_progress_bar=False)

    best_params = study.best_params
    model = RandomForestClassifier(**best_params, random_state=42, n_jobs=-1)
    model.fit(Xtr, ytr)

    artifact = out_dir / f"rf_optuna_{study.best_trial.number}.joblib"
    refuse_og_write(artifact)
    joblib.dump(model, artifact)

    metrics = {
        "best_value": study.best_value,
        "n_trials": len(study.trials),
    }
    sid = register_submodel(
        tuner="optuna",
        model_type="random_forest",
        artifact_path=artifact,
        params=best_params,
        metrics=metrics,
        notes="Random Forest sub-model; synthetic data demo",
    )
    print(json.dumps({
        "submodel_id": sid,
        "artifact": str(artifact),
        "best_params": best_params,
        "metrics": metrics,
    }, indent=2))
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
