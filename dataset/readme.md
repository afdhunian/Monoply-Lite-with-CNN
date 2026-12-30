# dataset

Dataset dadu beranotasi **Pascal VOC** (gambar + XML), split resmi train/valid/test. Tidak dicampur antar split.

| Split | Folder | Gambar | XML (objek) |
|---|---|---:|---|
| Latih | [`train/`](train/readme.md) | 100 | 100 file XML, 670 objek |
| Validasi | [`valid/`](valid/readme.md) | 20 | 20 file XML, 132 objek |
| Uji | [`test/`](test/readme.md) | 20 | 20 file XML, 134 objek |

Validasi kualitas (dari laporan uji): 0 file hilang, 0 bbox invalid, 0 duplikat lintas-split.

Preprocessing crop 32×32 menghasilkan **936** sampel. Skrip: [`../Python/preprocess_dataset.py`](../Python/preprocess_dataset.py). Contoh visual crop: [`../dokumentasi/data pengujian baru/`](../dokumentasi/data%20pengujian%20baru/readme.md).
