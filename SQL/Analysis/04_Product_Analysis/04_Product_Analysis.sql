/*
============================================================
PROJECT: AdventureWorks - Product Analysis
DATABASE: AdventureWorks2025
TOOL: Microsoft SQL Server Management Studio (SSMS)

OBJECTIVE:
Analyze the product portfolio, sales performance, revenue,
discounts and product repurchase behavior.

BUSINESS LOGIC:
- Product portfolio overview includes all products.
- Sales analysis includes finished goods and shipped
  orders only (FinishedGoodsFlag = 1, Status = 5).
- Order status distribution includes all order statuses
  for data validation purposes.
- Revenue is based on SalesOrderDetail.LineTotal,
  after discounts and excluding tax and freight.

DEPENDENCIES:
- dbo.vw_ProductPerformance
- dbo.vw_MonthlyProductSales
- dbo.vw_ProductRepurchaseAnalysis

Create the required views before running this script.

SQL TECHNIQUES:
- SELECT, DISTINCT, TOP
- Aggregate functions
- CASE WHEN
- INNER JOIN, LEFT JOIN
- GROUP BY, ORDER BY
- Window functions (SUM OVER, ROW_NUMBER)
============================================================
*/
USE AdventureWorks2025;
GO



-- =====================================================
-- 1. PRODUCT PORTFOLIO OVERVIEW
-- =====================================================
-- Analyze the number and share of finished goods
-- in the entire product portfolio.
-- pct_share is expressed on a 0-100 scale.

SELECT
    COUNT(*) AS total_products,
    SUM(CASE WHEN FinishedGoodsFlag = 0 THEN 1 ELSE 0 END)
        AS Non_finished_good,
    SUM(CASE WHEN FinishedGoodsFlag = 1 THEN 1 ELSE 0 END)
        AS Finished_goods,
    SUM(CASE WHEN FinishedGoodsFlag = 1 THEN 1 ELSE 0 END)
        * 100.00 
            / NULLIF(COUNT(*), 0) AS pct_share
FROM Production.Product;


-- =====================================================
-- 2. NUMBER OF SOLD PRODUCTS
-- =====================================================
-- Count distinct finished products included in shipped
-- orders over the entire available sales history.

SELECT
    COUNT(DISTINCT sd.ProductID) AS number_of_sold_products
FROM Sales.SalesOrderDetail sd
JOIN Sales.SalesOrderHeader sh
    ON sd.SalesOrderID = sh.SalesOrderID
JOIN Production.Product pp
    ON sd.ProductID = pp.ProductID
WHERE sh.Status = 5
    AND pp.FinishedGoodsFlag = 1;

-- =====================================================
-- 3. ORDER STATUS DISTRIBUTION
-- =====================================================
-- Validate the distribution of all order statuses.
-- The window aggregate returns the total order count
-- across all status groups.
-- Percentage is expressed on a 0-100 scale.

SELECT
    soh.Status,
    dbo.ufnGetSalesOrderStatusText(soh.Status) AS StatusName,
    COUNT(*) AS NumberOfOrders,
    CAST(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER ()
        AS DECIMAL(6,2)
    ) AS Percentage
FROM Sales.SalesOrderHeader AS soh
GROUP BY soh.Status;

-- =====================================================
-- 4. SOLD PRODUCTS WITHOUT A MATCHING SUBCATEGORY
-- =====================================================
-- Check whether any finished products in shipped orders
-- lack a matching product subcategory.
-- DISTINCT returns each affected product only once.
-- Any returned products require review before using
-- inner joins to product subcategories in sales analysis.

SELECT DISTINCT
    pp.ProductID,
    pp.Name AS product_name,
    pp.ProductSubcategoryID
FROM Production.Product pp
JOIN Sales.SalesOrderDetail sd
    ON pp.ProductID = sd.ProductID
JOIN Sales.SalesOrderHeader sh
    ON sd.SalesOrderID = sh.SalesOrderID
LEFT JOIN Production.ProductSubcategory ps
    ON pp.ProductSubcategoryID = ps.ProductSubcategoryID
WHERE pp.FinishedGoodsFlag = 1
    AND sh.Status = 5
    AND ps.ProductSubcategoryID IS NULL;


-- =====================================================
-- 5. PRODUCT PERFORMANCE OVERVIEW
-- =====================================================
-- Review product sales metrics and revenue rankings
-- within each product category.

SELECT *
FROM dbo.vw_ProductPerformance
ORDER BY category_name, revenue_rank;

-- =====================================================
-- 6. MONTHLY REVENUE AND DISCOUNTS
-- =====================================================
-- Aggregate product-level gross revenue, net revenue
-- and discounts by calendar year and month.

SELECT
    order_year,
    month_number,
    SUM(gross_revenue) AS gross_revenue,
    SUM(net_revenue) AS net_revenue,
    SUM(total_discount) AS total_discount
FROM dbo.vw_MonthlyProductSales
GROUP BY
    order_year,
    month_number
ORDER BY
    order_year,
    month_number;

--=====================================================
-- 7. TOP 10 PRODUCTS BY REVENUE
-- =====================================================
-- Rank products by total revenue across all categories.
-- ProductID provides a deterministic tie-breaker.


SELECT TOP 10
    ProductID,
    product_name,
    category_name,
    subcategory_name,
    total_sold_quantity,
    total_revenue,
    total_orders,
    ROW_NUMBER() OVER (
        ORDER BY total_revenue DESC, ProductID
    ) AS revenue_rank
FROM dbo.vw_ProductPerformance
ORDER BY 
    total_revenue DESC, 
    ProductID;


-- =====================================================
-- 8. TOP 10 PRODUCTS BY SOLD QUANTITY
-- =====================================================
-- Rank products by total units sold across all categories.
-- ProductID provides a deterministic tie-breaker.

    SELECT TOP 10
        ProductID,
        product_name,
        category_name,
        subcategory_name,
        total_sold_quantity,
        total_revenue,
        total_orders,

        ROW_NUMBER() OVER(
            ORDER BY total_sold_quantity DESC, ProductID) 
        AS quantity_rank

    FROM dbo.vw_ProductPerformance

    ORDER BY 
        total_sold_quantity DESC, 
        ProductID;


 -- =====================================================
-- 9. PRODUCT REPURCHASE OVERVIEW
-- =====================================================
-- Review products by the number of customers who purchased
-- the same product in at least two distinct orders.
-- The repurchase rate is calculated in the source view.

SELECT *
FROM dbo.vw_ProductRepurchaseAnalysis
ORDER BY
    repeated_purchase_customers DESC,
    repurchase_rate_pct DESC;


  
