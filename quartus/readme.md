# quartus

Project Intel Quartus Prime untuk mensintesis `cnn_top` ke Cyclone V DE10-Standard (`5CSXFC6D6F31C6`).

## File project

| File | Fungsi |
|---|---|
| `MonopolyLite.qpf` / `.qsf` / `.sdc` | Project, assignment, constraint clock 50 MHz |
| `build.tcl` / `run_synthesis.ps1` | Map → Fit → STA |
| `QUARTUS_SYNTHESIS.md` | Catatan persiapan sintesis |
| [`weights/`](weights/readme.md) | `.mem` relative path dari folder project |
| [`output/`](output/readme.md) | Laporan map/fit/sta **terbaru** |
| `db/` , `incremental_db/` | Cache Quartus (hasil tool, bukan sumber desain) |

Jalankan:

```powershell
powershell -ExecutionPolicy Bypass -File quartus/run_synthesis.ps1
```

## Hasil sintesis (29 Desember 2026, Quartus 25.1std Lite)

| Resource | Nilai |
|---|---|
| ALM | 1,436 / 41,910 (**3%**) |
| Register | 1,153 |
| Memory bits | 228,672 (**4%**) |
| RAM blocks | 31 / 553 (**6%**) |
| DSP | 17 / 112 (**15%**) |
| Fmax (slow 85 °C) | 47.11 MHz |
| Fmax (slow 0 °C) | 45.69 MHz |
| Setup slack terburuk | −1.889 ns (50 MHz belum close) |
| Hold slack terburuk | positif (aman) |
