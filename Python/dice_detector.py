import argparse
import json
import sys

import cv2
import numpy as np


class DiceDetector:
    def __init__(self, min_area_ratio=0.002, max_area_ratio=0.25):
        self.min_area_ratio = min_area_ratio
        self.max_area_ratio = max_area_ratio

    @staticmethod
    def merge_overlapping(boxes, iou_threshold=0.35):
        if not boxes:
            return []

        merged = []
        for box in sorted(boxes, key=lambda item: item[2] * item[3], reverse=True):
            x, y, w, h = box
            duplicate = False
            for index, existing in enumerate(merged):
                ex, ey, ew, eh = existing
                ix1, iy1 = max(x, ex), max(y, ey)
                ix2, iy2 = min(x + w, ex + ew), min(y + h, ey + eh)
                intersection = max(0, ix2 - ix1) * max(0, iy2 - iy1)
                union = w * h + ew * eh - intersection
                iou = intersection / union if union else 0
                if iou >= iou_threshold:
                    duplicate = True
                    break
            if not duplicate:
                merged.append(box)
        return merged

    def detect(self, frame):
        if frame is None or frame.size == 0:
            return []

        height, width = frame.shape[:2]
        image_area = height * width

        hsv = cv2.cvtColor(frame, cv2.COLOR_BGR2HSV)
        blue_mask = cv2.inRange(hsv, np.array([85, 70, 40]), np.array([135, 255, 255]))
        foreground = cv2.bitwise_not(blue_mask)

        kernel = np.ones((5, 5), dtype=np.uint8)
        foreground = cv2.morphologyEx(foreground, cv2.MORPH_OPEN, kernel)
        foreground = cv2.morphologyEx(foreground, cv2.MORPH_CLOSE, kernel)

        contours, _ = cv2.findContours(foreground, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)

        gray = cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)
        edges = cv2.Canny(gray, 35, 110)
        edge_kernel = np.ones((3, 3), dtype=np.uint8)
        edges = cv2.dilate(edges, edge_kernel, iterations=1)
        edge_contours, _ = cv2.findContours(edges, cv2.RETR_LIST, cv2.CHAIN_APPROX_SIMPLE)
        contours = list(contours) + list(edge_contours)

        boxes = []
        for contour in contours:
            area = cv2.contourArea(contour)
            if area < image_area * self.min_area_ratio or area > image_area * self.max_area_ratio:
                continue
            x, y, w, h = cv2.boundingRect(contour)
            aspect = w / float(h) if h else 0
            if 0.55 <= aspect <= 1.8 and w >= 20 and h >= 20:
                boxes.append((int(x), int(y), int(w), int(h)))

        boxes = self.merge_overlapping(boxes)
        boxes.sort(key=lambda box: box[0])
        return boxes


def main():
    parser = argparse.ArgumentParser(description="Deteksi kandidat lokasi dadu pada satu gambar")
    parser.add_argument("--image", required=True)
    args = parser.parse_args()

    frame = cv2.imread(args.image)
    if frame is None:
        print("ERROR: gambar tidak dapat dibaca", file=sys.stderr)
        return 1

    detector = DiceDetector()
    boxes = detector.detect(frame)
    print(json.dumps({"image": args.image, "detections": [
        {"bbox": [x, y, w, h]} for x, y, w, h in boxes
    ]}, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
