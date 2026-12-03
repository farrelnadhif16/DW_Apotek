-- LANGKAH MANUAL (BigQuery Console > bronze > Create table > Upload):
--   sales_raw.csv      -> bronze.sales_raw       (Auto detect schema, header rows to skip = 1)
--   stock_raw.csv      -> bronze.stock_raw
--   sales_processed.csv-> bronze.sales_processed
--   stock_processed.csv-> bronze.stock_processed
-- Catatan: upload lokal maksimal 100 MB. Jika file lebih besar, bagi dengan `split -l 200000` lalu append
-- beberapa kali ke tabel yang sama, atau taruh di Google Drive dan buat external table.

-- 1) WAJIB dijalankan: lihat nama kolom asli, lalu cocokkan dengan 02_silver_build.sql
SELECT table_name, column_name, data_type
FROM `YOUR_PROJECT.bronze.INFORMATION_SCHEMA.COLUMNS`
WHERE table_name IN ('sales_processed','sales_raw')
ORDER BY table_name, ordinal_position;

-- 2) Cek jumlah baris (bandingkan dengan deskripsi dataset: raw 649.656, processed 627.389)
SELECT 'sales_raw' t, COUNT(*) n FROM `YOUR_PROJECT.bronze.sales_raw`
UNION ALL SELECT 'sales_processed', COUNT(*) FROM `YOUR_PROJECT.bronze.sales_processed`
UNION ALL SELECT 'stock_raw', COUNT(*) FROM `YOUR_PROJECT.bronze.stock_raw`
UNION ALL SELECT 'stock_processed', COUNT(*) FROM `YOUR_PROJECT.bronze.stock_processed`;
