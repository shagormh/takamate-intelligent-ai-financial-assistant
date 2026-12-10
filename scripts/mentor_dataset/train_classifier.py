#!/usr/bin/env python3
"""
Train TF-IDF + Logistic Regression intent classifier for TakaMate mentor.
Exports weights to frontend/assets/ml/mentor_model.json for on-device Dart inference.
Usage:
  python train_classifier.py --data mentor_30k.jsonl
"""
import argparse
import json
import os

from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import accuracy_score, classification_report
from sklearn.model_selection import train_test_split


def normalize(text: str) -> str:
    q = text.lower()
    q = q.replace("kharcha", "khoroch").replace("kharch", "khoroch")
    q = q.replace("khorch", "khoroch").replace("ajk", "ajke")
    return q


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--data", default="mentor_30k.jsonl")
    ap.add_argument("--out-model", default=r"D:\shagor\PROJECT\TakeMate\frontend\assets\ml\mentor_model.json")
    ap.add_argument("--out-report", default="model_report.json")
    args = ap.parse_args()

    rows = [json.loads(line) for line in open(args.data, encoding="utf-8") if line.strip()]
    X = [normalize(r["user"]) for r in rows]
    y = [r["intent"] for r in rows]
    print(f"Loaded {len(rows)} rows")

    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.1, random_state=42, stratify=y
    )

    vectorizer = TfidfVectorizer(
        lowercase=True,
        token_pattern=r"(?u)[a-z0-9\u0980-\u09FF]+",
        ngram_range=(1, 2),
        min_df=2,
        max_features=5000,
        sublinear_tf=True,
    )
    Xtr = vectorizer.fit_transform(X_train)
    Xte = vectorizer.transform(X_test)

    clf = LogisticRegression(max_iter=1000, C=10)
    clf.fit(Xtr, y_train)

    pred = clf.predict(Xte)
    acc = accuracy_score(y_test, pred)
    report = classification_report(y_test, pred, output_dict=True, zero_division=0)
    print(f"Accuracy: {acc:.4f}")
    print(classification_report(y_test, pred, zero_division=0))

    export = {
        "classes": list(clf.classes_),
        "vocab": {term: int(idx) for term, idx in vectorizer.vocabulary_.items()},
        "idf": [float(v) for v in vectorizer.idf_],
        "coef": [[float(v) for v in row] for row in clf.coef_],
        "intercept": [float(v) for v in clf.intercept_],
    }
    os.makedirs(os.path.dirname(args.out_model), exist_ok=True)
    with open(args.out_model, "w", encoding="utf-8") as fh:
        json.dump(export, fh, ensure_ascii=False)
    size_mb = os.path.getsize(args.out_model) / (1024 * 1024)
    print(f"Exported model -> {args.out_model} ({size_mb:.2f} MB, vocab={len(export['vocab'])})")

    with open(args.out_report, "w", encoding="utf-8") as fh:
        json.dump(
            {
                "accuracy": acc,
                "rows": len(rows),
                "vocab_size": len(export["vocab"]),
                "classes": export["classes"],
                "per_class": {
                    k: report[k] for k in report if k not in ("accuracy", "macro avg", "weighted avg")
                },
            },
            fh,
            ensure_ascii=False,
            indent=2,
        )
    print(f"Report -> {args.out_report}")


if __name__ == "__main__":
    main()
