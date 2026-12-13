USE [AdventureWorks2025]
GO

/****** Object:  View [dbo].[vw_ProductPerformance]    Script Date: 27. 11. 2026 15:41:21 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

/*
==========================================================
View: dbo.vw_ProductPerformance
Database: AdventureWorks2025

BUSINESS OBJECTIVE:
Analyze product sales performance and identify
top-performing products within each product category.

The analysis supports:
- Identification of best-selling products.
- Product revenue comparisons.
- Sales volume analysis.
- Product ranking within categories.

DEFINITIONS:
- Total Sold Quantity: Total number of units sold.
- Total Revenue: Revenue after discounts,
  excluding tax and freight.
- Total Orders: Number of distinct orders
  containing the product.
- Revenue Rank: Product ranking within its category
  based on total revenue.

GRANULARITY:
One row per product.

FILTERS:
- Shipped orders (Status = 5).
- Finished goods (FinishedGoodsFlag = 1).

PERIOD:
Entire available sales history.

LIMITATIONS:
- Products without sales are not included.
- Revenue ranking is calculated across the entire period.
- Order counts cannot be summed across products
  to calculate the total number of distinct orders.

VALIDATION DEPENDENCY:
dbo.vw_MonthlyProductSales must exist before
running the revenue and quantity comparison.
==========================================================
*/


CREATE OR ALTER VIEW dbo.vw_ProductPerformance
AS

-- =====================================================
-- STEP 1: CALCULATE PRODUCT SALES METRICS
-- =====================================================
-- Aggregate sales quantity, revenue and order counts.
-- Granularity: One row per product.

WITH product_performance AS(

SELECT
pp.ProductID,
pp.Name AS product_name, 
ps.Name AS subcategory_name,
pc.Name AS category_name, 

        -- Total number of units sold
    SUM(OrderQty) AS total_sold_quantity, 

 -- Total revenue after discounts,
 -- excluding tax and freight
   SUM(sd.LineTotal) AS total_revenue,

 -- Number of distinct orders containing the product
    COUNT(DISTINCT sd.SalesOrderID) AS total_orders

FROM Production.Product pp

    -- Connect products with their subcategories
    JOIN Production.ProductSubcategory ps
    ON pp.ProductSubcategoryID = ps.ProductSubcategoryID

        -- Connect subcategories with product categories
    JOIN Production.ProductCategory pc
    ON ps.ProductCategoryID = pc.ProductCategoryID

        -- Connect products with sales order details
    JOIN Sales.SalesOrderDetail sd
    ON pp.ProductID = sd.ProductID

       -- Retrieve order status
    JOIN Sales.SalesOrderHeader sh
    ON sd.SalesOrderID = sh.SalesOrderID
  

     -- Include only finished goods and shipped orders
WHERE FinishedGoodsFlag =1 AND sh.Status = 5

 -- Aggregate sales metrics at product level
    GROUP BY 
pp.ProductID,
pp.Name, 
ps.Name,
pc.Name), 

-- =====================================================
-- STEP 2: RANK PRODUCTS WITHIN EACH CATEGORY
-- =====================================================
-- Rank products from highest to lowest revenue.
-- The ranking restarts for each product category.
--
-- ProductID ensures consistent ranking when
-- products generate identical revenue.
--
-- The highest-revenue product receives rank 1.

revenue_ranking AS(
SELECT
ProductID,
product_name, 
subcategory_name,
category_name, 
total_sold_quantity,
total_revenue, 
total_orders,
  -- Assign a unique ranking within each category
        -- Highest revenue receives rank 1
ROW_NUMBER() OVER(PARTITION BY category_name ORDER BY total_revenue DESC, ProductID) AS revenue_rank
FROM product_performance)

-- =====================================================
-- STEP 3: RETURN FINAL PRODUCT PERFORMANCE DATASET
-- =====================================================
-- Granularity: One row per product.

SELECT
ProductID,
product_name, 
subcategory_name,
category_name, 
total_sold_quantity,
total_revenue, 
total_orders,
revenue_rank
FROM revenue_ranking;
GO

-- Data Quality Checks

SELECT
    ProductID,
    COUNT(*) AS number_of_rows
FROM dbo.vw_ProductPerformance
GROUP BY ProductID
HAVING COUNT(*) > 1;

-- Validate revenue and quantity consistency
-- between product-level and monthly product-level views.
-- Expected result: Identical totals in both queries.

SELECT
    SUM(total_revenue) AS total_revenue,
    SUM(total_sold_quantity) AS total_quantity
FROM dbo.vw_ProductPerformance;

SELECT
    SUM(net_revenue) AS total_revenue,
    SUM(quantity) AS total_quantity
FROM dbo.vw_MonthlyProductSales;

SELECT *
FROM dbo.vw_ProductPerformance
WHERE revenue_rank = 1
ORDER BY total_revenue DESC;
