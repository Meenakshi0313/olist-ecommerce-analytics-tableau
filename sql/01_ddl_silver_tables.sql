/*
================================================================================
Olist E-Commerce Analytics - Silver Layer DDL
Database: olist_analytics
Schema:   silver
Purpose:  Creates typed, relational staging tables for flat-file imports prior
          to loading and transforming into gold-layer analytical models.
================================================================================
*/

USE olist_analytics;
GO

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'silver')
    EXEC('CREATE SCHEMA silver');
GO

-- 1. Customers
IF OBJECT_ID('silver.olist_customers_dataset', 'U') IS NULL
CREATE TABLE silver.olist_customers_dataset (
    customer_id NVARCHAR(50) NOT NULL PRIMARY KEY,
    customer_unique_id NVARCHAR(50) NOT NULL,
    customer_zip_code_prefix NVARCHAR(20) NOT NULL,
    customer_city NVARCHAR(100) NULL,
    customer_state NVARCHAR(10) NULL
);
GO

-- 2. Geolocation (deduplicated per zip prefix in load_silver)
IF OBJECT_ID('silver.olist_geolocation_dataset', 'U') IS NULL
CREATE TABLE silver.olist_geolocation_dataset (
    geolocation_zip_code_prefix NVARCHAR(20) NOT NULL PRIMARY KEY,
    geolocation_lat DECIMAL(9, 6) NULL,
    geolocation_lng DECIMAL(9, 6) NULL,
    geolocation_city NVARCHAR(100) NULL,
    geolocation_state NVARCHAR(10) NULL
);
GO

-- 3. Order Items
IF OBJECT_ID('silver.olist_order_items_dataset', 'U') IS NULL
CREATE TABLE silver.olist_order_items_dataset (
    order_id NVARCHAR(50) NOT NULL,
    order_item_id INT NOT NULL,
    product_id NVARCHAR(50) NOT NULL,
    seller_id NVARCHAR(50) NOT NULL,
    shipping_limit_date DATETIME2 NULL,
    price DECIMAL(10, 2) NULL,
    freight_value DECIMAL(10, 2) NULL,
    CONSTRAINT PK_silver_order_items PRIMARY KEY (order_id, order_item_id)
);
GO

-- 4. Order Payments
IF OBJECT_ID('silver.olist_order_payments_dataset', 'U') IS NULL
CREATE TABLE silver.olist_order_payments_dataset (
    order_id NVARCHAR(50) NOT NULL,
    payment_sequential INT NOT NULL,
    payment_type NVARCHAR(50) NULL,
    payment_installments INT NULL,
    payment_value DECIMAL(10, 2) NULL,
    CONSTRAINT PK_silver_order_payments PRIMARY KEY (order_id, payment_sequential)
);
GO

-- 5. Order Reviews (avoid PK on review_id alone if raw Olist has duplicate review_ids across orders)
IF OBJECT_ID('silver.olist_order_reviews_dataset', 'U') IS NULL
CREATE TABLE silver.olist_order_reviews_dataset (
    review_id NVARCHAR(50) NOT NULL,
    order_id NVARCHAR(50) NOT NULL,
    review_score INT NULL,
    review_comment_title NVARCHAR(255) NULL,
    review_comment_message NVARCHAR(MAX) NULL,
    review_creation_date DATETIME2 NULL,
    review_answer_timestamp DATETIME2 NULL
);
GO

-- 6. Orders
IF OBJECT_ID('silver.olist_orders_dataset', 'U') IS NULL
CREATE TABLE silver.olist_orders_dataset (
    order_id NVARCHAR(50) NOT NULL PRIMARY KEY,
    customer_id NVARCHAR(50) NOT NULL,
    order_status NVARCHAR(50) NULL,
    order_purchase_timestamp DATETIME2 NULL,
    order_approved_at DATETIME2 NULL,
    order_delivered_carrier_date DATETIME2 NULL,
    order_delivered_customer_date DATETIME2 NULL,
    order_estimated_delivery_date DATETIME2 NULL
);
GO

-- 7. Products (preserve raw column names if your procedure/views expect them)
IF OBJECT_ID('silver.olist_products_dataset', 'U') IS NULL
CREATE TABLE silver.olist_products_dataset (
    product_id NVARCHAR(50) NOT NULL PRIMARY KEY,
    product_category_name NVARCHAR(100) NULL,
    product_name_lenght INT NULL,
    product_description_lenght INT NULL,
    product_photos_qty INT NULL,
    product_weight_g INT NULL,
    product_length_cm INT NULL,
    product_height_cm INT NULL,
    product_width_cm INT NULL
);
GO

-- 8. Sellers
IF OBJECT_ID('silver.olist_sellers_dataset', 'U') IS NULL
CREATE TABLE silver.olist_sellers_dataset (
    seller_id NVARCHAR(50) NOT NULL PRIMARY KEY,
    seller_zip_code_prefix NVARCHAR(20) NOT NULL,
    seller_city NVARCHAR(100) NULL,
    seller_state NVARCHAR(10) NULL
);
GO

-- 9. Product Category Translation
IF OBJECT_ID('silver.product_category_name_translation', 'U') IS NULL
CREATE TABLE silver.product_category_name_translation (
    product_category_name NVARCHAR(100) NOT NULL PRIMARY KEY,
    product_category_name_english NVARCHAR(100) NOT NULL
);
GO
