#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Optuna CatBoost sub-model trainer.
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
        from catboost import CatBoostClassifier
        from sklearn.datasets import make_classification
        from sklearn.model_selection import train_test_split
        from sklearn.metrics import accuracy_score
    except ImportError as e:
        print("Missing dependency:", e)
        print("pip install optuna catboost scikit-learn")
        return 1

    out_dir = project_root() / "models" / "submodels" / "optuna"
    refuse_og_write(out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    X, y = make_classification(n_samples=1000, n_features=17, n_informative=8, random_state=42)
    Xtr, Xte, ytr, yte = train_test_split(X, y, test_size=0.2, random_state=42)

    def objective(trial):
        params = {
            "iterations": 300,
            "learning_rate": trial.suggest_float("learning_rate", 1e-3, 0.2, log=True),
            "depth": trial.suggest_int("depth", 4, 10),
            "l2_leaf_reg": trial.suggest_float("l2_leaf_reg", 1e-3, 10.0, log=True),
            "random_strength": trial.suggest_float("random_strength", 1e-3, 10.0, log=True),
            "bagging_temperature": trial.suggest_float("bagging_temperature", 0.0, 1.0),
            "border_count": trial.suggest_int("border_count", 32, 255),
            "random_seed": 42,
            "verbose": False,
        }
        model = CatBoostClassifier(**params)
        model.fit(Xtr, ytr)
        pred = model.predict(Xte)
        return accuracy_score(yte, pred)

    study = optuna.create_study(direction="maximize", sampler=optuna.samplers.TPESampler(seed=42))
    study.optimize(objective, n_trials=15, show_progress_bar=False)

    best = study.best_params
    best.update({"iterations": 300, "random_seed": 42, "verbose": False})
    model = CatBoostClassifier(**best)
    model.fit(Xtr, ytr)

    artifact = out_dir / f"catboost_optuna_{study.best_trial.number}.cbm"
    refuse_og_write(artifact)
    model.save_model(str(artifact))

    metrics = {"best_value": study.best_value, "n_trials": len(study.trials)}
    sid = register_submodel(
        tuner="optuna",
        model_type="catboost",
        artifact_path=artifact,
        params={k: v for k, v in best.items() if k != "verbose"},
        metrics=metrics,
        notes="CatBoost sub-model; synthetic data demo",
    )
    print(json.dumps({"submodel_id": sid, "artifact": str(artifact), "best": best, "metrics": metrics}, indent=2))
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
