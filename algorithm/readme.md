# algorithm

Folder ekspor parameter CNN dari Python ke bentuk yang bisa dibaca manusia dan yang dipakai RTL.

| Subfolder | Isi |
|---|---|
| [`exported_weights/`](exported_weights/README.md) | Bobot/bias lapisan dalam format teks (eksperimen awal) |
| [`exported_weight_ke2/`](exported_weight_ke2/README.md) | Ekspor INT8 untuk hardware: `.mem`, `params.vh`, metrik, vektor uji |

Bobot yang **dipakai Verilog/Quartus** adalah salinan dari `exported_weight_ke2` di `verilog/weights/` dan `quartus/weights/`.

