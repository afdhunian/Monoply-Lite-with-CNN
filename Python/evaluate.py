import argparse
import json
import sys
import time
from pathlib import Path

import numpy as np
import tensorflow as tf
from PIL import Image
from sklearn.metrics import classification_report, confusion_matrix


CLASS_NAMES = ["1", "2", "3", "4", "5", "6"]


def load_test_split(root, image_size):
    images = []
    labels = []
    split_dir = root / "test"
    for class_index, label in enumerate(CLASS_NAMES):
        class_dir = split_dir / label
        if not class_dir.is_dir():
            continue
        for image_path in sorted(class_dir.glob("*.png")):
            with Image.open(image_path) as image:
                array = np.asarray(image.convert("L"), dtype=np.uint8)
            if array.shape != (image_size, image_size):
                raise ValueError(f"Ukuran crop tidak valid: {image_path}")
            images.append(array[..., None])
            labels.append(class_index)
    if not images:
        raise RuntimeError("Tidak ada crop pada test split")
    return np.stack(images).astype(np.float32), np.asarray(labels, dtype=np.int64)


def save_confusion_matrix(cm, output_path):
    import matplotlib.pyplot as plt

    fig, ax = plt.subplots(figsize=(7, 6))
    im = ax.imshow(cm, interpolation="nearest", cmap="Blues")
    ax.figure.colorbar(im, ax=ax)
    ax.set(
        xticks=np.arange(len(CLASS_NAMES)),
        yticks=np.arange(len(CLASS_NAMES)),
        xticklabels=CLASS_NAMES,
        yticklabels=CLASS_NAMES,
        xlabel="Predicted",
        ylabel="Actual",
        title="Dice Test Confusion Matrix",
    )
    threshold = cm.max() / 2 if cm.size else 0
    for row in range(cm.shape[0]):
        for column in range(cm.shape[1]):
            ax.text(column, row, str(cm[row, column]), ha="center", va="center",
                    color="white" if cm[row, column] > threshold else "black")
    fig.tight_layout()
    fig.savefig(output_path, dpi=160)
    plt.close(fig)


def main():
    parser = argparse.ArgumentParser(description="Evaluasi CNN dadu pada test split")
    parser.add_argument("--model", required=True)
    parser.add_argument("--preprocessed", default="preprocessed")
    parser.add_argument("--output", default="evaluation_output")
    parser.add_argument("--image-size", type=int, default=32)
    args = parser.parse_args()

    model = tf.keras.models.load_model(args.model)
    x_test, y_test = load_test_split(Path(args.preprocessed), args.image_size)

    logits = model.predict(x_test, batch_size=32, verbose=0)
    predictions = np.argmax(logits, axis=1)

    cm = confusion_matrix(y_test, predictions, labels=list(range(6)))
    report = classification_report(
        y_test,
        predictions,
        labels=list(range(6)),
        target_names=CLASS_NAMES,
        digits=4,
        zero_division=0,
        output_dict=True,
    )

    latencies = []
    for image in x_test:
        start = time.perf_counter()
        model.predict(image[None, ...], verbose=0)
        latencies.append((time.perf_counter() - start) * 1000.0)

    accuracy = float(np.mean(predictions == y_test))
    output = Path(args.output)
    output.mkdir(parents=True, exist_ok=True)

    save_confusion_matrix(cm, output / "confusion_matrix.png")
    result = {
        "test_samples": int(len(x_test)),
        "accuracy": accuracy,
        "precision_recall_f1": report,
        "confusion_matrix": cm.tolist(),
        "inference_ms_mean": float(np.mean(latencies)),
        "inference_ms_median": float(np.median(latencies)),
        "inference_ms_p95": float(np.percentile(latencies, 95)),
    }
    with (output / "evaluation_report.json").open("w", encoding="utf-8") as target:
        json.dump(result, target, indent=2)

    text_report = classification_report(
        y_test,
        predictions,
        labels=list(range(6)),
        target_names=CLASS_NAMES,
        digits=4,
        zero_division=0,
    )
    (output / "classification_report.txt").write_text(text_report, encoding="utf-8")

    print(f"Test samples: {len(x_test)}")
    print(f"Accuracy: {accuracy:.4f}")
    print(f"Mean inference: {np.mean(latencies):.3f} ms")
    print(f"P95 inference: {np.percentile(latencies, 95):.3f} ms")
    print(f"Output: {output.resolve()}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
