# exported_weights

Dump bobot dan bias per layer dalam file teks (eksperimen ekspor pertama, belum format ROM hex).

| File | Layer |
|---|---|
| `layer_2_conv2d_weights.txt` / `layer_2_conv2d_biases.txt` | Conv1 |
| `layer_4_conv2d_1_weights.txt` / `layer_4_conv2d_1_biases.txt` | Conv2 |
| `layer_6_conv2d_2_weights.txt` / `layer_6_conv2d_2_biases.txt` | Conv3 |
| `layer_9_dense_weights.txt` / `layer_9_dense_biases.txt` | Dense tersembunyi (jika ada pada model lama) |
| `layer_11_dense_1_weights.txt` / `layer_11_dense_1_biases.txt` | Dense keluaran |

Untuk implementasi FPGA, pakai folder [`../exported_weight_ke2/`](../exported_weight_ke2/README.md).
