USE olist_analytics;
GO

-- Ensure gold schema exists
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'gold')
BEGIN
    EXEC('CREATE SCHEMA gold');
END;
GO

/* ============================================================================
   1. gold.dim_customers
      - Renames customer_state -> customer_state_code
      - Adds full state name -> customer_state
      - Joins zip-level latitude & longitude
   ============================================================================ */
CREATE OR ALTER VIEW gold.dim_customers AS
SELECT
    c.customer_id,
    c.customer_unique_id,
    c.customer_zip_code_prefix,
    gold.fn_to_title_case(c.customer_city) AS customer_city,
    c.customer_state AS customer_state_code,
    CASE UPPER(LTRIM(RTRIM(c.customer_state)))
        WHEN 'AC' THEN 'Acre'
        WHEN 'AL' THEN 'Alagoas'
        WHEN 'AP' THEN 'Amapá'
        WHEN 'AM' THEN 'Amazonas'
        WHEN 'BA' THEN 'Bahia'
        WHEN 'CE' THEN 'Ceará'
        WHEN 'DF' THEN 'Distrito Federal'
        WHEN 'ES' THEN 'Espírito Santo'
        WHEN 'GO' THEN 'Goiás'
        WHEN 'MA' THEN 'Maranhão'
        WHEN 'MT' THEN 'Mato Grosso'
        WHEN 'MS' THEN 'Mato Grosso do Sul'
        WHEN 'MG' THEN 'Minas Gerais'
        WHEN 'PA' THEN 'Pará'
        WHEN 'PB' THEN 'Paraíba'
        WHEN 'PR' THEN 'Paraná'
        WHEN 'PE' THEN 'Pernambuco'
        WHEN 'PI' THEN 'Piauí'
        WHEN 'RJ' THEN 'Rio de Janeiro'
        WHEN 'RN' THEN 'Rio Grande do Norte'
        WHEN 'RS' THEN 'Rio Grande do Sul'
        WHEN 'RO' THEN 'Rondônia'
        WHEN 'RR' THEN 'Roraima'
        WHEN 'SC' THEN 'Santa Catarina'
        WHEN 'SP' THEN 'São Paulo'
        WHEN 'SE' THEN 'Sergipe'
        WHEN 'TO' THEN 'Tocantins'
        ELSE c.customer_state
    END AS customer_state,
    g.geolocation_lat AS customer_lat,
    g.geolocation_lng AS customer_lng
FROM silver.olist_customers_dataset c
LEFT JOIN silver.olist_geolocation_dataset g
    ON c.customer_zip_code_prefix = g.geolocation_zip_code_prefix;
GO

/* ============================================================================
   2. gold.dim_sellers
      - Renames seller_state -> seller_state_code
      - Adds full state name -> seller_state
      - Joins zip-level latitude & longitude
   ============================================================================ */
CREATE OR ALTER VIEW gold.dim_sellers AS
SELECT
    s.seller_id,
    s.seller_zip_code_prefix,
    gold.fn_to_title_case(s.seller_city) AS seller_city,
    s.seller_state AS seller_state_code,
    CASE UPPER(LTRIM(RTRIM(s.seller_state)))
        WHEN 'AC' THEN 'Acre'
        WHEN 'AL' THEN 'Alagoas'
        WHEN 'AP' THEN 'Amapá'
        WHEN 'AM' THEN 'Amazonas'
        WHEN 'BA' THEN 'Bahia'
        WHEN 'CE' THEN 'Ceará'
        WHEN 'DF' THEN 'Distrito Federal'
        WHEN 'ES' THEN 'Espírito Santo'
        WHEN 'GO' THEN 'Goiás'
        WHEN 'MA' THEN 'Maranhão'
        WHEN 'MT' THEN 'Mato Grosso'
        WHEN 'MS' THEN 'Mato Grosso do Sul'
        WHEN 'MG' THEN 'Minas Gerais'
        WHEN 'PA' THEN 'Pará'
        WHEN 'PB' THEN 'Paraíba'
        WHEN 'PR' THEN 'Paraná'
        WHEN 'PE' THEN 'Pernambuco'
        WHEN 'PI' THEN 'Piauí'
        WHEN 'RJ' THEN 'Rio de Janeiro'
        WHEN 'RN' THEN 'Rio Grande do Norte'
        WHEN 'RS' THEN 'Rio Grande do Sul'
        WHEN 'RO' THEN 'Rondônia'
        WHEN 'RR' THEN 'Roraima'
        WHEN 'SC' THEN 'Santa Catarina'
        WHEN 'SP' THEN 'São Paulo'
        WHEN 'SE' THEN 'Sergipe'
        WHEN 'TO' THEN 'Tocantins'
        ELSE s.seller_state
    END AS seller_state,
    g.geolocation_lat AS seller_lat,
    g.geolocation_lng AS seller_lng
FROM silver.olist_sellers_dataset s
LEFT JOIN silver.olist_geolocation_dataset g
    ON s.seller_zip_code_prefix = g.geolocation_zip_code_prefix;
GO

/* ============================================================================
   3. gold.dim_products
      - Joins English category translations (with fallback for unmapped names)
      - Fixes spelling: product_name_lenght -> product_name_length,
                        product_description_lenght -> product_description_length
   ============================================================================ */
CREATE OR ALTER VIEW gold.dim_products AS
SELECT
    p.product_id,
    p.product_category_name,
    COALESCE(
        t.product_category_name_english,
        CASE p.product_category_name
            WHEN 'portateis_cozinha_e_preparadores_de_alimentos' THEN 'portable_kitchen_and_food_preparators'
            WHEN 'pc_gamer' THEN 'pc_gamer'
            ELSE p.product_category_name
        END
    ) AS product_category_name_english,
    p.product_name_lenght        AS product_name_length,
    p.product_description_lenght AS product_description_length,
    p.product_photos_qty,
    p.product_weight_g,
    p.product_length_cm,
    p.product_height_cm,
    p.product_width_cm
FROM silver.olist_products_dataset p
LEFT JOIN silver.product_category_name_translation t
    ON p.product_category_name = t.product_category_name;
GO

/* ============================================================================
   4. gold.dim_date
      - Dynamically spans actual order purchase range (2016-09-04 to 2018-10-17)
      - Excludes empty 2019-2020 outlier shipping_limit_date years
   ============================================================================ */
CREATE OR ALTER VIEW gold.dim_date AS
WITH bounds AS (
    SELECT
        CAST(MIN(order_purchase_timestamp) AS DATE) AS min_date,
        CAST(MAX(order_purchase_timestamp) AS DATE) AS max_date
    FROM silver.olist_orders_dataset
    WHERE order_purchase_timestamp IS NOT NULL
),
tally AS (
    SELECT TOP (1000)
        ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 AS n
    FROM sys.all_objects a
    CROSS JOIN sys.all_objects b
)
SELECT
    DATEADD(DAY, t.n, b.min_date)                           AS full_date,
    YEAR(DATEADD(DAY, t.n, b.min_date))                     AS [year],
    DATEPART(QUARTER, DATEADD(DAY, t.n, b.min_date))        AS [quarter],
    MONTH(DATEADD(DAY, t.n, b.min_date))                    AS month_number,
    DATENAME(MONTH, DATEADD(DAY, t.n, b.min_date))          AS month_name,
    LEFT(DATENAME(MONTH, DATEADD(DAY, t.n, b.min_date)), 3) AS month_short_name,
    FORMAT(DATEADD(DAY, t.n, b.min_date), 'yyyy-MM')        AS year_month,
    DATEPART(WEEK, DATEADD(DAY, t.n, b.min_date))           AS week_of_year,
    DATEPART(WEEKDAY, DATEADD(DAY, t.n, b.min_date))        AS day_of_week,
    DATENAME(WEEKDAY, DATEADD(DAY, t.n, b.min_date))        AS day_name,
    CASE
        WHEN DATENAME(WEEKDAY, DATEADD(DAY, t.n, b.min_date)) IN ('Saturday', 'Sunday') THEN 1
        ELSE 0
    END                                                     AS is_weekend
FROM bounds b
JOIN tally t
    ON DATEADD(DAY, t.n, b.min_date) <= b.max_date;
GO

/* ============================================================================
   5. gold.fact_orders
      - Anchored on orders (LEFT JOIN items) so canceled/unavailable orders stay
      - Pre-aggregates payments and reviews at order_id grain to avoid fan-out
      - Includes delivery duration & SLA flags
   ============================================================================ */
CREATE OR ALTER VIEW gold.fact_orders AS
WITH payment_agg AS (
    SELECT
        order_id,
        SUM(payment_value)          AS total_order_payment_value,
        MAX(payment_installments)   AS max_payment_installments,
        COUNT(*)                    AS payment_count,
        MIN(payment_type)           AS primary_payment_type
    FROM silver.olist_order_payments_dataset
    GROUP BY order_id
),
review_agg AS (
    SELECT
        order_id,
        AVG(CAST(review_score AS FLOAT)) AS review_score,
        MAX(review_id)                   AS review_id,
        MAX(review_comment_title)        AS review_comment_title,
        MAX(review_comment_message)      AS review_comment_message,
        MAX(review_creation_date)        AS review_creation_date,
        MAX(review_answer_timestamp)     AS review_answer_timestamp
    FROM silver.olist_order_reviews_dataset
    GROUP BY order_id
)
SELECT
    o.order_id,
    oi.order_item_id,
    o.customer_id,
    oi.product_id,
    oi.seller_id,
    o.order_status,
    CAST(o.order_purchase_timestamp AS DATE)    AS order_purchase_date,
    o.order_purchase_timestamp,
    o.order_approved_at,
    o.order_delivered_carrier_date,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,
    oi.shipping_limit_date,
    CASE
        WHEN o.order_delivered_customer_date IS NOT NULL
            THEN DATEDIFF(DAY, o.order_purchase_timestamp, o.order_delivered_customer_date)
        ELSE NULL
    END                                         AS actual_delivery_days,
    CASE
        WHEN o.order_delivered_customer_date IS NOT NULL
         AND o.order_estimated_delivery_date IS NOT NULL
            THEN DATEDIFF(DAY, o.order_delivered_customer_date, o.order_estimated_delivery_date)
        ELSE NULL
    END                                         AS days_early_or_late,
    CASE
        WHEN o.order_delivered_customer_date IS NULL THEN NULL
        WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date THEN 1
        ELSE 0
    END                                         AS is_late_delivery,
    COALESCE(oi.price, 0)                       AS price,
    COALESCE(oi.freight_value, 0)               AS freight_value,
    COALESCE(oi.price, 0) + COALESCE(oi.freight_value, 0) AS total_item_value,
    p.total_order_payment_value,
    p.max_payment_installments,
    p.payment_count,
    p.primary_payment_type,
    r.review_id,
    r.review_score,
    r.review_comment_title,
    r.review_comment_message,
    r.review_creation_date,
    r.review_answer_timestamp
FROM silver.olist_orders_dataset o
LEFT JOIN silver.olist_order_items_dataset oi
    ON o.order_id = oi.order_id
LEFT JOIN payment_agg p
    ON o.order_id = p.order_id
LEFT JOIN review_agg r
    ON o.order_id = r.order_id;
GO
