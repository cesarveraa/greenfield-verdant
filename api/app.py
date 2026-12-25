"""API de predicción de cultivos y sequía."""

import os
import pickle
from pathlib import Path

import numpy as np
from flask import Flask, jsonify, request

MODELS = Path(__file__).parent / "models"


def load(name):
    # pickle ejecuta código al abrirse: usar solo los modelos de este repo.
    with open(MODELS / name, "rb") as file:
        return pickle.load(file)


crop_model = load("crop_model.pickle")
drought_model = load("drought_model.pkl")

app = Flask(__name__)


def predict(model):
    data = request.get_json(silent=True)
    values = data.get("input") if isinstance(data, dict) else None
    expected = model.n_features_in_
    try:
        features = np.array(values, dtype=float)
    except (TypeError, ValueError):
        features = None
    if (
        features is None
        or features.shape != (expected,)
        or not np.isfinite(features).all()
    ):
        return jsonify(error=f"'input' debe ser una lista de {expected} números"), 400
    probabilities = model.predict_proba(features.reshape(1, -1))[0]
    return jsonify(
        {str(name): float(p) for name, p in zip(model.classes_, probabilities)}
    )


@app.get("/")
def health():
    return jsonify(status="ok")


@app.post("/predecirCrop")
def predict_crop():
    """Entrada: N, P, K, temperatura, humedad relativa, pH y lluvia (mm)."""
    return predict(crop_model)


@app.post("/predecirDrought")
def predict_drought():
    """Entrada: las 18 variables de NASA POWER que lista el README."""
    return predict(drought_model)


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=int(os.environ.get("PORT", 5000)))
