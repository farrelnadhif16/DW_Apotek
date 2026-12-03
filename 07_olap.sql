-- Mg 13: OLAP di BigQuery
-- ROLLUP: subtotal per tahun > bulan > kategori + grand total
SELECT EXTRACT(YEAR FROM sale_date) AS tahun, EXTRACT(MONTH FROM sale_date) AS bulan, category,
       SUM(total_amount) AS revenue,
       GROUPING(category) AS g_kategori, GROUPING(EXTRACT(MONTH FROM sale_date)) AS g_bulan
FROM `YOUR_PROJECT.silver.sales`
GROUP BY ROLLUP (tahun, bulan, category)
ORDER BY tahun, bulan, category;

-- Window functions: ranking kategori per bulan + pertumbuhan bulan ke bulan
WITH m AS (SELECT month, category, revenue FROM `YOUR_PROJECT.gold.sales_monthly`)
SELECT month, category, revenue,
       RANK() OVER (PARTITION BY month ORDER BY revenue DESC)                   AS peringkat_bulan,
       LAG(revenue) OVER (PARTITION BY category ORDER BY month)                  AS revenue_bulan_lalu,
       SAFE_DIVIDE(revenue - LAG(revenue) OVER (PARTITION BY category ORDER BY month),
                   LAG(revenue) OVER (PARTITION BY category ORDER BY month))    AS growth_mom,
       AVG(revenue) OVER (PARTITION BY category ORDER BY month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS rata2_3bulan
FROM m
ORDER BY month, peringkat_bulan;
