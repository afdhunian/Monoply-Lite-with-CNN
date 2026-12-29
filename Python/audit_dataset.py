
import os

ROOT = "."

IGNORE = {
    ".git",
    "nios",
    "__pycache__",
    ".venv",
    "venv"
}

print("=" * 55)
print("MONOPOLY LITE - DATASET AUDIT")
print("=" * 55)

for current, dirs, files in os.walk(ROOT):

    dirs[:] = sorted(
        d for d in dirs if d not in IGNORE
    )

    level = current.count(os.sep)
    indent = "  " * level

    print(f"{indent}[DIR] {current}")

    image_files = [
        f for f in files
        if f.lower().endswith(
            (".jpg", ".jpeg", ".png", ".bmp")
        )
    ]

    xml_files = [
        f for f in files
        if f.lower().endswith(".xml")
    ]

    if image_files:
        print(f"{indent}  Images: {len(image_files)}")

    if xml_files:
        print(f"{indent}  XML: {len(xml_files)}")
