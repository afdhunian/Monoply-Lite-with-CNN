import argparse
import json
import sys

import cv2

from dice_detector import DiceDetector
from dice_classifier import DiceClassifier


def infer_two_dice(frame, detector, classifier):
    boxes = detector.detect(frame)
    if len(boxes) != 2:
        return {
            "dice_1": None,
            "dice_2": None,
            "sum": None,
            "confidence": [],
            "status": "waiting_for_two_dice",
            "detections": len(boxes),
        }

    predictions = []
    for x, y, w, h in boxes:
        crop = frame[y:y + h, x:x + w]
        predictions.append(classifier.classify_crop(crop))

    confidence = [prediction["confidence"] for prediction in predictions]
    if not all(prediction["accepted"] for prediction in predictions):
        return {
            "dice_1": predictions[0]["value"] if predictions[0]["accepted"] else None,
            "dice_2": predictions[1]["value"] if predictions[1]["accepted"] else None,
            "sum": None,
            "confidence": confidence,
            "status": "uncertain",
            "detections": 2,
        }

    values = [predictions[0]["value"], predictions[1]["value"]]
    return {
        "dice_1": values[0],
        "dice_2": values[1],
        "sum": values[0] + values[1],
        "confidence": confidence,
        "status": "success",
        "detections": 2,
    }


def main():
    parser = argparse.ArgumentParser(description="Inferensi dua dadu pada satu gambar")
    parser.add_argument("--model", required=True)
    parser.add_argument("--image", required=True)
    parser.add_argument("--threshold", type=float, default=0.60)
    args = parser.parse_args()

    frame = cv2.imread(args.image)
    if frame is None:
        print(json.dumps({"status": "error", "error": "gambar tidak dapat dibaca"}))
        return 1

    try:
        result = infer_two_dice(frame, DiceDetector(), DiceClassifier(args.model, args.threshold))
    except Exception as exc:
        print(json.dumps({"status": "error", "error": str(exc)}))
        return 1

    print(json.dumps(result, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
