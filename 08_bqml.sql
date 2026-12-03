-- Mg 14: BigQuery ML. Tiga model: LOGISTIC_REG (klasifikasi, wajib ada akurasi), ARIMA_PLUS (forecast), KMEANS (opsional).
-- Pertanyaan bisnis: transaksi bernilai tinggi (>= persentil 75) itu seperti apa, dan berapa revenue 30 hari ke depan?

-- A) Fitur + label (tanpa quantity/total sebagai fitur, agar tidak bocor label)
CREATE OR REPLACE TABLE `YOUR_PROJECT.gold.ml_features` AS
WITH p AS (SELECT APPROX_QUANTILES(total_amount, 100)[OFFSET(75)] AS p75 FROM `YOUR_PROJECT.silver.sales`)
SELECT sale_date,
       IF(total_amount >= p.p75, 1, 0)  AS is_high_value,
       IFNULL(category,'')              AS category,
       IFNULL(shift_period,'')          AS shift_period,
       IFNULL(price_tier,'')            AS price_tier,
       IFNULL(unit,'')                  AS unit,
       IFNULL(sale_hour,0)              AS sale_hour,
       IFNULL(day_of_week,0)            AS day_of_week
FROM `YOUR_PROJECT.silver.sales`, p;

-- B) Latih (data sebelum 2025), uji (data 2025) = pembagian berbasis waktu, lebih jujur dari random split
CREATE OR REPLACE MODEL `YOUR_PROJECT.gold.model_high_value`
OPTIONS (model_type = 'LOGISTIC_REG', input_label_cols = ['is_high_value'], auto_class_weights = TRUE)
AS SELECT * EXCEPT (sale_date) FROM `YOUR_PROJECT.gold.ml_features` WHERE sale_date < '2025-01-01';

-- C) Evaluasi (tampilkan di demo: accuracy, ROC AUC, F1)
SELECT precision, recall, accuracy, f1_score, roc_auc
FROM ML.EVALUATE(MODEL `YOUR_PROJECT.gold.model_high_value`,
  (SELECT * EXCEPT (sale_date) FROM `YOUR_PROJECT.gold.ml_features` WHERE sale_date >= '2025-01-01'));

-- D) Simpan prediksi ke tabel Gold (dibaca Looker Studio). Probabilitas diambil untuk label = 1.
CREATE OR REPLACE TABLE `YOUR_PROJECT.gold.hasil_prediksi` AS
SELECT sale_date, category, shift_period, price_tier, is_high_value AS aktual,
       predicted_is_high_value AS prediksi,
       (SELECT prob FROM UNNEST(predicted_is_high_value_probs) WHERE label = 1) AS prob_high_value
FROM ML.PREDICT(MODEL `YOUR_PROJECT.gold.model_high_value`,
  (SELECT * FROM `YOUR_PROJECT.gold.ml_features` WHERE sale_date >= '2025-07-01'));

-- E) Forecast revenue harian 30 hari (ARIMA_PLUS, libur Indonesia)
CREATE OR REPLACE MODEL `YOUR_PROJECT.gold.model_forecast`
OPTIONS (model_type = 'ARIMA_PLUS', time_series_timestamp_col = 'sale_date',
         time_series_data_col = 'revenue', holiday_region = 'ID', auto_arima = TRUE)
AS SELECT sale_date, SUM(revenue) AS revenue FROM `YOUR_PROJECT.gold.sales_daily` GROUP BY sale_date;

CREATE OR REPLACE TABLE `YOUR_PROJECT.gold.forecast_30d` AS
SELECT DATE(forecast_timestamp) AS tanggal, forecast_value, prediction_interval_lower_bound AS batas_bawah,
       prediction_interval_upper_bound AS batas_atas
FROM ML.FORECAST(MODEL `YOUR_PROJECT.gold.model_forecast`, STRUCT(30 AS horizon, 0.9 AS confidence_level));

-- F) Segmentasi kategori (KMEANS, opsional untuk Mg 14)
CREATE OR REPLACE MODEL `YOUR_PROJECT.gold.model_segmen`
OPTIONS (model_type = 'KMEANS', num_clusters = 3, standardize_features = TRUE)
AS SELECT SUM(revenue) AS total_revenue, SUM(n_lines) AS total_baris, COUNT(DISTINCT sale_date) AS hari_aktif
   FROM `YOUR_PROJECT.gold.sales_daily` GROUP BY category;
