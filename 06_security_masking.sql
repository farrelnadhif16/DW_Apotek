-- Mg 12: Data masking PII lewat View. Dataset IRPD sudah menganonimkan nama (Cashier_001, dst).
-- Email TIDAK ada di dataset, jadi dibuat tabel staf SINTETIS untuk mensimulasikan PII.
CREATE OR REPLACE TABLE `YOUR_PROJECT.silver.dim_staff` AS
SELECT cashier_code,
       LOWER(CONCAT(REPLACE(cashier_code,'_',''), '@apotek-contoh.id')) AS email,   -- email sintetis
       CONCAT('08', CAST(FLOOR(1000000000 + RAND()*8999999999) AS STRING))  AS phone  -- telepon sintetis
FROM (SELECT DISTINCT cashier_code FROM `YOUR_PROJECT.silver.sales` WHERE cashier_code IS NOT NULL);

-- View bermasking untuk staf magang
CREATE OR REPLACE VIEW `YOUR_PROJECT.secure.v_sales_masked` AS
SELECT s.sale_id, s.sale_date, s.category, s.shift_period, s.quantity, s.total_amount,
       SUBSTR(TO_HEX(SHA256(s.cashier_code)), 1, 8)                    AS cashier_token,
       CONCAT(SUBSTR(d.email,1,2), '***@', SPLIT(d.email,'@')[SAFE_OFFSET(1)]) AS email_masked,
       CONCAT(SUBSTR(d.phone,1,4), '****', SUBSTR(d.phone,-2))         AS phone_masked
FROM `YOUR_PROJECT.silver.sales` s
LEFT JOIN `YOUR_PROJECT.silver.dim_staff` d USING (cashier_code);

-- Demo: bandingkan data asli vs view
SELECT cashier_code, email, phone FROM `YOUR_PROJECT.silver.dim_staff` LIMIT 3;
SELECT cashier_token, email_masked, phone_masked FROM `YOUR_PROJECT.secure.v_sales_masked` LIMIT 3;

-- AKSES (lakukan di Console, tidak bisa lewat SQL Sandbox):
-- 1) dataset silver > Sharing > Authorize views > pilih secure.v_sales_masked
-- 2) beri staf magang role BigQuery Data Viewer HANYA pada dataset secure (bukan silver/bronze)
-- DATA LINEAGE: buka tabel gold.sales_daily > tab "Lineage" (butuh Data Lineage API aktif), screenshot alurnya.
