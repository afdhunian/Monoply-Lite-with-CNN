
import os
import xml.etree.ElementTree as ET
from collections import Counter

DATASET = "dataset_backup/sample"

print("=" * 60)
print("MONOPOLY LITE - ANNOTATION CHECK")
print("=" * 60)

label_count = Counter()
valid_xml = 0
invalid_xml = 0

for filename in sorted(os.listdir(DATASET)):

    if not filename.lower().endswith(".xml"):
        continue

    path = os.path.join(DATASET, filename)

    try:
        tree = ET.parse(path)
        root = tree.getroot()

        image_name = root.findtext("filename", "Unknown")

        objects = root.findall("object")

        print(f"\nFile: {filename}")
        print(f"Image: {image_name}")
        print(f"Objects: {len(objects)}")

        for obj in objects:

            label = obj.findtext("name", "Unknown")
            bbox = obj.find("bndbox")

            label_count[label] += 1

            if bbox is not None:
                xmin = bbox.findtext("xmin")
                ymin = bbox.findtext("ymin")
                xmax = bbox.findtext("xmax")
                ymax = bbox.findtext("ymax")

                print(
                    f"  Label: {label} | "
                    f"Box: {xmin},{ymin},{xmax},{ymax}"
                )
            else:
                print(f"  Label: {label} | Bounding box missing")

        valid_xml += 1

    except Exception as e:
        invalid_xml += 1
        print(f"\nERROR: {filename}: {e}")

print("\n" + "=" * 60)
print("SUMMARY")
print("=" * 60)

print("Valid XML:", valid_xml)
print("Invalid XML:", invalid_xml)
print("Label distribution:")

for label, count in sorted(label_count.items()):
    print(f"{label}: {count}")

print("\nTotal annotated objects:", sum(label_count.values()))
