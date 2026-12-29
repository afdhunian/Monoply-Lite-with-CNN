import unittest

import cv2
import numpy as np

from dice_detector import DiceDetector


class DiceDetectorTest(unittest.TestCase):
    def test_empty_frame_returns_no_detection(self):
        detector = DiceDetector()
        self.assertEqual(detector.detect(None), [])
        self.assertEqual(detector.detect(np.zeros((0, 0, 3), dtype=np.uint8)), [])

    def test_overlapping_boxes_are_merged(self):
        boxes = [(10, 10, 50, 50), (15, 15, 45, 45), (100, 100, 30, 30)]
        merged = DiceDetector.merge_overlapping(boxes)
        self.assertEqual(len(merged), 2)

    def test_synthetic_blue_and_white_regions(self):
        frame = np.zeros((240, 320, 3), dtype=np.uint8)
        frame[:] = (255, 0, 0)
        cv2.rectangle(frame, (40, 40), (90, 90), (255, 255, 255), -1)
        cv2.rectangle(frame, (180, 120), (230, 170), (255, 255, 255), -1)

        detections = DiceDetector().detect(frame)
        self.assertGreaterEqual(len(detections), 1)


if __name__ == "__main__":
    unittest.main()
