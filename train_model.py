
import pandas as pd
import json
import os

from sklearn.model_selection import train_test_split
from sklearn.preprocessing import StandardScaler, LabelEncoder
from sklearn.pipeline import make_pipeline

from sklearn.ensemble import RandomForestClassifier
from sklearn.tree import DecisionTreeClassifier
from sklearn.neighbors import KNeighborsClassifier
from sklearn.svm import SVC
from sklearn.linear_model import LogisticRegression
from sklearn.naive_bayes import GaussianNB

from sklearn.metrics import (
    accuracy_score,
    precision_score,
    recall_score,
    f1_score,
    confusion_matrix
)

# Dataset location
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
DATASET = os.path.join(BASE_DIR, "iris_training_dataset.csv")

# Load dataset
df = pd.read_csv(DATASET)

# Target column
target = "species"

if target not in df.columns:
    raise ValueError("Target column 'species' not found!")

# Prepare features and labels
X = df.drop(columns=[target])
y = df[target]

# Encode class labels
encoder = LabelEncoder()
y = encoder.fit_transform(y)

# Split dataset
X_train, X_test, y_train, y_test = train_test_split(
    X,
    y,
    test_size=0.20,
    random_state=42,
    stratify=y
)

# Machine learning algorithms
models = {
    "Random Forest": RandomForestClassifier(
        n_estimators=100,
        random_state=42
    ),

    "Decision Tree": DecisionTreeClassifier(
        random_state=42
    ),

    "K-Nearest Neighbors": make_pipeline(
        StandardScaler(),
        KNeighborsClassifier(n_neighbors=5)
    ),

    "Support Vector Machine": make_pipeline(
        StandardScaler(),
        SVC(kernel="rbf")
    ),

    "Logistic Regression": make_pipeline(
        StandardScaler(),
        LogisticRegression(max_iter=1000)
    ),

    "Naive Bayes": GaussianNB()
}

results = []

print("\n======================================")
print("     ML EXPERIMENT TRAINING")
print("======================================")

print("Dataset:", DATASET)
print("Total records:", len(df))
print("Training records:", len(X_train))
print("Testing records:", len(X_test))

# Train and evaluate models
for name, model in models.items():

    model.fit(X_train, y_train)

    predictions = model.predict(X_test)

    accuracy = accuracy_score(y_test, predictions) * 100

    precision = precision_score(
        y_test, predictions,
        average="macro",
        zero_division=0
    ) * 100

    recall = recall_score(
        y_test, predictions,
        average="macro",
        zero_division=0
    ) * 100

    f1 = f1_score(
        y_test, predictions,
        average="macro",
        zero_division=0
    ) * 100

    results.append({
        "Dataset": "Iris",
        "Algorithm": name,
        "Accuracy": round(accuracy, 2),
        "Precision": round(precision, 2),
        "Recall": round(recall, 2),
        "F1 Score": round(f1, 2)
    })

    print("\nAlgorithm:", name)
    print("Accuracy:", round(accuracy, 2), "%")
    print("Precision:", round(precision, 2), "%")
    print("Recall:", round(recall, 2), "%")
    print("F1 Score:", round(f1, 2), "%")

    if name == "Random Forest":
        print("Confusion Matrix:")
        print(confusion_matrix(y_test, predictions))

# Save results
results_df = pd.DataFrame(results)

csv_output = os.path.join(BASE_DIR, "ml_results.csv")
json_output = os.path.join(BASE_DIR, "ml_results.json")

results_df.to_csv(csv_output, index=False)

with open(json_output, "w") as file:
    json.dump(results, file, indent=4)

print("\n======================================")
print("ALL EXPERIMENTS COMPLETED")
print("======================================")
print("Results saved in:", csv_output)
print("JSON saved in:", json_output)
