
import gc
import json
import numpy as np
import pandas as pd

from pathlib import Path
from sklearn.model_selection import train_test_split


# ============================================================
# PROJECT PATHS
# ============================================================

PROJECT_ROOT = Path(__file__).resolve().parents[2]

DATA_FOLDER = PROJECT_ROOT / "dataset" / "split"
OUTPUT_FOLDER = PROJECT_ROOT / "dataset" / "corrected_split"

X_TRAIN_PATH = DATA_FOLDER / "X_train.csv"
Y_TRAIN_PATH = DATA_FOLDER / "y_train_encoded.csv"

X_TEST_PATH = DATA_FOLDER / "X_test.csv"
Y_TEST_PATH = DATA_FOLDER / "y_test_encoded.csv"

OUTPUT_FOLDER.mkdir(parents=True, exist_ok=True)


# ============================================================
# SETTINGS
# ============================================================

VALIDATION_SIZE = 0.20
RANDOM_STATE = 42


# ============================================================
# FEATURE SELECTION
# ============================================================

def select_features_using_training_data(X_train):

    print("\nCalculating training-data correlations...")

    correlation_matrix = X_train.corr().abs()

    upper_triangle = correlation_matrix.where(
        np.triu(
            np.ones(correlation_matrix.shape),
            k=1
        ).astype(bool)
    )

    features_to_remove = [
        column
        for column in upper_triangle.columns
        if (upper_triangle[column] == 1.0).any()
    ]

    selected_features = [
        column
        for column in X_train.columns
        if column not in features_to_remove
    ]

    print("\nRedundant features identified:")
    for feature in features_to_remove:
        print("-", feature)

    print("\nFeatures before selection:", len(X_train.columns))
    print("Features after selection :", len(selected_features))

    return selected_features


# ============================================================
# MAIN PIPELINE
# ============================================================

def main():

    print("\n" + "=" * 65)
    print("CORRECTED DATA PIPELINE")
    print("=" * 65)

    # --------------------------------------------------------
    # Load existing training data
    # --------------------------------------------------------

    print("\nLoading existing training data...")

    X_train = pd.read_csv(X_TRAIN_PATH)
    y_train = pd.read_csv(Y_TRAIN_PATH)["Label"]

    if len(X_train) != len(y_train):
        raise ValueError("Training features and labels have different row counts.")

    print("Training data:", X_train.shape)
    print("Training labels:", y_train.shape)

    # --------------------------------------------------------
    # Split training data into train-fit and validation
    # --------------------------------------------------------

    print("\nCreating training and validation sets...")

    train_indices, validation_indices = train_test_split(
        np.arange(len(X_train)),
        test_size=VALIDATION_SIZE,
        random_state=RANDOM_STATE,
        stratify=y_train
    )

    X_fit = X_train.iloc[train_indices]
    y_fit = y_train.iloc[train_indices]

    X_validation = X_train.iloc[validation_indices]
    y_validation = y_train.iloc[validation_indices]

    print("Training-fit rows:", len(X_fit))
    print("Validation rows  :", len(X_validation))

    # --------------------------------------------------------
    # Feature selection using training-fit data only
    # --------------------------------------------------------

    selected_features = select_features_using_training_data(X_fit)

    # --------------------------------------------------------
    # Save training-fit data
    # --------------------------------------------------------

    print("\nSaving corrected training data...")

    X_fit[selected_features].to_csv(
        OUTPUT_FOLDER / "X_train.csv",
        index=False
    )

    y_fit.to_frame(name="Label").to_csv(
        OUTPUT_FOLDER / "y_train_encoded.csv",
        index=False
    )

    # --------------------------------------------------------
    # Save validation data
    # --------------------------------------------------------

    print("\nSaving validation data...")

    X_validation[selected_features].to_csv(
        OUTPUT_FOLDER / "X_validation.csv",
        index=False
    )

    y_validation.to_frame(name="Label").to_csv(
        OUTPUT_FOLDER / "y_validation_encoded.csv",
        index=False
    )

    # --------------------------------------------------------
    # Save feature list
    # --------------------------------------------------------

    with open(
        OUTPUT_FOLDER / "selected_features.json",
        "w",
        encoding="utf-8"
    ) as file:

        json.dump(
            selected_features,
            file,
            indent=4
        )

    # --------------------------------------------------------
    # Release training memory
    # --------------------------------------------------------

    del X_train
    del y_train
    del X_fit
    del X_validation
    del y_fit
    del y_validation
    gc.collect()

    # --------------------------------------------------------
    # Load and prepare untouched test data
    # --------------------------------------------------------

    print("\nLoading original untouched test data...")

    X_test = pd.read_csv(X_TEST_PATH)
    y_test = pd.read_csv(Y_TEST_PATH)["Label"]

    if len(X_test) != len(y_test):
        raise ValueError("Test features and labels have different row counts.")

    missing_features = [
        feature
        for feature in selected_features
        if feature not in X_test.columns
    ]

    if missing_features:
        raise ValueError(
            f"Test dataset is missing features: {missing_features}"
        )

    print("Original test data:", X_test.shape)

    # --------------------------------------------------------
    # Apply training-selected features to test data
    # --------------------------------------------------------

    print("\nApplying selected features to test data...")

    X_test[selected_features].to_csv(
        OUTPUT_FOLDER / "X_test.csv",
        index=False
    )

    y_test.to_frame(name="Label").to_csv(
        OUTPUT_FOLDER / "y_test_encoded.csv",
        index=False
    )

    # --------------------------------------------------------
    # Final summary
    # --------------------------------------------------------

    print("\n" + "=" * 65)
    print("CORRECTED DATA PIPELINE COMPLETED")
    print("=" * 65)

    print("\nOutput folder:", OUTPUT_FOLDER)
    print("Selected features:", len(selected_features))
    print("Training rows:", len(train_indices))
    print("Validation rows:", len(validation_indices))
    print("Test rows:", len(y_test))

    print("\nNew files created:")
    print("- X_train.csv")
    print("- y_train_encoded.csv")
    print("- X_validation.csv")
    print("- y_validation_encoded.csv")
    print("- X_test.csv")
    print("- y_test_encoded.csv")
    print("- selected_features.json")

    print("\nOriginal datasets and models were not overwritten.")


# ============================================================
# PROGRAM ENTRY POINT
# ============================================================

if __name__ == "__main__":
    main()
