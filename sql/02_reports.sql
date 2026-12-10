CREATE SCHEMA IF NOT EXISTS analytics;


-- Typed source data

CREATE OR REPLACE VIEW analytics.sales AS
SELECT
    event_id,
    customer_email,
    concat_ws(' ', customer_first_name,
                   customer_last_name) AS customer_name,
    customer_country,

    product_name,
    product_category,
    product_brand,
    product_price::numeric AS product_price,
    product_rating::numeric AS product_rating,
    product_reviews::integer AS product_reviews,

    to_date(sale_date, 'MM/DD/YYYY') AS sale_date,
    sale_quantity::integer AS quantity,
    sale_total_price::numeric AS revenue,

    store_name,
    store_city,
    store_country,

    supplier_name,
    supplier_country

FROM public.mock_data;


-- 1. Product sales

CREATE OR REPLACE VIEW analytics.mart_products AS
SELECT
    product_name,
    product_category,
    product_brand,
    COUNT(*) AS sales_count,
    SUM(quantity) AS units_sold,
    SUM(revenue) AS revenue,
    ROUND(AVG(product_rating), 2) AS avg_rating,
    SUM(product_reviews) AS total_reviews
FROM analytics.sales
GROUP BY
    product_name,
    product_category,
    product_brand;


-- 2. Customer sales

CREATE OR REPLACE VIEW analytics.mart_customers AS
SELECT
    customer_email,
    customer_name,
    customer_country,
    COUNT(*) AS sales_count,
    SUM(quantity) AS units_sold,
    SUM(revenue) AS revenue,
    ROUND(AVG(revenue), 2) AS avg_check
FROM analytics.sales
GROUP BY
    customer_email,
    customer_name,
    customer_country;


-- 3. Sales by time

CREATE OR REPLACE VIEW analytics.mart_time AS
SELECT
    'month'::text AS period_type,
    date_trunc('month', sale_date)::date AS period,
    COUNT(*) AS sales_count,
    SUM(quantity) AS units_sold,
    SUM(revenue) AS revenue,
    ROUND(AVG(revenue), 2) AS avg_check,
    ROUND(AVG(quantity), 2) AS avg_order_size
FROM analytics.sales
GROUP BY date_trunc('month', sale_date)

UNION ALL

SELECT
    'year'::text AS period_type,
    date_trunc('year', sale_date)::date AS period,
    COUNT(*),
    SUM(quantity),
    SUM(revenue),
    ROUND(AVG(revenue), 2),
    ROUND(AVG(quantity), 2)
FROM analytics.sales
GROUP BY date_trunc('year', sale_date);


-- 4. Store sales

CREATE OR REPLACE VIEW analytics.mart_stores AS
SELECT
    store_name,
    store_city,
    store_country,
    COUNT(*) AS sales_count,
    SUM(quantity) AS units_sold,
    SUM(revenue) AS revenue,
    ROUND(AVG(revenue), 2) AS avg_check
FROM analytics.sales
GROUP BY
    store_name,
    store_city,
    store_country;


-- 5. Supplier sales

CREATE OR REPLACE VIEW analytics.mart_suppliers AS
SELECT
    supplier_name,
    supplier_country,
    COUNT(*) AS sales_count,
    SUM(quantity) AS units_sold,
    SUM(revenue) AS revenue,
    ROUND(AVG(product_price), 2) AS avg_product_price
FROM analytics.sales
GROUP BY
    supplier_name,
    supplier_country;


-- 6. Product quality

CREATE OR REPLACE VIEW analytics.mart_quality AS
WITH correlation AS (
    SELECT
        CORR(
            product_rating::double precision,
            quantity::double precision
        ) AS rating_sales_correlation
    FROM analytics.sales
)
SELECT
    product_name,
    product_category,
    product_brand,
    ROUND(AVG(product_rating), 2) AS avg_rating,
    MIN(product_rating) AS min_rating,
    MAX(product_rating) AS max_rating,
    SUM(product_reviews) AS total_reviews,
    SUM(quantity) AS units_sold,
    SUM(revenue) AS revenue,
    rating_sales_correlation
FROM analytics.sales
CROSS JOIN correlation
GROUP BY
    product_name,
    product_category,
    product_brand,
    rating_sales_correlation;