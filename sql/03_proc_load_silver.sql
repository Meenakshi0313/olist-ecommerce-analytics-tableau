USE olist_analytics;
GO

/*
===============================================================================
Stored Procedure: Load Silver Layer (Bronze -> Silver)
===============================================================================
Script Purpose:
    Performs the ETL (Extract, Transform, Load) process to populate the
    'silver' schema tables from the 'bronze' schema.

Actions Performed:
    - Truncates Silver tables.
    - Inserts cleansed, deduplicated, and typed data from Bronze into Silver.

Parameters:
    None.

Usage Example:
    EXEC silver.load_silver;
===============================================================================
*/
CREATE OR ALTER PROCEDURE silver.load_silver
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @start_time DATETIME2, @end_time DATETIME2, @batch_start_time DATETIME2, @batch_end_time DATETIME2;

    BEGIN TRY
        SET @batch_start_time = SYSDATETIME();
        PRINT '================================================';
        PRINT 'Loading Silver Layer';
        PRINT '================================================';

        -- 1. Customers
        SET @start_time = SYSDATETIME();
        PRINT '>> Truncating Table: silver.olist_customers_dataset';
        TRUNCATE TABLE silver.olist_customers_dataset;
        PRINT '>> Inserting Data Into: silver.olist_customers_dataset';
        INSERT INTO silver.olist_customers_dataset (
            customer_id,
            customer_unique_id,
            customer_zip_code_prefix,
            customer_city,
            customer_state
        )
        SELECT
            LTRIM(RTRIM(customer_id))                           AS customer_id,
            LTRIM(RTRIM(customer_unique_id))                    AS customer_unique_id,
            LTRIM(RTRIM(customer_zip_code_prefix))              AS customer_zip_code_prefix,
            NULLIF(UPPER(LTRIM(RTRIM(customer_city))), '')      AS customer_city,
            NULLIF(UPPER(LTRIM(RTRIM(customer_state))), '')     AS customer_state
        FROM bronze.olist_customers_dataset
        WHERE customer_id IS NOT NULL
          AND LTRIM(RTRIM(customer_id)) <> '';
        SET @end_time = SYSDATETIME();
        PRINT '>> Load Duration: ' + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR(20)) + ' seconds';
        PRINT '>> -------------';

        -- 2. Geolocation (deduplicated per zip prefix)
        SET @start_time = SYSDATETIME();
        PRINT '>> Truncating Table: silver.olist_geolocation_dataset';
        TRUNCATE TABLE silver.olist_geolocation_dataset;
        PRINT '>> Inserting Data Into: silver.olist_geolocation_dataset';
        INSERT INTO silver.olist_geolocation_dataset (
            geolocation_zip_code_prefix,
            geolocation_lat,
            geolocation_lng,
            geolocation_city,
            geolocation_state
        )
        SELECT
            LTRIM(RTRIM(geolocation_zip_code_prefix))                           AS geolocation_zip_code_prefix,
            CAST(AVG(TRY_CAST(geolocation_lat AS FLOAT)) AS DECIMAL(9, 6))      AS geolocation_lat,
            CAST(AVG(TRY_CAST(geolocation_lng AS FLOAT)) AS DECIMAL(9, 6))      AS geolocation_lng,
            UPPER(MIN(NULLIF(LTRIM(RTRIM(geolocation_city)), '')))              AS geolocation_city,
            UPPER(MIN(NULLIF(LTRIM(RTRIM(geolocation_state)), '')))             AS geolocation_state
        FROM bronze.olist_geolocation_dataset
        WHERE geolocation_zip_code_prefix IS NOT NULL
          AND LTRIM(RTRIM(geolocation_zip_code_prefix)) <> ''
        GROUP BY LTRIM(RTRIM(geolocation_zip_code_prefix));
        SET @end_time = SYSDATETIME();
        PRINT '>> Load Duration: ' + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR(20)) + ' seconds';
        PRINT '>> -------------';

        -- 3. Orders
        SET @start_time = SYSDATETIME();
        PRINT '>> Truncating Table: silver.olist_orders_dataset';
        TRUNCATE TABLE silver.olist_orders_dataset;
        PRINT '>> Inserting Data Into: silver.olist_orders_dataset';
        INSERT INTO silver.olist_orders_dataset (
            order_id,
            customer_id,
            order_status,
            order_purchase_timestamp,
            order_approved_at,
            order_delivered_carrier_date,
            order_delivered_customer_date,
            order_estimated_delivery_date
        )
        SELECT
            LTRIM(RTRIM(order_id))                                  AS order_id,
            LTRIM(RTRIM(customer_id))                               AS customer_id,
            NULLIF(LOWER(LTRIM(RTRIM(order_status))), '')           AS order_status,
            TRY_CAST(order_purchase_timestamp AS DATETIME2)         AS order_purchase_timestamp,
            TRY_CAST(order_approved_at AS DATETIME2)                AS order_approved_at,
            TRY_CAST(order_delivered_carrier_date AS DATETIME2)     AS order_delivered_carrier_date,
            TRY_CAST(order_delivered_customer_date AS DATETIME2)    AS order_delivered_customer_date,
            TRY_CAST(order_estimated_delivery_date AS DATETIME2)   AS order_estimated_delivery_date
        FROM bronze.olist_orders_dataset
        WHERE order_id IS NOT NULL
          AND LTRIM(RTRIM(order_id)) <> '';
        SET @end_time = SYSDATETIME();
        PRINT '>> Load Duration: ' + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR(20)) + ' seconds';
        PRINT '>> -------------';

        -- 4. Order Items
        SET @start_time = SYSDATETIME();
        PRINT '>> Truncating Table: silver.olist_order_items_dataset';
        TRUNCATE TABLE silver.olist_order_items_dataset;
        PRINT '>> Inserting Data Into: silver.olist_order_items_dataset';
        INSERT INTO silver.olist_order_items_dataset (
            order_id,
            order_item_id,
            product_id,
            seller_id,
            shipping_limit_date,
            price,
            freight_value
        )
        SELECT
            LTRIM(RTRIM(order_id))                                      AS order_id,
            TRY_CAST(LTRIM(RTRIM(order_item_id)) AS INT)                 AS order_item_id,
            LTRIM(RTRIM(product_id))                                    AS product_id,
            LTRIM(RTRIM(seller_id))                                     AS seller_id,
            TRY_CAST(shipping_limit_date AS DATETIME2)                  AS shipping_limit_date,
            TRY_CAST(TRY_CAST(price AS FLOAT) AS DECIMAL(10, 2))        AS price,
            TRY_CAST(TRY_CAST(freight_value AS FLOAT) AS DECIMAL(10, 2)) AS freight_value
        FROM bronze.olist_order_items_dataset
        WHERE order_id IS NOT NULL
          AND TRY_CAST(LTRIM(RTRIM(order_item_id)) AS INT) IS NOT NULL;
        SET @end_time = SYSDATETIME();
        PRINT '>> Load Duration: ' + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR(20)) + ' seconds';
        PRINT '>> -------------';

        -- 5. Order Payments
        SET @start_time = SYSDATETIME();
        PRINT '>> Truncating Table: silver.olist_order_payments_dataset';
        TRUNCATE TABLE silver.olist_order_payments_dataset;
        PRINT '>> Inserting Data Into: silver.olist_order_payments_dataset';
        INSERT INTO silver.olist_order_payments_dataset (
            order_id,
            payment_sequential,
            payment_type,
            payment_installments,
            payment_value
        )
        SELECT
            LTRIM(RTRIM(order_id))                                          AS order_id,
            TRY_CAST(LTRIM(RTRIM(payment_sequential)) AS INT)               AS payment_sequential,
            NULLIF(LOWER(LTRIM(RTRIM(payment_type))), '')                   AS payment_type,
            TRY_CAST(LTRIM(RTRIM(payment_installments)) AS INT)             AS payment_installments,
            TRY_CAST(TRY_CAST(payment_value AS FLOAT) AS DECIMAL(10, 2))    AS payment_value
        FROM bronze.olist_order_payments_dataset
        WHERE order_id IS NOT NULL
          AND TRY_CAST(LTRIM(RTRIM(payment_sequential)) AS INT) IS NOT NULL
          AND TRY_CAST(payment_value AS FLOAT) > 0;
        SET @end_time = SYSDATETIME();
        PRINT '>> Load Duration: ' + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR(20)) + ' seconds';
        PRINT '>> -------------';

        -- 6. Order Reviews (latest record per review_id, scoped to valid orders)
        SET @start_time = SYSDATETIME();
        PRINT '>> Truncating Table: silver.olist_order_reviews_dataset';
        TRUNCATE TABLE silver.olist_order_reviews_dataset;
        PRINT '>> Inserting Data Into: silver.olist_order_reviews_dataset';
        INSERT INTO silver.olist_order_reviews_dataset (
            review_id,
            order_id,
            review_score,
            review_comment_title,
            review_comment_message,
            review_creation_date,
            review_answer_timestamp
        )
        SELECT
            r.review_id,
            r.order_id,
            r.review_score,
            r.review_comment_title,
            r.review_comment_message,
            r.review_creation_date,
            r.review_answer_timestamp
        FROM (
            SELECT
                LTRIM(RTRIM(review_id))                                     AS review_id,
                LTRIM(RTRIM(order_id))                                      AS order_id,
                TRY_CAST(LTRIM(RTRIM(review_score)) AS INT)                 AS review_score,
                LEFT(NULLIF(LTRIM(RTRIM(review_comment_title)), ''), 255)  AS review_comment_title,
                LEFT(NULLIF(LTRIM(RTRIM(review_comment_message)), ''), 500) AS review_comment_message,
                TRY_CAST(review_creation_date AS DATETIME2)                 AS review_creation_date,
                TRY_CAST(review_answer_timestamp AS DATETIME2)              AS review_answer_timestamp,
                ROW_NUMBER() OVER (
                    PARTITION BY LTRIM(RTRIM(review_id))
                    ORDER BY
                        TRY_CAST(review_answer_timestamp AS DATETIME2) DESC,
                        TRY_CAST(review_creation_date AS DATETIME2) DESC,
                        LTRIM(RTRIM(order_id)) DESC
                ) AS rn
            FROM bronze.olist_order_reviews_dataset
            WHERE review_id IS NOT NULL
        ) AS r
        WHERE r.rn = 1
          AND EXISTS (
              SELECT 1
              FROM silver.olist_orders_dataset o
              WHERE o.order_id = r.order_id
          );
        SET @end_time = SYSDATETIME();
        PRINT '>> Load Duration: ' + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR(20)) + ' seconds';
        PRINT '>> -------------';

        -- 7. Products
        SET @start_time = SYSDATETIME();
        PRINT '>> Truncating Table: silver.olist_products_dataset';
        TRUNCATE TABLE silver.olist_products_dataset;
        PRINT '>> Inserting Data Into: silver.olist_products_dataset';
        INSERT INTO silver.olist_products_dataset (
            product_id,
            product_category_name,
            product_name_lenght,
            product_description_lenght,
            product_photos_qty,
            product_weight_g,
            product_length_cm,
            product_height_cm,
            product_width_cm
        )
        SELECT
            LTRIM(RTRIM(product_id)) AS product_id,
            COALESCE(NULLIF(LOWER(LTRIM(RTRIM(product_category_name))), ''), 'uncategorized') AS product_category_name,
            TRY_CAST(product_name_lenght AS INT) AS product_name_lenght,
            TRY_CAST(product_description_lenght AS INT) AS product_description_lenght,
            TRY_CAST(LTRIM(RTRIM(product_photos_qty)) AS INT) AS product_photos_qty,
            TRY_CAST(product_weight_g AS INT) AS product_weight_g,
            TRY_CAST(product_length_cm AS INT) AS product_length_cm,
            TRY_CAST(product_height_cm AS INT) AS product_height_cm,
            TRY_CAST(product_width_cm AS INT) AS product_width_cm
        FROM bronze.olist_products_dataset
        WHERE product_id IS NOT NULL;
        SET @end_time = SYSDATETIME();
        PRINT '>> Load Duration: ' + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR(20)) + ' seconds';
        PRINT '>> -------------';

        -- 8. Sellers
        SET @start_time = SYSDATETIME();
        PRINT '>> Truncating Table: silver.olist_sellers_dataset';
        TRUNCATE TABLE silver.olist_sellers_dataset;
        PRINT '>> Inserting Data Into: silver.olist_sellers_dataset';
        INSERT INTO silver.olist_sellers_dataset (
            seller_id,
            seller_zip_code_prefix,
            seller_city,
            seller_state
        )
        SELECT
            LTRIM(RTRIM(seller_id))              AS seller_id,
            LTRIM(RTRIM(seller_zip_code_prefix)) AS seller_zip_code_prefix,
            UPPER(
                LTRIM(RTRIM(
                    CASE
                        WHEN LOWER(LTRIM(RTRIM(seller_city))) LIKE '%@%'
                          OR (LTRIM(RTRIM(seller_city)) NOT LIKE '%[^0-9]%' AND LEN(LTRIM(RTRIM(seller_city))) >= 5)
                            THEN NULL
                        WHEN LOWER(LTRIM(RTRIM(seller_city))) LIKE 'sao paulo %'
                          OR LOWER(LTRIM(RTRIM(seller_city))) LIKE 'sao paulo/%'
                          OR LOWER(LTRIM(RTRIM(seller_city))) = 'sp / sp'
                            THEN 'sao paulo'
                        WHEN LOWER(LTRIM(RTRIM(seller_city))) LIKE 'sbc/%'
                            THEN 'sao bernardo do campo'
                        WHEN LOWER(LTRIM(RTRIM(seller_city))) LIKE 'sao sebastiao da grama/%'
                            THEN 'sao sebastiao da grama'
                        WHEN LOWER(LTRIM(RTRIM(seller_city))) LIKE 'santo andre/%'
                            THEN 'santo andre'
                        WHEN LOWER(LTRIM(RTRIM(seller_city))) LIKE 'andira-%'
                            THEN 'andira'
                        WHEN LOWER(LTRIM(RTRIM(seller_city))) LIKE 'auriflama/%'
                            THEN 'auriflama'
                        WHEN LOWER(LTRIM(RTRIM(seller_city))) LIKE 'barbacena/%'
                            THEN 'barbacena'
                        WHEN LOWER(LTRIM(RTRIM(seller_city))) LIKE 'carapicuiba %'
                            THEN 'carapicuiba'
                        WHEN LOWER(LTRIM(RTRIM(seller_city))) LIKE 'cariacica %'
                            THEN 'cariacica'
                        WHEN LOWER(LTRIM(RTRIM(seller_city))) LIKE 'jacarei %'
                            THEN 'jacarei'
                        WHEN LOWER(LTRIM(RTRIM(seller_city))) LIKE 'lages -%'
                            THEN 'lages'
                        WHEN LOWER(LTRIM(RTRIM(seller_city))) LIKE 'maua/%'
                            THEN 'maua'
                        WHEN LOWER(LTRIM(RTRIM(seller_city))) LIKE 'mogi das cruzes %'
                            THEN 'mogi das cruzes'
                        WHEN LOWER(LTRIM(RTRIM(seller_city))) LIKE 'novo hamburgo,%'
                            THEN 'novo hamburgo'
                        WHEN LOWER(LTRIM(RTRIM(seller_city))) LIKE 'pinhais/%'
                            THEN 'pinhais'
                        WHEN LOWER(LTRIM(RTRIM(seller_city))) LIKE 'ribeirao preto %'
                            THEN 'ribeirao preto'
                        WHEN LOWER(LTRIM(RTRIM(seller_city))) LIKE 'rio de janeiro %'
                          OR LOWER(LTRIM(RTRIM(seller_city))) LIKE 'rio de janeiro,%'
                            THEN 'rio de janeiro'
                        WHEN CHARINDEX('(', seller_city) > 0
                            THEN LEFT(seller_city, CHARINDEX('(', seller_city) - 1)
                        WHEN CHARINDEX('/', seller_city) > 0
                            THEN LEFT(seller_city, CHARINDEX('/', seller_city) - 1)
                        WHEN CHARINDEX('\', seller_city) > 0
                            THEN LEFT(seller_city, CHARINDEX('\', seller_city) - 1)
                        ELSE REPLACE(seller_city, '"', '')
                    END
                ))
            )                                        AS seller_city,
            NULLIF(UPPER(LTRIM(RTRIM(seller_state))), '') AS seller_state
        FROM bronze.olist_sellers_dataset
        WHERE seller_id IS NOT NULL;
        SET @end_time = SYSDATETIME();
        PRINT '>> Load Duration: ' + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR(20)) + ' seconds';
        PRINT '>> -------------';

        -- 9. Product Category Translation
        SET @start_time = SYSDATETIME();
        PRINT '>> Truncating Table: silver.product_category_name_translation';
        TRUNCATE TABLE silver.product_category_name_translation;
        PRINT '>> Inserting Data Into: silver.product_category_name_translation';
        INSERT INTO silver.product_category_name_translation (
            product_category_name,
            product_category_name_english
        )
        SELECT DISTINCT
            LOWER(LTRIM(RTRIM(product_category_name)))  AS product_category_name,
            LTRIM(RTRIM(product_category_name_english)) AS product_category_name_english
        FROM bronze.product_category_name_translation
        WHERE product_category_name IS NOT NULL
          AND LTRIM(RTRIM(product_category_name)) <> '';
        SET @end_time = SYSDATETIME();
        PRINT '>> Load Duration: ' + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR(20)) + ' seconds';
        PRINT '>> -------------';

        SET @batch_end_time = SYSDATETIME();
        PRINT '==========================================';
        PRINT 'Loading Silver Layer is Completed';
        PRINT '   - Total Load Duration: ' + CAST(DATEDIFF(SECOND, @batch_start_time, @batch_end_time) AS NVARCHAR(20)) + ' seconds';
        PRINT '==========================================';
    END TRY
    BEGIN CATCH
        PRINT '==========================================';
        PRINT 'ERROR OCCURRED DURING LOADING SILVER LAYER';
        PRINT 'Error Message: ' + ERROR_MESSAGE();
        PRINT 'Error Number: '  + CAST(ERROR_NUMBER() AS NVARCHAR(20));
        PRINT 'Error State: '   + CAST(ERROR_STATE() AS NVARCHAR(20));
        PRINT 'Error Line: '    + CAST(ERROR_LINE() AS NVARCHAR(20));
        PRINT '==========================================';
        THROW;
    END CATCH
END;
GO
