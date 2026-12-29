# [BARU - 28 Desember 2026] Persiapan Sintesis Quartus RTL

## Status Lingkungan

Perbaikan Map yang sudah diterapkan:

1. `params.vh` dipindahkan ke dalam badan `cnn_top` agar `localparam` tidak menjadi global object.
2. Loop initial/reset memori besar dihapus karena melampaui batas 5000 iterasi Quartus.
3. Path `.mem` dipindahkan ke folder `weights/` agar relative path valid dari project folder.
4. Depth ROM dibulatkan ke pangkat dua: Conv1 128, Conv2 2048, Conv3 8192, Dense weight 4096, dense bias 8.

Hasil Map sebelum depth-fix: semua ROM berhasil terbaca dan elaborasi mencapai primitive, tanpa HDL file I/O error. Depth-fix masih memerlukan rerun final untuk menghasilkan resource/timing report.


Quartus belum terpasang atau belum tersedia pada `PATH` workspace saat ini. Oleh karena itu sintesis, fitter, resource usage, dan timing belum dapat dijalankan. Konfigurasi project telah disiapkan agar eksekusi dapat dilakukan dengan satu script.

## Target Hardware

- Board: Terasic DE10-Standard
- FPGA: Cyclone V `5CSXFC6D6F31C6`
- Top entity simulasi: `cnn_top`
- Clock constraint: 50 MHz / `20 ns`
- Top entity dua dadu: `two_dice_top` tersedia untuk testbench, tetapi belum dijadikan default sintesis karena meniru dua CNN penuh secara paralel/sequential

## Project Files

- `MonopolyLite.qpf`
- `MonopolyLite.qsf`
- `MonopolyLite.sdc`
- `build.tcl`
- `run_synthesis.ps1`

## Cara Menjalankan jika Quartus Sudah Terpasang

Tambahkan folder Quartus bin ke `PATH`, misalnya:

```powershell
$env:PATH = "C:\intelFPGA_lite\24.1std\quartus\bin64;" + $env:PATH
```

Lalu dari root workspace:

```powershell
powershell -ExecutionPolicy Bypass -File quartus/run_synthesis.ps1
```

Jika executable berada di lokasi lain:

```powershell
powershell -ExecutionPolicy Bypass -File quartus/run_synthesis.ps1 -QuartusBin "C:\Path\Quartus\bin64"
```

## Tahapan yang Akan Dijjalankan

1. Membuat project Quartus.
2. Menambahkan semua RTL CNN dan weight/bias ROM.
3. Menjalankan Analysis & Elaboration (`quartus_map`).
4. Menjalankan Fitter (`quartus_fit`).
5. Menjalankan Timing Analysis (`quartus_sta`).

## Laporan yang Harus Diperiksa

Setelah sintesis berhasil:

- `quartus/output/MonopolyLite.fit.summary`
- `quartus/output/MonopolyLite.sta.summary`
- `quartus/output/MonopolyLite.map.rpt`
- `quartus/output/MonopolyLite.fit.rpt`
- `quartus/output/MonopolyLite.sta.rpt`

Catat:

- Logic elements / ALMs
- Registers
- Memory blocks / M10K
- DSP blocks
- Maximum frequency
- Worst slack setup dan hold

## Risiko Sintesis

CNN top saat ini menggunakan:

- Beberapa memori array besar.
- Dua instance CNN pada `two_dice_top` bila disintesis sebagai top-level.
- Inference sequential dengan 64-bit accumulator.
- `$readmemh` weight/bias ROM.
- Initial loops untuk mengosongkan memori.

Ini dapat melampaui resource Cyclone V atau memerlukan pipeline/dataflow redesign. Nilai resource dan timing belum boleh diklaim sebelum sintesis aktual.

## Hasil yang Sudah Teruji Tanpa Quartus

- Semua RTL compile dengan Icarus Verilog.
- 16 exported test vector lulus exact.
- Test dice sum 36 kombinasi lulus dan menghasilkan sum 2–12.
