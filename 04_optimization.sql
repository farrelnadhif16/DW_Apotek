-- Mg 10: Partition + Cluster, lalu bandingkan bytes processed.
-- Catatan Sandbox: partisi DATE lama (2023-2025) bisa terkena kedaluwarsa 60 hari. Karena itu dipakai
-- partisi INTEGER RANGE pada day_idx (0..1200 hari sejak 2023-01-01), tidak terkena aturan expiry partisi waktu.
CREATE OR REPLACE TABLE `YOUR_PROJECT.silver.sales_unoptimized` AS
SELECT * FROM `YOUR_PROJECT.silver.sales`;

CREATE OR REPLACE TABLE `YOUR_PROJECT.silver.sales_optimized`
PARTITION BY RANGE_BUCKET(day_idx, GENERATE_ARRAY(0, 1200, 1))
CLUSTER BY category, shift_period
AS SELECT * FROM `YOUR_PROJECT.silver.sales`;

-- BENCHMARK: jalankan DUA query ini, lihat "bytes processed" di kanan atas editor (sebelum Run) / tab Job information.
-- Q-A (tanpa optimasi):
SELECT category, SUM(total_amount) AS revenue
FROM `YOUR_PROJECT.silver.sales_unoptimized`
WHERE sale_date BETWEEN '2025-03-01' AND '2025-03-31' AND category = 'Obat Bebas'   -- GANTI nilai category yang ada
GROUP BY category;

-- Q-B (teroptimasi: filter pada kolom partisi day_idx + kolom cluster)
-- day_idx 2025-03-01 = DATE_DIFF('2025-03-01','2023-01-01',DAY) = 790 ; 2025-03-31 = 820
SELECT category, SUM(total_amount) AS revenue
FROM `YOUR_PROJECT.silver.sales_optimized`
WHERE day_idx BETWEEN 790 AND 820 AND category = 'Obat Bebas'                         -- GANTI nilai category
GROUP BY category;

-- Rekap bytes processed untuk laporan (ganti region-us sesuai location dataset)
SELECT job_id, creation_time, total_bytes_processed, total_bytes_billed, LEFT(query, 80) AS query_awal
FROM `region-us`.INFORMATION_SCHEMA.JOBS_BY_USER
WHERE creation_time > TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 1 HOUR)
  AND statement_type = 'SELECT' AND query LIKE '%sales_%optimized%'
ORDER BY creation_time DESC;
-- Catatan jujur: tabel ~600 ribu baris itu kecil, selisih bisa tampak kecil dalam MB. Jelaskan persentasenya di laporan.
