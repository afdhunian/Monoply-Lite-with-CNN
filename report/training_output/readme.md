# training_output

Hasil training run `dice_cnn_20261224_161605` (seed 42, input 32×32, batch 32, LR 0.001).

| File | Isi |
|---|---|
| `training_summary.json` | train 670, valid 132, **best val acc 98.48%**, best epoch 18 |
| `training_log.csv` | Akurasi/loss/LR per epoch (38 baris data) |
| `best_model.keras` | Checkpoint terbaik (dipakai evaluasi) |
| `final_model.keras` | Model akhir training |
| `original_weights_backup.txt` | Catatan backup bobot lama |

Early stopping: val accuracy puncak di epoch 18, training berhenti di epoch 38.
