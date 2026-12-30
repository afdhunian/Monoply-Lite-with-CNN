# Python

Skrip dan notebook untuk dataset, training CNN, evaluasi, deteksi dua dadu, kamera, dan jembatan ke game.

## Notebook

| File | Isi |
|---|---|
| `monopoly lite.ipynb` | Eksperimen awal CNN dadu |
| `Training_CNN_Dadu_Monopoly_Lite_ ke2.ipynb` | Training ke-2, kuantisasi INT8, ekspor bobot `.mem` |

## Pipeline data dan model

| File | Fungsi |
|---|---|
| `validate_dataset.py` | Cek XML, bbox, duplikat lintas-split |
| `check_annotation.py` | Inspeksi anotasi |
| `audit_dataset.py` | Audit isi dataset |
| `preprocess_dataset.py` | Crop 32×32 grayscale + manifest |
| `model.py` | Arsitektur CNN Keras (input 32×32, 6 kelas) |
| `train.py` | Training dengan early stopping; checkpoint `best_model.keras` |
| `evaluate.py` | Akurasi, classification report, confusion matrix |
| `inspect_training.py` | Ringkasan log training |
| `rtl_parity_check.py` | Bandingkan inferensi INT8 Python vs referensi RTL |

## Deteksi, kamera, game

| File | Fungsi |
|---|---|
| `dice_detector.py` | Deteksi lokasi dadu (OpenCV) |
| `dice_classifier.py` | Klasifikasi crop 1–6 |
| `two_dice_inference.py` | Dua crop → dua angka → jumlah langkah |
| `camera.py` | Capture kamera |
| `live_inference.py` | Inferensi live + cek frame stabil |
| `monopoly_integration.py` | Adapter `movement = dice_1 + dice_2` |

## Unit test

| File | Cakupan |
|---|---|
| `test_detector.py` | Detector |
| `test_two_dice_inference.py` | Pipeline dua dadu |
| `test_monopoly_integration.py` | Interface game |

Hasil uji software tercatat di [`../TEST_REPORT.md`](../TEST_REPORT.md) (9/9 lulus pada suite yang dijalankan).
