# UAS Data Warehouse - Apotek Ritel IRPD (BigQuery + Looker Studio)

Dataset: IRPD, Mendeley Data (CC BY 4.0), DOI 10.17632/w6zjtdjk9m.2 - wajib disitasi di laporan.

## Urutan menjalankan
1. Buat project BigQuery Sandbox. Find-replace `YOUR_PROJECT` di semua file dengan Project ID kamu.
2. `00_setup_datasets.sql`
3. Download dataset dari Mendeley, upload 4 CSV ke dataset `bronze` (lihat `01_bronze_checks.sql`).
4. `01_bronze_checks.sql` -> cocokkan nama kolom, sesuaikan `02_silver_build.sql` (baris bertanda GANTI).
5. Jalankan `02` sampai `08` berurutan.
6. Looker Studio: sumber data = tabel `gold.*` (bukan bronze/silver).

## Pemetaan ke rubrik
| Materi | File | Bukti demo |
|---|---|---|
| Mg 9 ETL CDC | 03 | jalankan MERGE, tunjukkan n_unik = n (tanpa duplikat), jalankan ulang hasil sama |
| Mg 10 Optimasi | 04 | bytes processed Q-A vs Q-B, hitung persen penghematan |
| Mg 11 Medallion | 00, 02, 05 | tiga dataset bronze/silver/gold di Explorer |
| Mg 12 Keamanan | 06 | tabel asli vs `secure.v_sales_masked`, tab Lineage |
| Mg 13 OLAP | 07 | ROLLUP + RANK/LAG |
| Mg 14 ML & BI | 08 + dashboard | hasil ML.EVALUATE + dashboard |

## Dashboard Looker Studio (minimal 2 halaman, akses publik)
- Halaman 1 "Ringkasan Penjualan" (sumber `gold.sales_daily`): scorecard revenue, scorecard jumlah baris, time series revenue per hari, bar chart revenue per kategori, tabel detail + filter tanggal dan kategori. Batasi 4-6 grafik.
- Halaman 2 "Prediksi" (sumber `gold.forecast_30d` dan `gold.hasil_prediksi`): garis forecast + batas bawah/atas, bar chart rata-rata `prob_high_value` per kategori, scorecard akurasi (isi dari hasil ML.EVALUATE).
- Share > aktifkan "Anyone with the link can view", salin link untuk Eldiru.

## Persiapan Q&A (jawaban singkat)
- Kenapa partisi pada `day_idx`? Query analitik selalu memfilter rentang waktu, jadi hanya partisi terkait yang dibaca. Integer range dipilih agar aman dari kedaluwarsa partisi di Sandbox.
- Cegah duplikasi? `MERGE` dengan kunci `sale_id`, staging di-dedup `QUALIFY ROW_NUMBER()`, update hanya bila `record_hash` berubah.
- Sembunyikan email dari magang? View `secure.v_sales_masked` + authorized view, magang hanya punya akses ke dataset `secure`.
- Keputusan bisnis dari ML? Forecast revenue 30 hari untuk perencanaan stok; model nilai tinggi untuk memprioritaskan kategori/shift yang menyumbang transaksi besar.

## Catatan jujur untuk laporan
- Tabel di Sandbox kedaluwarsa 60 hari. Simpan skrip ini, jalankan ulang bila perlu.
- Email dan telepon di `dim_staff` sintetis (dataset asli tidak memiliki PII jenis itu).
- CDC adalah simulasi (80% data awal + 20% data baru + 500 koreksi), bukan perubahan asli dari sumber.
- Silver dibangun dari `sales_processed` (hasil pembersihan penulis dataset); `sales_raw` tetap disimpan di Bronze untuk jejak data.
- Isi angka akurasi, ROC AUC, bytes processed dari hasil run kamu sendiri. Jangan memakai angka karangan.
- Kuota Sandbox 1 TB/bulan: dataset ini kecil sehingga aman.
