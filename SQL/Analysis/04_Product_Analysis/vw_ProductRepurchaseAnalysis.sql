USE [AdventureWorks2025];
GO      

/*
==========================================================
View: dbo.vw_ProductRepurchaseAnalysis
Database: AdventureWorks2025

BUSINESS OBJECTIVE:
Identify products purchased repeatedly by individual
customers and calculate the product repurchase rate.

DEFINITIONS:
- Repeat Product Customer: Customer who purchased
  the same product in at least two distinct shipped orders.
- Total Customers: Number of unique customers
  who purchased the product.
- Repeated Purchase Customers: Number of customers
  who purchased the same product in at least two orders.
- Repurchase Rate: Repeated purchase customers
  divided by total customers.

OUTPUT FORMAT:
Repurchase rate is expressed as a ratio between 0 and 1.
Percentage formatting is applied in Power BI.

GRANULARITY:
One row per product.

FILTERS:
- Shipped orders (Status = 5).
- Finished goods (FinishedGoodsFlag = 1).

PERIOD:
Entire available sales history.

LIMITATIONS:
- Products without sales are not included.
- Multiple units purchased within a single order
  do not qualify as a repeated purchase.
- Customer counts cannot be summed across products
  to calculate the total number of distinct customers.
- Products with a small customer base may have
  a misleadingly high repurchase rate.


VALIDATION DEPENDENCY:
dbo.vw_RepeatCustomerProducts must exist before
running the customer count comparison.
==========================================================
*/
    
CREATE OR ALTER VIEW dbo.vw_ProductRepurchaseAnalysis
AS

-- STEP 1: Analyze purchase frequency per customer and product
-- Granularity: One row per customer and product

  WITH customer_product_orders AS(
    SELECT 
          soh.CustomerID,
          sod.ProductID,
          p.Name AS product_name,
          pc.Name AS category_name,
          -- Count distinct orders per customer and product
                COUNT(DISTINCT sod.SalesOrderID) AS total_orders

    FROM Sales.SalesOrderHeader soh

  -- Retrieve order line items
        JOIN Sales.SalesOrderDetail sod
            ON soh.SalesOrderID = sod.SalesOrderID

    -- Retrieve product information
        JOIN Production.Product p
            ON sod.ProductID = p.ProductID

-- Retrieve product subcategories
      JOIN Production.ProductSubcategory psc
       ON p.ProductSubcategoryID = psc.ProductSubcategoryID
       
     -- Retrieve product categories
       JOIN Production.ProductCategory pc
       ON psc.ProductCategoryID = pc.ProductCategoryID

      -- Include only shipped orders and finished goods
             WHERE soh.Status = 5 
                    AND p.FinishedGoodsFlag = 1
    GROUP BY soh.CustomerID,
            sod.ProductID,
            p.Name,
            pc.Name),


-- STEP 2: Calculate customer metrics at product level
-- Granularity: One row per product

  repeated_purchase_customers AS(
    SELECT
        ProductID,
        product_name,
        category_name,
 --Count unique customers who purchased the product
       COUNT(CustomerID) AS total_customers,

 -- Count customers who purchased the same product
 -- in at least two distinct orders
       SUM(
           CASE WHEN total_orders> 1 THEN 1 ELSE 0 END)
                AS repeated_purchase_customers

    FROM customer_product_orders

    GROUP BY ProductID,
            product_name,
             category_name)

-- STEP 3: Calculate the product repurchase rate

    SELECT
        ProductID,
        product_name,
        category_name,
        total_customers,
        repeated_purchase_customers, 

    -- Calculate the proportion of customers
    -- who purchased the same product repeatedly.
    -- 1.0 ensures decimal division.
       -- NULLIF prevents division by zero
        repeated_purchase_customers *1.0
            / NULLIF(total_customers,0) 
        AS repurchase_rate_pct
        FROM repeated_purchase_customers;
GO

-- Validate the view and sort the results

SELECT *
FROM dbo.vw_ProductRepurchaseAnalysis
ORDER BY
    repeated_purchase_customers DESC,
    repurchase_rate_pct DESC;


-- Validate product-level granularity

SELECT
    ProductID,
    COUNT(*) AS number_of_rows

FROM dbo.vw_ProductRepurchaseAnalysis

GROUP BY ProductID

HAVING COUNT(*) > 1;

-- Validate customer counts and repurchase rates

SELECT *
FROM dbo.vw_ProductRepurchaseAnalysis

WHERE repeated_purchase_customers > total_customers
    OR repeated_purchase_customers < 0
    OR total_customers <= 0
    OR repurchase_rate_pct < 0
    OR repurchase_rate_pct > 1
    OR repurchase_rate_pct IS NULL;


    -- Product repurchase customers cannot exceed
-- the number of repeat customers buying the product

SELECT
    pr.ProductID,
    pr.product_name,
    pr.repeated_purchase_customers,
    rc.total_customers AS repeat_customers

FROM dbo.vw_ProductRepurchaseAnalysis pr

LEFT JOIN dbo.vw_RepeatCustomerProducts rc
    ON pr.ProductID = rc.ProductID

WHERE pr.repeated_purchase_customers >
      COALESCE(rc.total_customers, 0);


SELECT TOP 20
    ProductID,
    product_name,
    category_name,
    total_customers,
    repeated_purchase_customers,
    repurchase_rate_pct

FROM dbo.vw_ProductRepurchaseAnalysis

ORDER BY repurchase_rate_pct DESC;
