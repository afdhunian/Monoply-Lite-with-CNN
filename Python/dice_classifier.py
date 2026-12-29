import argparse
import json
import sys

import cv2
import numpy as np
import tensorflow as tf


CLASS_NAMES = ("1", "2", "3", "4", "5", "6")


class DiceClassifier:
    def __init__(self, model_path, confidence_threshold=0.60):
        self.model = tf.keras.models.load_model(model_path)
        self.confidence_threshold = confidence_threshold

    def classify_crop(self, crop):
        if crop is None or crop.size == 0:
            return {"value": None, "confidence": 0.0, "accepted": False}

        gray = cv2.cvtColor(crop, cv2.COLOR_BGR2GRAY) if crop.ndim == 3 else crop
        gray = cv2.resize(gray, (32, 32), interpolation=cv2.INTER_AREA)
        input_data = gray.astype(np.float32)[None, ..., None]

        logits = self.model.predict(input_data, verbose=0)
        probabilities = tf.nn.softmax(logits, axis=1).numpy()[0]
        class_index = int(np.argmax(probabilities))
        confidence = float(probabilities[class_index])

        return {
            "value": int(CLASS_NAMES[class_index]),
            "confidence": confidence,
            "accepted": confidence >= self.confidence_threshold,
        }


def main():
    parser = argparse.ArgumentParser(description="Klasifikasi satu crop dadu menjadi angka 1-6")
    parser.add_argument("--model", required=True)
    parser.add_argument("--image", required=True)
    parser.add_argument("--threshold", type=float, default=0.60)
    args = parser.parse_args()

    try:
        crop = cv2.imread(args.image)
        classifier = DiceClassifier(args.model, args.threshold)
        result = classifier.classify_crop(crop)
    except Exception as exc:
        print(json.dumps({"status": "error", "error": str(exc)}), file=sys.stderr)
        return 1

    print(json.dumps({"status": "success", "result": result}, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
