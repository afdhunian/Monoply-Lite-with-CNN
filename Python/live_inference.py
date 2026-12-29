import argparse
import sys

import cv2
import numpy as np

from camera import CameraCapture
from dice_classifier import DiceClassifier
from dice_detector import DiceDetector
from two_dice_inference import infer_two_dice


def frames_are_stable(previous, current, threshold=12.0):
    if previous is None:
        return False
    previous_gray = cv2.cvtColor(previous, cv2.COLOR_BGR2GRAY)
    current_gray = cv2.cvtColor(current, cv2.COLOR_BGR2GRAY)
    previous_gray = cv2.resize(previous_gray, (320, 180))
    current_gray = cv2.resize(current_gray, (320, 180))
    difference = np.mean(cv2.absdiff(previous_gray, current_gray))
    return difference < threshold


def draw_result(frame, result):
    detector = DiceDetector()
    boxes = detector.detect(frame)
    for box in boxes:
        x, y, w, h = box
        cv2.rectangle(frame, (x, y), (x + w, y + h), (0, 255, 0), 2)

    text = "Waiting for dice"
    if result["status"] == "success":
        text = f"Dice: {result['dice_1']} + {result['dice_2']} = {result['sum']}"
    elif result["status"] == "uncertain":
        text = "Prediction uncertain"
    cv2.putText(frame, text, (20, 40), cv2.FONT_HERSHEY_SIMPLEX, 1.0, (0, 0, 255), 2)
    return frame


def main():
    parser = argparse.ArgumentParser(description="Camera inference dua dadu")
    parser.add_argument("--model", required=True)
    parser.add_argument("--camera", type=int, default=0)
    parser.add_argument("--threshold", type=float, default=0.60)
    parser.add_argument("--stable-frames", type=int, default=8)
    args = parser.parse_args()

    try:
        camera = CameraCapture(args.camera)
        classifier = DiceClassifier(args.model, args.threshold)
    except Exception as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1

    detector = DiceDetector()
    previous = None
    stable_count = 0
    latest_result = {"status": "waiting_for_two_dice"}

    print("Tekan Q untuk keluar")
    while True:
        ok, frame = camera.read()
        if not ok:
            print("ERROR: frame kamera tidak terbaca", file=sys.stderr)
            break

        if frames_are_stable(previous, frame):
            stable_count += 1
        else:
            stable_count = 0

        if stable_count >= args.stable_frames:
            latest_result = infer_two_dice(frame, detector, classifier)

        previous = frame.copy()
        cv2.imshow("Monopoly Lite - Two Dice", draw_result(frame, latest_result))
        if cv2.waitKey(1) & 0xFF == ord("q"):
            break

    camera.release()
    cv2.destroyAllWindows()
    return 0


if __name__ == "__main__":
    sys.exit(main())
