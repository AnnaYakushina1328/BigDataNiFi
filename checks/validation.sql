SELECT
    COUNT(*) AS sales_count,
    COUNT(DISTINCT event_id) AS unique_events,
    SUM(quantity) AS total_quantity,
    SUM(revenue) AS total_revenue
FROM analytics.sales;


SELECT
    'products' AS mart,
    COUNT(*) AS rows_count,
    SUM(units_sold) AS units,
    SUM(revenue) AS revenue
FROM analytics.mart_products

UNION ALL

SELECT
    'customers',
    COUNT(*),
    SUM(units_sold),
    SUM(revenue)
FROM analytics.mart_customers

UNION ALL

SELECT
    'time',
    COUNT(*),
    SUM(units_sold),
    SUM(revenue)
FROM analytics.mart_time
WHERE period_type = 'month'

UNION ALL

SELECT
    'stores',
    COUNT(*),
    SUM(units_sold),
    SUM(revenue)
FROM analytics.mart_stores

UNION ALL

SELECT
    'suppliers',
    COUNT(*),
    SUM(units_sold),
    SUM(revenue)
FROM analytics.mart_suppliers

UNION ALL

SELECT
    'quality',
    COUNT(*),
    SUM(units_sold),
    SUM(revenue)
FROM analytics.mart_quality;


SELECT
    product_category,
    SUM(sales_count) AS sales_count,
    SUM(units_sold) AS units_sold,
    SUM(revenue) AS revenue
FROM analytics.mart_products
GROUP BY product_category
ORDER BY revenue DESC;


SELECT DISTINCT rating_sales_correlation
FROM analytics.mart_quality;


SELECT
    COUNT(*) FILTER (
        WHERE sale_date IS NULL
    ) AS missing_dates,
    COUNT(*) FILTER (
        WHERE quantity IS NULL OR quantity <= 0
    ) AS invalid_quantity,
    COUNT(*) FILTER (
        WHERE revenue IS NULL OR revenue < 0
    ) AS invalid_revenue,
    COUNT(*) - COUNT(DISTINCT event_id)
        AS duplicate_events
FROM analytics.sales;