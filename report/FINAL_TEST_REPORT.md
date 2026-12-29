# FINAL_TEST_REPORT.md

## Status

Implementasi software telah mencakup validasi dataset, preprocessing, training, evaluasi, deteksi, klasifikasi, kamera, dan adapter game. Pengujian kamera fisik dan board FPGA belum dapat dilakukan pada workspace ini.

## Hasil Aktual

### Dataset

- Train: 100 gambar, 670 object annotations
- Valid: 20 gambar, 132 object annotations
- Test: 20 gambar, 134 object annotations
- Missing XML/image: 0
- Invalid labels/bounding boxes: 0
- Cross-split duplicates: 0

### Preprocessing

- Total crop: 936
- Train: 670
- Valid: 132
- Test: 134
- Crop verification: semua 32x32 grayscale
- Manifest: `preprocessed/manifest.csv`
- Sample: `preprocessed/sample_crops.png`

### Training

- Checkpoint: `training_output/dice_cnn_20261224_161605/best_model.keras`
- Epoch dihentikan: 38
- Best validation accuracy: 98.48%
- Training/test data tidak dicampur lintas split

### Test Evaluation

- Test samples: 134
- Accuracy: 93.28%
- Macro precision: 94.25%
- Macro recall: 94.43%
- Macro F1: 94.16%
- Mean inference: 55.082 ms
- Median inference: 51.083 ms
- P95 inference: 71.289 ms

Per-class concern:

- Class 1: 100% precision/recall
- Class 2: 100% precision/recall
- Class 3: 95.45% precision, 100% recall
- Class 4: 100% precision, 91.30% recall
- Class 5: 76.92% precision, 90.91% recall
- Class 6: 93.10% precision, 84.38% recall

Confusion matrix: `evaluation_output/confusion_matrix.png`

### Detection

- Ground-truth objects: 134
- Objects matched at IoU >= 0.50: 126
- Images with exact detected count: 17/20
- This is an initial traditional CV result, not camera production validation.

### Two-Crop Pipeline

- 20/20 two-crop sequences accepted confidence threshold
- 16/20 exact independent die-value sequences matched ground truth
- 4 sequences had at least one misclassification

### Game Interface

- Unit tests: 3/3 passed
- Expanded software suite: 9/9 passed across detector, two-dice inference, and game integration
- Python compile check: passed
- Verified sums: 2, 8, 11
- Verified uncertain result rejection
- Actual game engine source was not found in the inspected workspace

## Keterbatasan

1. Dataset berukuran kecil dan perlu sample overhead-camera biru tambahan.
2. Detector belum dilatih sebagai dedicated object detector.
3. Kamera fisik belum tersedia untuk test runtime.
4. Kamera belum diuji pada gerakan dice, overlap, lighting, dan background variation.
5. RTL top-level belum terintegrasi dan simulator HDL tidak tersedia.
6. Game engine aktual belum ditemukan sehingga adapter masih berupa integration contract.

## Known Test Gap

- 1+1, 1+6, 3+4, 5+6, posisi berbeda, lighting, overlap, uncertain frame, dan stable-motion camera belum dapat diuji tanpa perangkat fisik.
- Full game movement, turn management, purchasing, transaction, and balance behavior belum dapat diuji tanpa game engine source.

## Next Recommended Action

1. Collect overhead-camera images on blue tray/background.
2. Improve class 5/6 coverage and low-confidence handling.
3. Validate live detector/classifier end-to-end with a camera.
4. Connect `MonopolyDiceInterface` to the actual game engine.
5. Install Icarus Verilog or Questa and complete RTL datapath validation.
6. Export retrained model parameters only after RTL-compatible export and parity tests are established.
