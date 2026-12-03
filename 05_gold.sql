-- Mg 11: Gold = agregasi siap BI. Looker Studio hanya membaca dataset gold (hindari anti-pattern query Bronze).
CREATE OR REPLACE TABLE `YOUR_PROJECT.gold.sales_daily` AS
SELECT sale_date, category, shift_period,
       COUNT(*) AS n_lines, SUM(quantity) AS total_qty, SUM(total_amount) AS revenue
FROM `YOUR_PROJECT.silver.sales`
GROUP BY sale_date, category, shift_period;

CREATE OR REPLACE TABLE `YOUR_PROJECT.gold.sales_monthly` AS
SELECT DATE_TRUNC(sale_date, MONTH) AS month, category,
       COUNT(*) AS n_lines, SUM(total_amount) AS revenue
FROM `YOUR_PROJECT.silver.sales`
GROUP BY month, category;
