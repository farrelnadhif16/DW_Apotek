-- Mg 11: Silver = data bersih dari bronze.sales_processed (typed, dedup, valid).
-- PEMETAAN KOLOM: kolom di sisi KANAN "AS" harus sama dengan hasil 01_bronze_checks.sql.
-- Yang sudah pasti ada (dari dokumentasi dataset): Date, Time, Hour, ShiftPeriod, Unit, PriceTier, Cashier, Category.
-- Yang PERLU kamu cek: ProductName, Quantity, TotalPrice  -> ganti sesuai nama kolom asli.
CREATE OR REPLACE TABLE `YOUR_PROJECT.silver.sales` AS
WITH src AS (
  SELECT
    SAFE_CAST(CAST(Date AS STRING) AS DATE)          AS sale_date,
    CAST(Time AS STRING)                             AS sale_time,
    SAFE_CAST(Hour AS INT64)                         AS sale_hour,
    CAST(ShiftPeriod AS STRING)                      AS shift_period,
    CAST(Category AS STRING)                         AS category,
    CAST(ProductName AS STRING)                      AS product_name,   -- GANTI jika beda
    SAFE_CAST(Quantity AS FLOAT64)                   AS quantity,       -- GANTI jika beda
    CAST(Unit AS STRING)                             AS unit,
    CAST(PriceTier AS STRING)                        AS price_tier,
    SAFE_CAST(TotalPrice AS FLOAT64)                 AS total_amount,   -- GANTI jika beda
    CAST(Cashier AS STRING)                          AS cashier_code
  FROM `YOUR_PROJECT.bronze.sales_processed`
)
SELECT
  ROW_NUMBER() OVER (ORDER BY sale_date, sale_time, product_name, cashier_code) AS sale_id,
  *,
  EXTRACT(DAYOFWEEK FROM sale_date)                  AS day_of_week,
  DATE_DIFF(sale_date, DATE '2023-01-01', DAY)       AS day_idx,       -- dipakai untuk partisi (lihat 04)
  TO_HEX(MD5(CONCAT(IFNULL(CAST(quantity AS STRING),''),'|',IFNULL(CAST(total_amount AS STRING),''),'|',IFNULL(product_name,'')))) AS record_hash,
  CURRENT_TIMESTAMP()                                AS ingested_at
FROM src
WHERE sale_date IS NOT NULL AND total_amount IS NOT NULL AND total_amount >= 0;

-- Data quality check untuk laporan
SELECT COUNT(*) rows_silver, MIN(sale_date) min_date, MAX(sale_date) max_date,
       COUNTIF(quantity IS NULL) null_qty, COUNT(DISTINCT category) n_category
FROM `YOUR_PROJECT.silver.sales`;
