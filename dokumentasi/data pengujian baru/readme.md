# [BARU - 28 Desember 2026] Dokumentasi Hasil Pengujian

Dokumen ini berisi visual dan ringkasan hasil implementasi terbaru. Dokumentasi lama tetap dipertahankan dan tidak diganti.

## 1. Dataset dan Preprocessing

Dataset terbaru menggunakan Roboflow Pascal VOC:

- Train: 100 gambar, 670 object annotations
- Valid: 20 gambar, 132 object annotations
- Test: 20 gambar, 134 object annotations
- Validasi: 0 object invalid
- Duplikasi lintas-split: 0
- Total crop: 936
- Ukuran crop: 32 × 32 piksel, grayscale

### [BARU] Sample Crop 32×32

![Sample Crop 32×32 Baru](<Sample Crop 32x32 Baru.png>)

## 2. Training CNN

Checkpoint terbaru disimpan pada:

`training_output/dice_cnn_20261224_161605/best_model.keras`

Hasil training:

- Epoch: 38
- Train samples: 670
- Validation samples: 132
- Validation accuracy terbaik: 98.48%
- Test samples: 134
- Test accuracy: 93.28%

## 3. Confusion Matrix

### [BARU] Confusion Matrix Baru

![Confusion Matrix Baru](<Confusion Matrix Baru.png>)

Ringkasan per kelas:

| Kelas | Precision | Recall | F1-score |
|---|---:|---:|---:|
| 1 | 1.0000 | 1.0000 | 1.0000 |
| 2 | 1.0000 | 1.0000 | 1.0000 |
| 3 | 0.9545 | 1.0000 | 0.9767 |
| 4 | 1.0000 | 0.9130 | 0.9545 |
| 5 | 0.7692 | 0.9091 | 0.8333 |
| 6 | 0.9310 | 0.8438 | 0.8852 |

## 4. Deteksi Dua Dadu

Pipeline implementasi:

1. Deteksi lokasi dadu menggunakan OpenCV.
2. Potong masing-masing dice crop.
3. Klasifikasikan menjadi angka 1–6.
4. Tolak prediksi dengan confidence rendah.
5. Hitung jumlah dua dadu.

Hasil pengujian detector:

- 126 dari 134 object matched pada IoU ≥ 0.50.
- 17 dari 20 gambar memiliki jumlah deteksi yang tepat.
- 20 dari 20 pasangan ground-truth diterima confidence threshold.
- 16 dari 20 urutan dua dadu cocok dengan ground truth.

## 5. Game Interface

Interface menghitung:

`movement = dice_1 + dice_2`

Pengujian unit:

- 3 test Monopoly interface lulus.
- 9 test software lengkap lulus.
- Compile Python lulus.

## 6. Keterbatasan

- Kamera fisik belum diuji.
- Game engine aktual belum ditemukan pada workspace.
- RTL top-level belum terintegrasi penuh.
- Simulator HDL belum tersedia.
- Kamera overhead biru dan pengujian lighting/overlap masih membutuhkan perangkat fisik.

## 7. Artefak Lengkap

- [Laporan Test Final](../../FINAL_TEST_REPORT.md)
- [Hasil Evaluasi JSON](../../evaluation_output/evaluation_report.json)
- [Classification Report](../../evaluation_output/classification_report.txt)
- [Status Progress](../../PROGRESS.md)
- [Dokumentasi Hasil Baru Lengkap](../NEW_TEST_RESULTS.md)

