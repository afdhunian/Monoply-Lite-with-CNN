import argparse
import hashlib
import os
import sys
import xml.etree.ElementTree as ET
from collections import Counter, defaultdict
from pathlib import Path

from PIL import Image, UnidentifiedImageError


VALID_CLASSES = {str(value) for value in range(1, 7)}
IMAGE_EXTENSIONS = {".jpg", ".jpeg", ".png", ".bmp"}


def file_sha256(path):
    digest = hashlib.sha256()
    with path.open("rb") as source:
        for chunk in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def find_image(split_dir, xml_name, root):
    candidates = []
    declared = root.findtext("filename")
    if declared:
        candidates.append(split_dir / declared)
        candidates.append(split_dir / Path(declared).name)
    candidates.append(split_dir / (Path(xml_name).stem + ".jpg"))
    candidates.append(split_dir / (Path(xml_name).stem + ".png"))

    for candidate in candidates:
        if candidate.is_file():
            return candidate
    return None


def validate_dataset(dataset_root):
    report = []
    errors = []
    split_summaries = {}
    hash_locations = defaultdict(list)

    report.append("MONOPOLY LITE - DATASET VALIDATION REPORT")
    report.append("=" * 55)

    for split in ("train", "valid", "test"):
        split_dir = dataset_root / split
        report.append(f"\n[{split.upper()}]")

        if not split_dir.is_dir():
            message = f"Missing split directory: {split_dir}"
            errors.append(message)
            report.append("ERROR: " + message)
            continue

        xml_files = sorted(split_dir.glob("*.xml"))
        image_files = sorted(
            path for path in split_dir.iterdir()
            if path.suffix.lower() in IMAGE_EXTENSIONS
        )
        matched_xml = set()
        class_counts = Counter()
        object_count = 0
        multi_dice_images = 0
        missing_images = 0
        malformed_xml = 0
        invalid_objects = 0

        for xml_path in xml_files:
            try:
                root = ET.parse(xml_path).getroot()
            except (ET.ParseError, OSError) as exc:
                malformed_xml += 1
                errors.append(f"{xml_path}: XML tidak valid: {exc}")
                continue

            image_path = find_image(split_dir, xml_path.name, root)
            if image_path is None:
                missing_images += 1
                errors.append(f"{xml_path}: gambar yang direferensikan tidak ditemukan")
                continue

            matched_xml.add(image_path.name)
            try:
                with Image.open(image_path) as image:
                    image.load()
                    width, height = image.size
            except (UnidentifiedImageError, OSError) as exc:
                invalid_objects += 1
                errors.append(f"{image_path}: gambar tidak dapat dibaca: {exc}")
                continue

            hash_locations[file_sha256(image_path)].append(str(image_path))
            objects = root.findall("object")
            if len(objects) > 1:
                multi_dice_images += 1

            if not objects:
                invalid_objects += 1
                errors.append(f"{xml_path}: tidak ada annotation object")

            for obj_index, obj in enumerate(objects, start=1):
                label = obj.findtext("name")
                box = obj.find("bndbox")
                if label not in VALID_CLASSES:
                    invalid_objects += 1
                    errors.append(f"{xml_path}: object {obj_index} memiliki label tidak valid '{label}'")
                else:
                    class_counts[label] += 1

                if box is None:
                    invalid_objects += 1
                    errors.append(f"{xml_path}: object {obj_index} tidak memiliki bndbox")
                    continue

                try:
                    xmin = float(box.findtext("xmin"))
                    ymin = float(box.findtext("ymin"))
                    xmax = float(box.findtext("xmax"))
                    ymax = float(box.findtext("ymax"))
                except (TypeError, ValueError):
                    invalid_objects += 1
                    errors.append(f"{xml_path}: object {obj_index} memiliki koordinat tidak valid")
                    continue

                valid = (0 <= xmin < xmax <= width and 0 <= ymin < ymax <= height)
                if not valid:
                    invalid_objects += 1
                    errors.append(
                        f"{xml_path}: object {obj_index} bbox ({xmin},{ymin},{xmax},{ymax}) "
                        f"di luar atau melewati batas {width}x{height}"
                    )

                object_count += 1

        unmatched_images = [
            path.name for path in image_files
            if path.name not in matched_xml
        ]
        if unmatched_images:
            errors.append(
                f"{split_dir}: {len(unmatched_images)} gambar tidak memiliki XML: "
                + ", ".join(sorted(unmatched_images)[:10])
            )

        summary = {
            "images": len(image_files),
            "xml_files": len(xml_files),
            "objects": object_count,
            "multi_dice_images": multi_dice_images,
            "missing_images": missing_images,
            "malformed_xml": malformed_xml,
            "invalid_objects": invalid_objects,
            "unmatched_images": len(unmatched_images),
            "class_counts": dict(sorted(class_counts.items(), key=lambda item: int(item[0]))),
        }
        split_summaries[split] = summary

        report.append(f"Images: {summary['images']}")
        report.append(f"XML files: {summary['xml_files']}")
        report.append(f"Annotated objects: {summary['objects']}")
        report.append(f"Images with multiple dice: {summary['multi_dice_images']}")
        report.append(f"Missing images: {summary['missing_images']}")
        report.append(f"Malformed XML: {summary['malformed_xml']}")
        report.append(f"Invalid objects/items: {summary['invalid_objects']}")
        report.append(f"Images without XML: {summary['unmatched_images']}")
        report.append("Object class distribution: " + ", ".join(
            f"{label}={summary['class_counts'].get(label, 0)}"
            for label in sorted(VALID_CLASSES, key=int)
        ))

    duplicate_groups = []
    for sha, locations in hash_locations.items():
        if len(locations) > 1:
            duplicate_groups.append(locations)

    cross_split_duplicates = []
    for locations in duplicate_groups:
        splits = sorted({Path(location).parent.name for location in locations})
        if len(splits) > 1:
            cross_split_duplicates.append(locations)

    report.append("\n[DUPLICATE CHECK]")
    report.append(f"Duplicate image groups: {len(duplicate_groups)}")
    report.append(f"Cross-split duplicate groups: {len(cross_split_duplicates)}")
    for locations in cross_split_duplicates:
        report.append("  " + " | ".join(locations))
        errors.append("Cross-split duplicate detected: " + " | ".join(locations))

    report.append("\n[SUMMARY]")
    report.append(f"Status: {'FAILED' if errors else 'PASSED'}")
    report.append(f"Errors: {len(errors)}")
    for error in errors:
        report.append("ERROR: " + error)

    return report, errors, split_summaries


def main():
    parser = argparse.ArgumentParser(description="Validasi dataset Pascal VOC Monopoly Lite")
    parser.add_argument("--dataset", default="dataset", help="Root dataset yang berisi train/valid/test")
    parser.add_argument("--report", default="dataset_report.txt", help="File laporan teks")
    args = parser.parse_args()

    dataset_root = Path(args.dataset)
    report, errors, _ = validate_dataset(dataset_root)

    report_path = Path(args.report)
    report_path.write_text("\n".join(report) + "\n", encoding="utf-8")

    print("\n".join(report))
    print(f"\nLaporan ditulis ke: {report_path.resolve()}")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
