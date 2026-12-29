import argparse
import sys

import cv2


class CameraCapture:
    def __init__(self, camera_index=0, width=1280, height=720, fps=30):
        self.camera = cv2.VideoCapture(camera_index)
        if not self.camera.isOpened():
            raise RuntimeError(f"Kamera {camera_index} tidak dapat dibuka")
        self.camera.set(cv2.CAP_PROP_FRAME_WIDTH, width)
        self.camera.set(cv2.CAP_PROP_FRAME_HEIGHT, height)
        self.camera.set(cv2.CAP_PROP_FPS, fps)

    def read(self):
        return self.camera.read()

    def release(self):
        self.camera.release()


def main():
    parser = argparse.ArgumentParser(description="Pengujian kamera overhead Monopoly Lite")
    parser.add_argument("--camera", type=int, default=0)
    parser.add_argument("--width", type=int, default=1280)
    parser.add_argument("--height", type=int, default=720)
    args = parser.parse_args()

    try:
        camera = CameraCapture(args.camera, args.width, args.height)
    except Exception as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1

    print("Tekan Q untuk keluar")
    while True:
        ok, frame = camera.read()
        if not ok:
            print("ERROR: frame kamera tidak terbaca", file=sys.stderr)
            break
        cv2.imshow("Monopoly Lite Camera", frame)
        if cv2.waitKey(1) & 0xFF == ord("q"):
            break

    camera.release()
    cv2.destroyAllWindows()
    return 0


if __name__ == "__main__":
    sys.exit(main())
