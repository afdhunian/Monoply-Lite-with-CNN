# exported_weight_ke2

Paket kuantisasi INT8 yang dipakai hardware.

## File ROM (hex, `$readmemh`)

| File | Isi |
|---|---|
| `conv1_w.mem` / `conv1_b.mem` | Bobot/bias conv1 |
| `conv2_w.mem` / `conv2_b.mem` | Bobot/bias conv2 |
| `conv3_w.mem` / `conv3_b.mem` | Bobot/bias conv3 |
| `dense_w.mem` / `dense_b.mem` | Bobot/bias dense |
| `params.vh` | `IMG_SIZE`, channel, multiplier/shift requant, `MARGIN_THRESH` |

## Metrik dan kuantisasi

| File | Isi |
|---|---|
| `metrics.json` | n_train 734, n_val 131, n_test 99; acc float = acc INT8 = **89.90%**; accepted 81.82%; acc on accepted 93.83% |
| `quant_params.json` | Skala dan pasangan `mult`/`shift` tiap layer |
| `model_float.keras` | Checkpoint float terkait ekspor ini |

## Vektor uji RTL

`test_images.mem`, `test_labels.mem`, `test_logits.mem` / `test_logits.txt`, `test_pred_int8.mem` — referensi parity Python vs Verilog.

Catatan: angka 89.90% di `metrics.json` berasal dari set crop lama (99 sampel). Evaluasi training ulang terbaru (134 crop, akurasi **93.28%**) ada di [`../../report/evaluation_output/`](../../report/evaluation_output/readme.md).
