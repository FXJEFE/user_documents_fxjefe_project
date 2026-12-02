#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Optuna LightGBM sub-model trainer.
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
        import lightgbm as lgb
        from sklearn.datasets import make_classification
        from sklearn.model_selection import train_test_split
        from sklearn.metrics import accuracy_score
    except ImportError as e:
        print("Missing dependency:", e)
        print("pip install optuna lightgbm scikit-learn")
        return 1

    out_dir = project_root() / "models" / "submodels" / "optuna"
    refuse_og_write(out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    X, y = make_classification(n_samples=1000, n_features=17, n_informative=8, random_state=42)
    Xtr, Xte, ytr, yte = train_test_split(X, y, test_size=0.2, random_state=42)

    def objective(trial):
        params = {
            "objective": "binary",
            "metric": "binary_logloss",
            "verbosity": -1,
            "boosting_type": "gbdt",
            "num_leaves": trial.suggest_int("num_leaves", 16, 128),
            "learning_rate": trial.suggest_float("learning_rate", 1e-3, 0.2, log=True),
            "feature_fraction": trial.suggest_float("feature_fraction", 0.5, 1.0),
            "bagging_fraction": trial.suggest_float("bagging_fraction", 0.5, 1.0),
            "bagging_freq": trial.suggest_int("bagging_freq", 1, 7),
            "min_child_samples": trial.suggest_int("min_child_samples", 5, 50),
            "lambda_l1": trial.suggest_float("lambda_l1", 1e-8, 10.0, log=True),
            "lambda_l2": trial.suggest_float("lambda_l2", 1e-8, 10.0, log=True),
            "n_estimators": 300,
            "random_state": 42,
        }
        model = lgb.LGBMClassifier(**params)
        model.fit(Xtr, ytr)
        pred = model.predict(Xte)
        return accuracy_score(yte, pred)

    study = optuna.create_study(direction="maximize", sampler=optuna.samplers.TPESampler(seed=42))
    study.optimize(objective, n_trials=20, show_progress_bar=False)

    best = study.best_params
    best["n_estimators"] = 300
    best["random_state"] = 42
    best["verbosity"] = -1
    model = lgb.LGBMClassifier(**best)
    model.fit(Xtr, ytr)

    artifact = out_dir / f"lgbm_optuna_{study.best_trial.number}.txt"
    refuse_og_write(artifact)
    model.booster_.save_model(str(artifact))

    metrics = {"best_value": study.best_value, "n_trials": len(study.trials)}
    sid = register_submodel(
        tuner="optuna",
        model_type="lightgbm",
        artifact_path=artifact,
        params=best,
        metrics=metrics,
        notes="LightGBM sub-model; synthetic data demo",
    )
    print(json.dumps({"submodel_id": sid, "artifact": str(artifact), "best": best, "metrics": metrics}, indent=2))
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
