-- Mg 9: ETL inkremental (CDC) dengan MERGE. Simulasi: batch awal = 80% data, batch baru = 20% data + koreksi.
-- 1) Tabel target (batch 1)
CREATE OR REPLACE TABLE `YOUR_PROJECT.silver.sales_cdc` AS
SELECT * FROM `YOUR_PROJECT.silver.sales`
WHERE sale_id <= (SELECT CAST(COUNT(*) * 0.8 AS INT64) FROM `YOUR_PROJECT.silver.sales`);

SELECT 'sebelum_merge' tahap, COUNT(*) n FROM `YOUR_PROJECT.silver.sales_cdc`;

-- 2) Staging (batch 2): baris baru + 500 baris lama yang "dikoreksi" (total_amount naik 10%) + 1 baris duplikat
CREATE OR REPLACE TABLE `YOUR_PROJECT.silver.stg_sales_cdc` AS
WITH n AS (SELECT COUNT(*) c FROM `YOUR_PROJECT.silver.sales`),
baru AS (SELECT s.* FROM `YOUR_PROJECT.silver.sales` s, n WHERE s.sale_id > CAST(n.c * 0.8 AS INT64)),
koreksi AS (
  SELECT * REPLACE (ROUND(total_amount * 1.10, 2) AS total_amount,
                    TO_HEX(MD5(CONCAT(IFNULL(CAST(quantity AS STRING),''),'|',IFNULL(CAST(ROUND(total_amount*1.10,2) AS STRING),''),'|',IFNULL(product_name,'')))) AS record_hash)
  FROM `YOUR_PROJECT.silver.sales_cdc` ORDER BY sale_id LIMIT 500
),
gabung AS (SELECT * FROM baru UNION ALL SELECT * FROM koreksi UNION ALL (SELECT * FROM baru LIMIT 1))
SELECT * FROM gabung;

-- 3) MERGE idempotent: kunci = sale_id, update hanya jika isi berubah (record_hash), dedup staging dulu
MERGE `YOUR_PROJECT.silver.sales_cdc` T
USING (
  SELECT * FROM `YOUR_PROJECT.silver.stg_sales_cdc`
  QUALIFY ROW_NUMBER() OVER (PARTITION BY sale_id ORDER BY ingested_at DESC) = 1
) S
ON T.sale_id = S.sale_id
WHEN MATCHED AND T.record_hash != S.record_hash THEN
  UPDATE SET total_amount = S.total_amount, record_hash = S.record_hash, ingested_at = CURRENT_TIMESTAMP()
WHEN NOT MATCHED THEN
  INSERT ROW;

-- 4) Bukti untuk demo: jumlah baris = jumlah sale_id unik (tidak ada duplikasi), dan baris terkoreksi terlihat
SELECT 'sesudah_merge' tahap, COUNT(*) n, COUNT(DISTINCT sale_id) n_unik FROM `YOUR_PROJECT.silver.sales_cdc`;
-- Jalankan MERGE yang sama sekali lagi: hasil tidak berubah (idempotent).
