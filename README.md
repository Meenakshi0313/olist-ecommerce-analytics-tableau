# Olist Brazilian E-Commerce Analytics Suite (SQL & Tableau)

[![Tableau Public](https://img.shields.io/badge/Tableau_Public-Interactive_Dashboard-E97627?style=for-the-badge&logo=tableau&logoColor=white)](https://public.tableau.com/app/profile/meenakshi.singh1303/viz/Olist_Ecommerce_Analytics_17955963922620/ExecutiveOverview>)
[![T-SQL](https://img.shields.io/badge/SQL_Server-T--SQL-CC2927?style=for-the-badge&logo=microsoftsqlserver&logoColor=white)](sql/)
[![Architecture](https://img.shields.io/badge/Architecture-Medallion-4E79A7?style=for-the-badge)]()
[![Case Study](https://img.shields.io/badge/Case_Study-View_Summary-334155?style=for-the-badge)](images/case-study-olist.png)

An end-to-end e-commerce business intelligence project analyzing **99.44K orders** from the Brazilian **Olist Marketplace** (Sept '16 – Oct '18). The project pairs a structured **Medallion SQL pipeline** (`sql/`) with a **4-page interactive Tableau dashboard suite** designed around executive KPIs, product & payment economics, delivery SLA performance, and regional seller dynamics.

🔗 **[Explore the Live Interactive Dashboard on Tableau Public](https://public.tableau.com/app/profile/meenakshi.singh1303/viz/Olist_Ecommerce_Analytics_17955963922620/ExecutiveOverview>)**  
**Tech Stack:** SQL Server (T-SQL) · Tableau Desktop / Public · Medallion Architecture

---

## 🎯 Key Business Insights

- **Marketplace Scale & Peak Growth:** Generated **$15.84M** in total revenue across **99.44K orders** (**$159.33 AOV**), surging through 2017 to a **Nov '17** peak of **7,544 monthly orders** with a **97.0%** order delivery completion rate and **4.09 / 5.0** average review score.
- **Category & Payment Dynamics:** Product sales totaled **$13.59M** (**$120.65** avg. item price, **16.57%** freight-to-revenue ratio). **Health & Beauty** ($1,258.68K) and **Watches & Gifts** ($1,205.01K) led product revenue, while **Credit Card** dominated checkout volume—led by **1x (Full)** (25.48%) and **2–3x** (22.92%) installment plans.
- **Delivery Speed Drives Customer Satisfaction:** Average total delivery time was **12.50 days** (**3.22 days** seller handling + **9.28 days** carrier transit) with an **8.11%** late delivery rate. Customer review scores dropped sharply as transit slowed—from **4.44** (1–5 Days Express) and **4.35** (6–10 Days Fast) down to **2.65** (26+ Days Severe Delay) and **1.74** (Undelivered).
- **Regional Concentration & Fulfillment Split:** Marketplace activity across **96,096 unique customers** and **3,095 active sellers** was heavily concentrated in **São Paulo** ($3,205.80K seller city revenue). Nationally, **63.82%** of orders were cross-state (36.18% same-state local), while São Paulo led local fulfillment at **76.28%** same-state orders.

---

## 🖼️ Dashboard Previews

### Page 1: Executive Overview
*High-level marketplace health tracking Total Revenue, Total Orders, Average Order Value, On-Time Delivery Rate, and Average Review Score alongside monthly growth trends, order status breakdown, top 10 revenue categories, and review score distribution.*

<details open>
<summary>🔍 Click here to view Executive Overview Dashboard</summary>

![Executive Overview Dashboard](images/01_executive_overview.png)

</details>

### Page 2: Sales & Product Performance
*Evaluates product revenue (**$13.59M**), item pricing, credit card installments (**3.51 avg.**), freight-to-revenue burden (**16.57%**), package weight shipping tiers, payment installment mix, and top-performing product categories.*

<details>
<summary>🔍 Click here to view Sales & Product Performance Dashboard</summary>

![Sales & Product Performance Dashboard](images/02_sales_product_performance.png)

</details>

### Page 3: Logistics & SLA Operations
*Monitors end-to-end fulfillment speed (**12.50 total days**, **3.22 handling days**, **9.28 transit days**), schedule variance (**+11.88 days early**), monthly late-delivery trends, review score decay by delivery window, and state-level transit bottlenecks.*

<details>
<summary>🔍 Click here to view Logistics & SLA Operations Dashboard</summary>

![Logistics & SLA Operations Dashboard](images/03_logistics_sla_operations.png)

</details>

### Page 4: Regional & Seller Marketplace
*Examines geographic concentration across **96,096 customers** and **3,095 sellers**, repeat customer rate (**3.03%**), same-state vs. interstate fulfillment split (**36.18% local**), top seller cities, state revenue footprint, and weekday vs. weekend order volume.*

<details>
<summary>🔍 Click here to view Regional & Seller Marketplace Dashboard</summary>

![Regional & Seller Marketplace Dashboard](images/04_regional_seller_marketplace.png)

</details>

---

## 🛠️ Data Architecture & SQL Pipeline

All raw Olist CSV tables were modeled in T-SQL using a **Medallion Architecture** before connecting to Tableau (view all scripts in `sql/`):

1. **Silver Table Definitions (`sql/01_ddl_silver_tables.sql`):** Creates standardized Silver layer tables with proper data types and constraints.
2. **Custom Scalar Function (`sql/02_fn_to_title_case.sql`):** Defines `fn_to_title_case` to normalize city and product category strings into consistent Title Case.
3. **Silver ETL Stored Procedure (`sql/03_proc_load_silver.sql`):** Truncates and loads cleansed, deduplicated, and enriched records from Bronze into Silver tables.
4. **Gold Star-Schema Views (`sql/04_ddl_gold_views.sql`):** Exposes business-ready analytical views (`fact_orders`, `dim_customers`, `dim_sellers`, `dim_products`, and `dim_date`) directly to Tableau.

---

## 📐 Dashboard Design & Engineering Highlights

- **Unified Multi-Page UX:** Standardized `1200x900` canvas across all 4 tabs with custom navigation pills, 5 aligned KPI cards per page, and a collapsible `Show/Hide` filter drawer.
- **Context-Aware Filtering:** Configured global slicers (`Year`, `Customer State`, `Seller State`, `Product Category`, `Payment Type`, `SLA Status`, `Fulfillment Route`) using `All Values in Context` and targeted sheet exclusions so Top-10 rankings and LOD percentages remain accurate without collapsing single-dimension charts.
- **Visual Consistency:** Built with a cohesive steel-blue (`#4E79A7`) and warm-orange (`#F28E2B`) color system, synchronized `MON 'YY` continuous timelines, and clean `Selected`-only trend labels.

---

## 📁 Repository Structure

```text
├── data/
│   └── (raw / prepared Olist datasets)
├── images/
│   ├── 01_executive_overview.png
│   ├── 02_sales_product_performance.png
│   ├── 03_logistics_sla_operations.png
│   └── 04_regional_seller_marketplace.png
├── sql/
│   ├── 01_ddl_silver_tables.sql
│   ├── 02_fn_to_title_case.sql
│   ├── 03_proc_load_silver.sql
│   └── 04_ddl_gold_views.sql
├── tableau/
│   └── Olist_Ecommerce_Analytics.twbx
├── LICENSE
└── README.md
