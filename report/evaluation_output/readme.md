# evaluation_output

Evaluasi `best_model.keras` pada **134** crop test.

![Confusion matrix](confusion_matrix.png)

| Metrik | Nilai |
|---|---|
| Accuracy | 0.9328 |
| Macro precision / recall / F1 | 0.9425 / 0.9443 / 0.9416 |
| Inference mean / median / P95 (ms) | 55.08 / 51.08 / 71.29 |

| Kelas | Precision | Recall | F1 | Support |
|---|---:|---:|---:|---:|
| 1 | 1.0000 | 1.0000 | 1.0000 | 21 |
| 2 | 1.0000 | 1.0000 | 1.0000 | 15 |
| 3 | 0.9545 | 1.0000 | 0.9767 | 21 |
| 4 | 1.0000 | 0.9130 | 0.9545 | 23 |
| 5 | 0.7692 | 0.9091 | 0.8333 | 22 |
| 6 | 0.9310 | 0.8438 | 0.8852 | 32 |

File: `evaluation_report.json`, `classification_report.txt`, `confusion_matrix.png`.
