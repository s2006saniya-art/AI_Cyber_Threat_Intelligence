
import os
import json
import io

import joblib
import numpy as np
import pandas as pd

from fastapi import APIRouter, UploadFile, File, HTTPException


router = APIRouter()

BASE_DIR = os.path.abspath(
    os.path.join(os.path.dirname(__file__), "..", "..")
)

MODEL_PATH = os.path.join(
    BASE_DIR, "models", "xgboost_model.pkl"
)

FEATURE_PATH = os.path.join(
    BASE_DIR, "dataset", "corrected_split",
    "selected_features.json"
)

CLASS_NAMES = {
    0: "BENIGN",
    1: "Bot",
    2: "DDoS",
    3: "DoS GoldenEye",
    4: "DoS Hulk",
    5: "DoS Slowhttptest",
    6: "DoS slowloris",
    7: "FTP-Patator",
    8: "Heartbleed",
    9: "Infiltration",
    10: "PortScan",
    11: "SSH-Patator",
    12: "Web Attack - Brute Force",
    13: "Web Attack - SQL Injection",
    14: "Web Attack - XSS",
}

model = None
selected_features = None


def load_prediction_model():
    global model, selected_features

    if model is None:
        if not os.path.exists(MODEL_PATH):
            raise RuntimeError("XGBoost model file not found.")

        if not os.path.exists(FEATURE_PATH):
            raise RuntimeError("Selected features file not found.")

        model = joblib.load(MODEL_PATH)

        with open(FEATURE_PATH, "r", encoding="utf-8") as file:
            selected_features = json.load(file)

        model_features = list(model.feature_names_in_)

        if selected_features != model_features:
            raise RuntimeError(
                "Model feature names or order do not match."
            )


@router.post("/api/predict")
async def predict_attacks(file: UploadFile = File(...)):

    if not file.filename or not file.filename.lower().endswith(".csv"):
        raise HTTPException(
            status_code=400,
            detail="Please upload a CSV file."
        )

    try:
        content = await file.read()

        if not content:
            raise HTTPException(
                status_code=400,
                detail="Uploaded CSV file is empty."
            )

        if len(content) > 25 * 1024 * 1024:
            raise HTTPException(
                status_code=413,
                detail="File size must not exceed 25 MB."
            )

        try:
            df = pd.read_csv(io.BytesIO(content))
        except Exception:
            raise HTTPException(
                status_code=400,
                detail="Unable to read CSV file."
            )

        if df.empty:
            raise HTTPException(
                status_code=400,
                detail="CSV contains no records."
            )

        if len(df) > 10000:
            raise HTTPException(
                status_code=400,
                detail="Maximum 10,000 rows allowed per request."
            )

        df.columns = df.columns.astype(str).str.strip()

        if df.columns.duplicated().any():
            raise HTTPException(
                status_code=400,
                detail="CSV contains duplicate column names."
            )

        load_prediction_model()

        missing = [
            feature for feature in selected_features
            if feature not in df.columns
        ]

        if missing:
            raise HTTPException(
                status_code=400,
                detail={
                    "message": "CSV is missing required model features.",
                    "missing_features": missing,
                    "required_feature_count": len(selected_features)
                }
            )

        X = df[selected_features].copy()

        for column in selected_features:
            X[column] = pd.to_numeric(
                X[column], errors="coerce"
            )

        if X.isnull().any().any():
            raise HTTPException(
                status_code=400,
                detail="CSV contains missing or non-numeric feature values."
            )

        X = X.replace([np.inf, -np.inf], np.nan)

        if X.isnull().any().any():
            raise HTTPException(
                status_code=400,
                detail="CSV contains infinite feature values."
            )

        predictions = model.predict(X)
        probabilities = model.predict_proba(X)

        results = []

        for index, prediction in enumerate(predictions):
            class_id = int(prediction)
            confidence = float(
                np.max(probabilities[index]) * 100
            )

            results.append({
                "row": index + 1,
                "prediction_id": class_id,
                "attack_type": CLASS_NAMES.get(
                    class_id, "Unknown"
                ),
                "confidence_percent": round(confidence, 2)
            })

        distribution = {}

        for result in results:
            name = result["attack_type"]
            distribution[name] = distribution.get(name, 0) + 1

        malicious_count = sum(
            count for name, count in distribution.items()
            if name != "BENIGN"
        )

        return {
            "success": True,
            "filename": file.filename,
            "total_records": len(results),
            "benign_records": distribution.get("BENIGN", 0),
            "malicious_records": malicious_count,
            "attack_distribution": distribution,
            "predictions": results
        }

    except HTTPException:
        raise

    except Exception as error:
        raise HTTPException(
            status_code=500,
            detail=f"Prediction failed: {str(error)}"
        )

    finally:
        await file.close()
