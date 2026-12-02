#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Ray Tune sub-model trainer. Writes ONLY under models/submodels/. Never touches OG."""
from __future__ import annotations
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
from runtime.submodel_registry import register_submodel, refuse_og_write, project_root

def main():
    try:
        from ray import tune
        import xgboost as xgb
        from sklearn.datasets import make_classification
        from sklearn.model_selection import train_test_split
        from sklearn.metrics import accuracy_score
    except ImportError as e:
        print("Missing dependency:", e)
        print("pip install 'ray[tune]' xgboost scikit-learn")
        return 1

    out_dir = project_root() / "models" / "submodels" / "raytune"
    refuse_og_write(out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    X, y = make_classification(n_samples=800, n_features=17, n_informative=8, random_state=42)
    Xtr, Xte, ytr, yte = train_test_split(X, y, test_size=0.2, random_state=42)

    def trainable(config):
        model = xgb.XGBClassifier(
            max_depth=config["max_depth"],
            learning_rate=config["learning_rate"],
            subsample=config["subsample"],
            n_estimators=150,
            random_state=42,
            verbosity=0,
        )
        model.fit(Xtr, ytr)
        acc = accuracy_score(yte, model.predict(Xte))
        tune.report({"accuracy": acc})

    search_space = {
        "max_depth": tune.randint(3, 8),
        "learning_rate": tune.loguniform(1e-3, 0.2),
        "subsample": tune.uniform(0.6, 1.0),
    }

    tuner = tune.Tuner(
        trainable,
        param_space=search_space,
        tune_config=tune.TuneConfig(metric="accuracy", mode="max", num_samples=8),
    )
    results = tuner.fit()
    best = results.get_best_result(metric="accuracy", mode="max")

    artifact = out_dir / "xgb_raytune_best.json"
    refuse_og_write(artifact)
    cfg = best.config
    model = xgb.XGBClassifier(**cfg, n_estimators=150, random_state=42, verbosity=0)
    model.fit(Xtr, ytr)
    model.save_model(str(artifact))

    metrics = {"best_accuracy": best.metrics.get("accuracy")}
    sid = register_submodel(
        tuner="raytune",
        model_type="xgboost",
        artifact_path=artifact,
        params=cfg,
        metrics=metrics,
        notes="demo synthetic data; replace with aligned FXJEFE features",
    )
    print(json.dumps({"submodel_id": sid, "artifact": str(artifact), "best_config": cfg, "metrics": metrics}, indent=2))
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
