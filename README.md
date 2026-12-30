# Monopoly Lite with CNN Dice Recognition on FPGA

**Permainan Monopoly digital berbasis FPGA dengan pengenalan dadu menggunakan Convolutional Neural Network (CNN).**

![FPGA](https://img.shields.io/badge/Platform-FPGA-blue?style=flat-square)
![Verilog](https://img.shields.io/badge/Language-Verilog-green?style=flat-square)
![CNN](https://img.shields.io/badge/AI-CNN-orange?style=flat-square)
![DE10 Standard](https://img.shields.io/badge/Board-DE10--Standard-purple?style=flat-square)
![Quartus](https://img.shields.io/badge/Quartus-25.1std-lightgrey?style=flat-square)

---

## 1. Ringkasan Proyek

Sistem ini mengenali nilai dadu fisik (kelas **1–6**) dari citra grayscale **32 × 32**, lalu memakai hasil klasifikasi untuk logika permainan Monopoly Lite di FPGA.

Alur kerja:

1. Citra dadu diambil (kamera / frame uji).
2. Objek dadu dideteksi, dipotong, dan dinormalisasi.
3. CNN (Python untuk training; Verilog INT8 untuk inferensi hardware) mengklasifikasikan angka.
4. Dua dadu dijumlahkan menjadi langkah pemain.
5. Hasil disiapkan untuk game logic dan tampilan VGA pada board **Terasic DE10-Standard** (Cyclone V SoC).

| Item | Keterangan |
|---|---|
| Nama proyek | Monopoly Lite with CNN |
| Board | Terasic DE10-Standard |
| FPGA | Cyclone V SoC `5CSXFC6D6F31C6` |
| HDL | Verilog |
| Training | Python / TensorFlow–Keras |
| Kuantisasi | INT8 weight, UINT8 aktivasi |
| Input CNN | Grayscale 32 × 32 |
| Kelas | 6 (mata dadu 1–6) |
| Top sintesis Quartus | `cnn_top` |
| Status | CNN, ekspor bobot, RTL, simulasi, dan sintesis Quartus sudah ada; uji kamera fisik + game VGA di board masih tahap integrasi |

Laporan PDF: [Final Project Report](dokumentasi/Final%20Project%20Report.pdf)

---

## 2. Hasil Terbaru (ringkasan)

Sumber: `report/training_output`, `report/evaluation_output`, dan `quartus/output` (sintesis 29 Desember 2026).

### 2.1 Dataset Roboflow (Pascal VOC)

| Split | Gambar | Anotasi objek |
|---|---:|---:|
| Train | 100 | 670 |
| Valid | 20 | 132 |
| Test | 20 | 134 |
| **Total crop 32×32** | | **936** |
| XML/gambar hilang | 0 | |
| Label/bbox invalid | 0 | |
| Duplikat lintas-split | 0 | |

### 2.2 Training CNN (run `dice_cnn_20261224_161605`)

| Metrik | Nilai |
|---|---|
| Epoch dijalankan | 38 (early stopping; best epoch **18**) |
| Train samples | 670 |
| Validation samples | 132 |
| **Best validation accuracy** | **98.48%** |
| Learning rate awal | 0.001 (turun ke 0.0005 di akhir) |
| Checkpoint | `report/training_output/best_model.keras` |

### 2.3 Evaluasi test set (134 crop)

| Metrik | Nilai |
|---|---|
| **Accuracy** | **93.28%** |
| Macro precision | 94.25% |
| Macro recall | 94.43% |
| Macro F1 | 94.16% |
| Inference mean / median / P95 | 55.08 / 51.08 / 71.29 ms |

| Kelas | Precision | Recall | F1 | Support |
|---|---:|---:|---:|---:|
| 1 | 1.0000 | 1.0000 | 1.0000 | 21 |
| 2 | 1.0000 | 1.0000 | 1.0000 | 15 |
| 3 | 0.9545 | 1.0000 | 0.9767 | 21 |
| 4 | 1.0000 | 0.9130 | 0.9545 | 23 |
| 5 | 0.7692 | 0.9091 | 0.8333 | 22 |
| 6 | 0.9310 | 0.8438 | 0.8852 | 32 |

Kesalahan utama: kelas **5 vs 6** (5 sampel kelas 6 diprediksi 5; 2 sampel kelas 5 diprediksi 6).

### 2.4 Pipeline dua dadu (software)

| Uji | Hasil |
|---|---|
| Objek matched IoU ≥ 0.50 | 126 / 134 |
| Gambar dengan jumlah deteksi tepat | 17 / 20 |
| Pasangan lolos confidence | 20 / 20 |
| Urutan dua dadu cocok ground truth | 16 / 20 |
| Unit test game interface | 3/3 |
| Suite software (detector + two-dice + integrasi) | 9/9 |

### 2.5 Eksperimen kuantisasi sebelumnya (dataset crop lama)

| Metrik | Float | INT8 |
|---|---:|---:|
| Test samples | 99 | 99 |
| Accuracy | 89.90% | 89.90% |
| Accepted (margin) | 81.82% | 81.82% |
| Accuracy on accepted | 93.83% | 93.83% |

Kuantisasi INT8 **tidak menurunkan akurasi** pada set uji tersebut.

### 2.6 Sintesis Quartus Prime 25.1std (top `cnn_top`)

| Resource | Dipakai | Tersedia | Utilisasi |
|---|---:|---:|---:|
| ALM | 1,436 | 41,910 | 3% |
| Register | 1,153 | — | — |
| Pin | 251 | 499 | 50% |
| Block memory bits | 228,672 | 5,662,720 | 4% |
| RAM blocks (M10K) | 31 | 553 | 6% |
| DSP | 17 | 112 | 15% |

| Timing (constraint 50 MHz / 20 ns) | Nilai |
|---|---|
| Fmax Slow 1100 mV 85 °C | 47.11 MHz |
| Fmax Slow 1100 mV 0 °C | 45.69 MHz |
| Setup slack terburuk | −1.889 ns |
| Hold slack terburuk | +0.121 ns |

Desain **muat di Cyclone V** dengan utilisasi rendah. Constraint 50 MHz belum tertutup (setup negatif); Fmax sekitar **45.7–47.1 MHz**. Hold path sudah aman.

---

## 3. Arsitektur Sistem

```text
Dadu fisik / frame uji
        |
        v
   Kamera / dataset
        |
        v
  Deteksi + crop 32x32
        |
        v
     CNN INT8
  (Python atau FPGA)
        |
        v
  Kelas 1-6 (+ jumlah 2 dadu)
        |
        v
   Game logic FPGA
        |
        v
     VGA (rancangan)
```

### Arsitektur CNN (hardware)

1. Input 32 × 32 grayscale  
2. Conv1: 8 filter 3×3 → ReLU + quant → MaxPool  
3. Conv2: 16 filter 3×3 → ReLU + quant → MaxPool  
4. Conv3: 32 filter 3×3 → ReLU + quant  
5. Flatten 512  
6. Dense → 6 logit  
7. Argmax → kelas 0..5 (mata dadu 1..6)  
8. Margin top-1 vs top-2 (`MARGIN_THRESH = 20943`) untuk menolak prediksi tidak yakin  

---

## 4. Dataset dan Preprocessing

Crop grayscale 32×32 dari bounding box Pascal VOC (padding kotak agar aspek rasio dadu terjaga).

![Sample crop 32x32](dokumentasi/data%20pengujian%20baru/Sample%20Crop%2032x32%20Baru.png)

*Gambar 1. Contoh crop dadu 32×32 setelah preprocessing (data pengujian terbaru).*

Folder dataset: [`dataset/`](dataset/readme.md) (`train/`, `valid/`, `test/`).

---

## 5. Training CNN

Kurva akurasi dan loss dari eksperimen training (dokumentasi visual):

![Kurva training CNN](dokumentasi/training_results/hasil%20training%20cnn.png)

*Gambar 2. Akurasi dan loss training vs validasi.*

Training Roboflow (mAP) — screenshot 24 Desember 2026:

![Roboflow mAP](dokumentasi/training%20roboflow/WhatsApp%20Image%202026-12-24%20at%2017.07.56.jpeg)

*Gambar 3. Kurva mAP pelatihan di Roboflow.*

![Roboflow 2](dokumentasi/training%20roboflow/WhatsApp%20Image%202026-12-24%20at%2017.08.09.jpeg)
![Roboflow 3](dokumentasi/training%20roboflow/WhatsApp%20Image%202026-12-24%20at%2017.08.25.jpeg)
![Roboflow 4](dokumentasi/training%20roboflow/WhatsApp%20Image%202026-12-24%20at%2017.08.38.jpeg)

*Gambar 4–6. Dokumentasi performa dan ringkasan training Roboflow.*

Notebook dan skrip: [`Python/`](Python/README.md).

---

## 6. Evaluasi Klasifikasi (terbaru)

Confusion matrix test set **134 sampel** (akurasi 93.28%):

![Confusion matrix terbaru](dokumentasi/data%20pengujian%20baru/Confusion%20Matrix%20Baru.png)

*Gambar 7. Confusion matrix evaluasi terbaru (identik dengan `report/evaluation_output/confusion_matrix.png`).*

Salinan laporan JSON/TXT: [`report/evaluation_output/`](report/evaluation_output/readme.md).

### Perbandingan Float vs INT8 (eksperimen ke-2, 99 sampel)

**Float**

![CM float](dokumentasi/training_results_ke2/confusion_matrix_float.png)

**INT8**

![CM int8](dokumentasi/training_results_ke2/confusion_matrix_int8.png)

*Gambar 8. Pola kesalahan Float dan INT8 hampir sama; akurasi keduanya 89.90%.*

---

## 7. Mapping Kelas

Dokumentasi pemetaan label kelas dadu 1–6 ke indeks model:

![Mapping 1](dokumentasi/Mapping%20kelas/Screenshot%202026-11-18%20201211.png)
![Mapping 2](dokumentasi/Mapping%20kelas/Screenshot%202026-11-18%20201229.png)
![Mapping 3](dokumentasi/Mapping%20kelas/Screenshot%202026-11-18%20201244.png)
![Mapping 4](dokumentasi/Mapping%20kelas/Screenshot%202026-11-18%20201305.png)
![Mapping 5](dokumentasi/Mapping%20kelas/Screenshot%202026-11-18%20201354.png)
![Mapping 6](dokumentasi/Mapping%20kelas/Screenshot%202026-11-18%20201412.png)
![Mapping 7](dokumentasi/Mapping%20kelas/Screenshot%202026-11-18%20201444.png)

*Gambar 9. Proses mapping kelas (18 November 2026).*

---

## 8. Ekspor Bobot INT8 dan Hardware

### 8.1 File bobot RTL

File hex `.mem` + `params.vh` ada di [`verilog/weights/`](verilog/weights/README.md) dan salinan Quartus di [`quartus/weights/`](quartus/weights/readme.md). Sumber ekspor: [`algorithm/exported_weight_ke2/`](algorithm/exported_weight_ke2/README.md).

Dokumentasi visual ekspor:

![Bobot 1](dokumentasi/data%20hasil%20bobot/Screenshot%202026-11-18%20200758.png)
![Bobot 2](dokumentasi/data%20hasil%20bobot/Screenshot%202026-11-18%20200824.png)
![Bobot 3](dokumentasi/data%20hasil%20bobot/Screenshot%202026-11-18%20200837.png)

*Gambar 10. Tampilan parameter/bobot hasil ekspor.*

### 8.2 Waveform MAC INT8

![MAC INT8](dokumentasi/MAC%20int8%20Waveform/Screenshot%202026-11-18%20221834.png)

*Gambar 11. Simulasi waveform unit MAC INT8.*

---

## 9. Simulasi Questa / Testbench

![Questa 1](dokumentasi/Questa%20Testbanch/Screenshot%202026-11-18%20213716.png)
![Questa 2](dokumentasi/Questa%20Testbanch/Screenshot%202026-11-18%20213832.png)
![Questa 3](dokumentasi/Questa%20Testbanch/Screenshot%202026-11-18%20213905.png)
![Questa 4](dokumentasi/Questa%20Testbanch/Screenshot%202026-11-18%20213933.png)
![Questa 5](dokumentasi/Questa%20Testbanch/Screenshot%202026-11-18%20213957.png)
![Questa 6](dokumentasi/Questa%20Testbanch/Screenshot%202026-11-18%20214017.png)
![Questa 7](dokumentasi/Questa%20Testbanch/Screenshot%202026-11-18%20214636.png)

*Gambar 12. Dokumentasi simulasi Questa untuk modul CNN.*

Testbench Verilog: [`verilog/tb/`](verilog/tb/README.md) (MAC, conv, dense, pooling, ROM, `cnn_top`, two-dice, dsb.).

---

## 10. RTL Verilog

Modul di [`verilog/rtl/`](verilog/rtl/README.md):

| Modul | Fungsi |
|---|---|
| `cnn_top.v` | Top inferensi satu dadu |
| `two_dice_top.v` | Dua dadu + jumlah langkah |
| `conv_layer.v` / `conv_engine.v` | Konvolusi |
| `mac_unit.v` | Multiply-accumulate INT8 |
| `relu_quant.v` | ReLU + requantisasi |
| `maxpool.v` | Max pooling 2×2 |
| `dense_layer.v` | Fully connected |
| `image_buffer.v` | Buffer citra input |
| `weight_rom.v` / `bias_rom.v` | ROM bobot/bias dari `.mem` |
| `argmax.v` | Pilih kelas |
| `controller.v` | FSM kendali datapath |

---

## 11. Hardware dan Perangkat Lunak

| Hardware | Fungsi |
|---|---|
| Terasic DE10-Standard | Board FPGA |
| Cyclone V `5CSXFC6D6F31C6` | Device sintesis |
| Kamera | Akuisisi dadu (software path sudah ada; uji fisik belum) |
| Monitor VGA | Rancangan tampilan game |
| Dadu fisik | Input permainan |

| Software | Fungsi |
|---|---|
| Python / TensorFlow–Keras | Training, evaluasi, deteksi |
| Jupyter Notebook | Eksperimen model |
| Intel Quartus Prime 25.1std Lite | Map / Fit / STA |
| Verilog | RTL CNN |
| Questa / Icarus | Simulasi |

---

## 12. Struktur Repository

```text
Monoply-Lite-with-CNN-main/
├── README.md                 ← ringkasan proyek (file ini)
├── progress.md               ← log kemajuan
├── TEST_REPORT.md            ← laporan uji software
├── Python/                   ← training, evaluasi, kamera, integrasi
├── algorithm/                ← bobot ekspor (float text + INT8 .mem)
├── dataset/                  ← train / valid / test (gambar + XML)
├── dokumentasi/              ← foto, kurva, mapping, PDF laporan
├── verilog/                  ← rtl / tb / weights
├── quartus/                  ← project Quartus + hasil sintesis
└── report/                   ← training_output + evaluation_output
```

Setiap folder punya `README.md` / `readme.md` berisi keterangan isi folder tersebut.

---

## 13. Status Pengembangan

| No. | Tahap | Status |
|---|---|---|
| 1 | Desain sistem dan aturan game | Selesai (konsep) |
| 2 | Dataset + preprocessing 32×32 | Selesai |
| 3 | Training & evaluasi CNN | Selesai (val 98.48%, test 93.28%) |
| 4 | Ekspor bobot INT8 | Selesai |
| 5 | RTL Verilog CNN | Selesai (modular + top) |
| 6 | Testbench / simulasi | Selesai (modul + integrasi) |
| 7 | Sintesis Quartus | Selesai (resource OK; 50 MHz belum close) |
| 8 | Integrasi kamera fisik | Belum diuji di board |
| 9 | VGA game interface | Dirancang, belum di board |
| 10 | Uji sistem lengkap DE10-Standard | Belum |

Detail uji: [`TEST_REPORT.md`](TEST_REPORT.md), [`report/FINAL_TEST_REPORT.md`](report/FINAL_TEST_REPORT.md).

---

## 14. Cara Menjalankan (ringkas)

**Training / evaluasi Python** — lihat [`Python/README.md`](Python/README.md).

**Sintesis Quartus** (jika Quartus ada di `PATH`):

```powershell
powershell -ExecutionPolicy Bypass -File quartus/run_synthesis.ps1
```

Laporan yang dihasilkan: `quartus/output/MonopolyLite.fit.summary` dan `MonopolyLite.sta.summary`.

## 15. Project Report

The complete project documentation is available in the following PDF:

[**View Final Project Report**](dokumentasi/Final%20Project%20Report.pdf)

---

---
## 16. Other FPGA Projects

### NIOS V (RISC-V) SoC Design on FPGA Cyclone-V

In addition to the Monopoly Lite with CNN project, this repository also includes a separate FPGA development project focused on designing and implementing a System-on-Chip (SoC) using the NIOS V processor based on the RISC-V architecture.

The project demonstrates the development of a custom hardware peripheral using Verilog HDL to control 10 LEDs through the NIOS V processor. It covers SoC integration using Platform Designer, software development, ModelSim simulation, and hardware implementation on the Intel Cyclone-V FPGA platform.

**Project Repositories**

- [Standalone GitHub Repository](https://github.com/afdhunian/NIOS-V-RISC-V-SoC-Design-Cyclone-V) - Original repository containing the complete NIOS V project.
- [Integrated Project Folder](https://github.com/afdhunian/Monoply-Lite-with-CNN/tree/main/NIOS-V-RISC-V-SoC-Design-Cyclone-V) - NIOS V project directory within this repository.

**Video Tutorial**

[NIOS V RISC-V SoC Design on FPGA Cyclone-V – Watch on YouTube](https://youtu.be/VhNwVoe7V5U)

**Learning Materials and Technical References**

Dr. Rizki Ardianto Priramadhi, S.T., M.T.

- [Academic Profile](https://rizkia.staff.telkomuniversity.ac.id/)
- [GitHub Profile](https://github.com/rizki-ap)

---
## 17. Penulis

**Muhamad Afdhu**  
Electrical Engineering — Telkom University

*Monopoly Lite with CNN Dice Recognition on FPGA — menggabungkan AI dengan sistem digital FPGA.*
