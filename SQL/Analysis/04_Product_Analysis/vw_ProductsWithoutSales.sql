USE AdventureWorks2025
GO

-- ============================================================
-- PRODUCTS WITHOUT SALES
-- ============================================================
-- Purpose:
-- Identify finished goods without recorded sales
-- during the available order history.
--
-- Methodology:
-- Use NOT EXISTS to identify products without shipped orders.
-- Classify products based on their sales lifecycle.
-- Calculate the observed period without recorded sales.
--
-- Filters: shipped orders (Status = 5), finished goods only.
-- Reference date: latest shipped order date.
-- Granularity: one row per product without recorded sales.
--
---- DEFINITION:
-- Days Without Sales: Number of days between the
-- observation start date and observation end date.
-- The observation period is limited by the available
-- sales history and recorded product selling dates.
--
-- Limitations:
-- Sales before the available order history are unknown.
-- Product availability is based on recorded sales dates,
-- not actual stock availability.
-- DiscontinuedDate is used for status classification only.
-- ============================================================

CREATE OR ALTER VIEW dbo.vw_ProductsWithoutSales AS

-- 1. Define the available sales history.
-- Use actual order dates instead of the current system date.

    WITH reference_date AS(
        SELECT 
            CAST(MIN(OrderDate) AS DATE) first_date,
            CAST(MAX(OrderDate) AS DATE) last_date
        FROM Sales.SalesOrderHeader
        WHERE Status = 5),


        -- 2. Identify products without recorded sales.
        -- Determine product status and observation period.
        analysis_products_without_sales AS(
        SELECT
            p.ProductID,
            p.Name AS product_name,
            p.SellStartDate AS sell_start_date,
            p.SellEndDate AS sell_end_date,
            p.DiscontinuedDate AS discontinued_date,
            p.StandardCost,
            p.ListPrice, 
            rd.first_date, 
            rd.last_date,

            -- Classify product status at the reference date.
            CASE
                WHEN p.DiscontinuedDate <=rd.last_date THEN 'discontinued'
                WHEN p.SellStartDate > rd.last_date THEN 'not_yet_available'
                WHEN P.SellEndDate < rd.last_date THEN 'end_of_sale'
                ELSE 'active'
           END AS product_status,

           -- Start observation at the product launch date
        -- or the beginning of available sales history,
        -- whichever is later.
           CASE 
                WHEN p.SellStartDate < rd.first_date THEN rd.first_date
                ELSE p.SellStartDate
            END AS observation_start_date,

         -- End observation at the product's sell end date
        -- or the end of available sales history,
        -- whichever is earlier.
            CASE
                WHEN  (p.SellEndDate IS NULL OR p.SellEndDate > rd.last_date) THEN rd.last_date
                ELSE  p.SellEndDate
            END AS observation_end_date

        FROM Production.Product p

         -- Assign the same reference dates to every product.
         CROSS JOIN reference_date rd

          -- Exclude products with at least one shipped order.
        WHERE p.FinishedGoodsFlag = 1
		      AND NOT EXISTS(
			        SELECT sod.ProductID

			        FROM Sales.SalesOrderDetail sod
			
				        JOIN Sales.SalesOrderHeader soh
					        ON sod.SalesOrderID = soh.SalesOrderID
					        AND	soh.Status = 5

			        WHERE p.ProductID = sod.ProductID
					        ))

                SELECT
                    ProductID,
                    product_name,
                    sell_start_date,
                    sell_end_date,
                    discontinued_date,
                    StandardCost,
                    ListPrice, 
                    first_date, 
                    last_date,
                    product_status,
                    observation_start_date,
                    observation_end_date,

                    -- 3. Calculate the observed number of days without sales.
                    -- DATEDIFF returns the difference between the two dates.
                    DATEDIFF(DAY,observation_start_date,observation_end_date) AS days_without_sales

                FROM analysis_products_without_sales;
GO

-- Data validation:
-- Expected result at the time of development: 29 products.

SELECT
    COUNT(*) AS total_products_without_sales,
    COUNT(DISTINCT ProductID) AS unique_products,
    MIN(days_without_sales) AS min_days_without_sales,
    MAX(days_without_sales) AS max_days_without_sales

FROM dbo.vw_ProductsWithoutSales;


-- Product status distribution:
-- Identify active products that require further investigation.
SELECT
    product_status,
    COUNT(*) AS total_products

FROM dbo.vw_ProductsWithoutSales

GROUP BY product_status;


SELECT *
FROM dbo.vw_ProductsWithoutSales
WHERE days_without_sales < 0;
