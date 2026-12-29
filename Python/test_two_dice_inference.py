import unittest

import cv2
import numpy as np

from dice_detector import DiceDetector
from two_dice_inference import infer_two_dice


class StaticClassifier:
    def __init__(self, values, confidences, accepted=True):
        self.values = iter(values)
        self.confidences = iter(confidences)
        self.accepted = accepted

    def classify_crop(self, crop):
        return {
            "value": next(self.values),
            "confidence": next(self.confidences),
            "accepted": self.accepted,
        }


class StaticDetector:
    def __init__(self, boxes):
        self.boxes = boxes

    def detect(self, frame):
        return self.boxes


class TwoDiceInferenceTest(unittest.TestCase):
    def test_successful_sum(self):
        frame = np.zeros((100, 100, 3), dtype=np.uint8)
        result = infer_two_dice(
            frame,
            StaticDetector([(10, 10, 20, 20), (50, 10, 20, 20)]),
            StaticClassifier([5, 3], [0.97, 0.95]),
        )
        self.assertEqual(result["status"], "success")
        self.assertEqual(result["sum"], 8)

    def test_uncertain_prediction_is_rejected(self):
        frame = np.zeros((100, 100, 3), dtype=np.uint8)
        result = infer_two_dice(
            frame,
            StaticDetector([(10, 10, 20, 20), (50, 10, 20, 20)]),
            StaticClassifier([5, 3], [0.97, 0.40], accepted=False),
        )
        self.assertEqual(result["status"], "uncertain")
        self.assertIsNone(result["sum"])

    def test_waiting_when_not_two_dice(self):
        frame = np.zeros((100, 100, 3), dtype=np.uint8)
        result = infer_two_dice(frame, StaticDetector([(10, 10, 20, 20)]), StaticClassifier([], [], True))
        self.assertEqual(result["status"], "waiting_for_two_dice")


if __name__ == "__main__":
    unittest.main()
