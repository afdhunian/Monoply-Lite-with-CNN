
import os
from collections import Counter

ROOT = "dataset_backup/training"

print("=" * 55)
print("TRAINING DATASET INSPECTION")
print("=" * 55)

if not os.path.exists(ROOT):
    print("Folder training tidak ditemukan!")
else:
    extension_count = Counter()
    total_files = 0

    for current, dirs, files in os.walk(ROOT):

        print("\nFolder:", current)

        for filename in sorted(files):
            total_files += 1

            ext = os.path.splitext(filename)[1].lower()
            extension_count[ext] += 1

            print("  ", filename)

    print("\n" + "=" * 55)
    print("SUMMARY")
    print("=" * 55)

    print("Total files:", total_files)

    for ext, count in sorted(extension_count.items()):
        print(f"{ext or '[no extension]'}: {count}")
