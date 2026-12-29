import argparse
import csv
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

from PIL import Image, ImageDraw, ImageOps


VALID_CLASSES = {str(value) for value in range(1, 7)}
IMAGE_EXTENSIONS = {".jpg", ".jpeg", ".png", ".bmp"}


def find_image(split_dir, xml_path, root):
    filename = root.findtext("filename")
    candidates = []
    if filename:
        candidates.append(split_dir / filename)
        candidates.append(split_dir / Path(filename).name)
    candidates.extend([
        split_dir / (xml_path.stem + ".jpg"),
        split_dir / (xml_path.stem + ".png"),
    ])
    return next((candidate for candidate in candidates if candidate.is_file()), None)


def square_crop(image, box, padding=0):
    xmin, ymin, xmax, ymax = box
    width = xmax - xmin
    height = ymax - ymin
    side = max(width, height)
    center_x = (xmin + xmax) / 2
    center_y = (ymin + ymax) / 2

    left = int(round(center_x - side / 2)) - padding
    top = int(round(center_y - side / 2)) - padding
    right = int(round(center_x + side / 2)) + padding
    bottom = int(round(center_y + side / 2)) + padding

    side_with_padding = max(right - left, bottom - top)
    left = int(round(center_x - side_with_padding / 2))
    top = int(round(center_y - side_with_padding / 2))
    right = left + side_with_padding
    bottom = top + side_with_padding

    canvas = Image.new("RGB", (side_with_padding, side_with_padding), (0, 0, 0))
    source_left = max(left, 0)
    source_top = max(top, 0)
    source_right = min(right, image.width)
    source_bottom = min(bottom, image.height)

    if source_right > source_left and source_bottom > source_top:
        source_crop = image.crop((source_left, source_top, source_right, source_bottom))
        paste_x = source_left - left
        paste_y = source_top - top
        canvas.paste(source_crop, (paste_x, paste_y))

    return canvas


def create_sample_grid(output_dir, manifest_rows, sample_count=24):
    samples = manifest_rows[:sample_count]
    if not samples:
        return None

    thumb_size = 96
    columns = 6
    rows = (len(samples) + columns - 1) // columns
    canvas = Image.new("RGB", (columns * thumb_size, rows * thumb_size), "white")

    for index, row in enumerate(samples):
        crop = Image.open(row["crop_path"])
        crop = ImageOps.fit(crop, (thumb_size - 12, thumb_size - 12), method=Image.Resampling.BILINEAR)
        x = (index % columns) * thumb_size + 6
        y = (index // columns) * thumb_size + 6
        canvas.paste(crop, (x, y))

    sample_path = output_dir / "sample_crops.png"
    canvas.save(sample_path)
    return sample_path


def preprocess_dataset(dataset_root, output_root, image_size=32, padding=2, min_crop=32):
    manifest_rows = []
    errors = []

    for split in ("train", "valid", "test"):
        split_dir = dataset_root / split
        if not split_dir.is_dir():
            errors.append(f"Missing split directory: {split_dir}")
            continue

        for xml_path in sorted(split_dir.glob("*.xml")):
            try:
                root = ET.parse(xml_path).getroot()
            except (ET.ParseError, OSError) as exc:
                errors.append(f"{xml_path}: {exc}")
                continue

            image_path = find_image(split_dir, xml_path, root)
            if image_path is None:
                errors.append(f"{xml_path}: image not found")
                continue

            try:
                source = Image.open(image_path).convert("RGB")
                source.load()
            except OSError as exc:
                errors.append(f"{image_path}: {exc}")
                continue

            for object_index, obj in enumerate(root.findall("object"), start=1):
                label = obj.findtext("name")
                box = obj.find("bndbox")
                if label not in VALID_CLASSES or box is None:
                    errors.append(f"{xml_path}: object {object_index} has invalid label or box")
                    continue

                try:
                    xmin = int(round(float(box.findtext("xmin"))))
                    ymin = int(round(float(box.findtext("ymin"))))
                    xmax = int(round(float(box.findtext("xmax"))))
                    ymax = int(round(float(box.findtext("ymax"))))
                except (TypeError, ValueError):
                    errors.append(f"{xml_path}: object {object_index} has invalid coordinates")
                    continue

                if not (0 <= xmin < xmax <= source.width and 0 <= ymin < ymax <= source.height):
                    errors.append(f"{xml_path}: object {object_index} box is outside image")
                    continue

                if max(xmax - xmin, ymax - ymin) < min_crop:
                    continue

                crop = square_crop(source, (xmin, ymin, xmax, ymax), padding)
                crop = crop.convert("L")
                crop = crop.resize((image_size, image_size), Image.Resampling.BILINEAR)

                target_dir = output_root / split / label
                target_dir.mkdir(parents=True, exist_ok=True)
                crop_name = f"{xml_path.stem}_{object_index:02d}_{label}.png"
                crop_path = target_dir / crop_name
                crop.save(crop_path)

                manifest_rows.append({
                    "split": split,
                    "label": label,
                    "source_image": str(image_path.as_posix()),
                    "source_xml": str(xml_path.as_posix()),
                    "object_index": object_index,
                    "bbox": f"{xmin},{ymin},{xmax},{ymax}",
                    "crop_path": str(crop_path.as_posix()),
                })

    manifest_path = output_root / "manifest.csv"
    output_root.mkdir(parents=True, exist_ok=True)
    fieldnames = ["split", "label", "source_image", "source_xml", "object_index", "bbox", "crop_path"]
    with manifest_path.open("w", newline="", encoding="utf-8") as manifest:
        writer = csv.DictWriter(manifest, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(manifest_rows)

    sample_path = create_sample_grid(output_root, manifest_rows)
    return manifest_rows, errors, manifest_path, sample_path


def main():
    parser = argparse.ArgumentParser(description="Crop dan preprocessing dataset dadu Pascal VOC")
    parser.add_argument("--dataset", default="dataset")
    parser.add_argument("--output", default="preprocessed")
    parser.add_argument("--image-size", type=int, default=32)
    parser.add_argument("--padding", type=int, default=2)
    parser.add_argument("--min-crop", type=int, default=32)
    args = parser.parse_args()

    rows, errors, manifest_path, sample_path = preprocess_dataset(
        Path(args.dataset), Path(args.output), args.image_size, args.padding, args.min_crop
    )

    print(f"Crops dibuat: {len(rows)}")
    print(f"Manifest: {manifest_path.resolve()}")
    if sample_path:
        print(f"Sample visualization: {sample_path.resolve()}")

    for split in ("train", "valid", "test"):
        count = sum(row["split"] == split for row in rows)
        print(f"{split}: {count} crops")

    if errors:
        print(f"Errors: {len(errors)}")
        for error in errors:
            print("ERROR:", error)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
