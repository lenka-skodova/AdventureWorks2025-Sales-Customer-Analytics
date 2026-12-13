USE AdventureWorks2025
GO


-- ============================================================
-- PRODUCT SALES PERFORMANCE ANALYSIS
-- ============================================================
-- Purpose:
-- Evaluate product sales velocity and identify products
-- with below-average sales performance within their category.
--
-- Methodology:
-- Calculate the observed selling period for each product.
-- Convert selling days into approximate 30-day months.
-- Calculate average monthly sold quantity (sales velocity).
-- Compare product sales velocity with the category average.
--
-- DEFINITIONS:
-- Days in Offer: Number of days in the selling period.
-- Months in Offer: Selling days divided by 30.
-- Sales Velocity: Total units sold divided by months in offer.
-- Average Category Velocity: Unweighted average sales
-- velocity of sold products within the same category.
--
-- Classification:
-- above_average, below_average, average.
--
-- Scope: finished goods with recorded shipped orders.
-- Period: all available sales history.
-- Granularity: one row per sold product.
--
-- Limitations:
-- Selling periods are based on recorded product selling dates.
-- Actual product availability may differ.
-- Sales outside recorded selling dates may affect sales velocity.
-- Below-average sales velocity does not necessarily indicate
-- poor profitability.
-- The selling period is not strictly limited to
-- the available sales history.
-- Category benchmarks include only products with sales.
-- Profitability metrics may include estimated costs.
--
-- DEPENDENCIES:
-- dbo.vw_ProductProfitability
-- dbo.vw_DimProduct
--
-- Both views must exist before creating this view.
-- ============================================================

CREATE OR ALTER VIEW dbo.vw_ProductSalesPerformance AS

    WITH reference_date AS(

    -- 1. Define the available sales history.
    -- Use actual order dates instead of the current system date.

        SELECT 
            CAST(MIN(soh.OrderDate) AS DATE) first_date,
            CAST(MAX(soh.OrderDate) AS DATE) last_date
        FROM Sales.SalesOrderHeader soh
        WHERE Status = 5),

-- 2. Retrieve existing product profitability metrics.
-- Determine the selling period for each product.
        observation_period AS(
        SELECT
            pp.ProductID,
            pp.product_name, 
            pp.total_sold_quantity,
            pp.net_revenue,
            pp.total_cost, 
            pp.gross_profit,
            pp.gross_margin_pct,
            pp.profit_per_unit,
            pp.estimated_cost_rows,
            rd.first_date,
            rd.last_date,
              -- Use the recorded product launch date.
            p.SellStartDate AS sell_start_date,
            p.SellEndDate AS sell_end_date,
            p.SellStartDate AS observation_start_date,

 -- If no sell end date is recorded,
-- use the last available order date.
            CASE 
                WHEN p.SellEndDate IS NULL THEN rd.last_date
                ELSE p.SellEndDate
            END AS observation_end_date



        FROM dbo.vw_ProductProfitability pp

    -- Assign reference dates to every product.
        CROSS JOIN reference_date rd

    -- Retrieve product selling dates.
        JOIN Production.Product p
        ON pp.ProductID = P.ProductID),
   
   -- 3. Calculate the duration of the selling period in days.
    days_in_offer AS(
    SELECT 
        ProductID,
        product_name, 
        total_sold_quantity,
        net_revenue,
        total_cost, 
        gross_profit,
        gross_margin_pct,
        profit_per_unit,
        estimated_cost_rows,
        first_date,
        last_date,
        sell_start_date,
        sell_end_date,
        observation_start_date,
        observation_end_date,
        DATEDIFF(DAY, observation_start_date, observation_end_date) AS days_in_offer
        
        FROM observation_period),

-- 4. Convert selling days into approximate months.
-- Use decimal division to preserve partial months.
-- One month is assumed to contain 30 days.
            months_in_offer AS(
            SELECT 
                ProductID,
                product_name, 
                total_sold_quantity,
                net_revenue,
                total_cost, 
                gross_profit,
                gross_margin_pct,
                profit_per_unit,
                first_date,
                last_date,
                sell_start_date,
                sell_end_date,
                observation_start_date,
                observation_end_date,
                days_in_offer *1.0/30 AS number_of_months_in_offer
                
                FROM days_in_offer
                ),

-- 5. Calculate average monthly sold quantity.
-- Join the product dimension to retrieve product categories.
-- NULLIF prevents division by zero.

                sales_velocity AS(
                 SELECT 
                    mo.ProductID,
                    mo.product_name, 
                    dp.category_name,
                    total_sold_quantity,
                    net_revenue,
                    total_cost, 
                    gross_profit,
                    gross_margin_pct,
                    profit_per_unit,
                    observation_start_date,
                    observation_end_date,
                    number_of_months_in_offer,
                    
                    total_sold_quantity 
                        / NULLIF(number_of_months_in_offer,0) 
                    AS sales_velocity

                FROM months_in_offer mo
                    
                    JOIN dbo.vw_DimProduct dp
                        ON mo.ProductID = dp.ProductID),

-- 6. Calculate the average sales velocity within each category.
-- The window function preserves individual product rows
-- while assigning a category-specific benchmark.

                      average_velocity AS( 
                      SELECT
                        ProductID,
                        product_name, 
                        category_name,
                        total_sold_quantity,
                        net_revenue,
                        total_cost, 
                        gross_profit,
                        gross_margin_pct,
                        profit_per_unit,
                        observation_start_date,
                        observation_end_date,
                        number_of_months_in_offer,
                        sales_velocity,
                        
                        AVG(sales_velocity) OVER(PARTITION BY category_name)
                        AS avg_category_velocity

                    FROM sales_velocity)

-- 7. Classify products based on their sales velocity
-- relative to the average velocity of their category.
-- Financial metrics support further profitability analysis.

                        SELECT
                               ProductID,
                                product_name, 
                                category_name,
                                total_sold_quantity,
                                net_revenue,
                                total_cost, 
                                gross_profit,
                                gross_margin_pct,
                                profit_per_unit,
                                observation_start_date,
                                observation_end_date,
                                number_of_months_in_offer,
                                sales_velocity,
                                avg_category_velocity,
                                CASE 
                                    WHEN sales_velocity > avg_category_velocity THEN 'above_average'
                                    WHEN sales_velocity < avg_category_velocity THEN 'below_average'
                                    WHEN sales_velocity = avg_category_velocity THEN 'average'
                                END AS 'sales_performance'

                        FROM average_velocity;
GO


-- Validate selling periods, sales velocity
-- and product performance classification.
-- Expected result: Zero rows.
SELECT *
FROM dbo.vw_ProductSalesPerformance
WHERE number_of_months_in_offer <= 0
    OR sales_velocity IS NULL
    OR sales_velocity < 0
    OR sales_performance IS NULL;

-- Validate product count and classification.

SELECT
    sales_performance,
    COUNT(*) AS total_products
FROM dbo.vw_ProductSalesPerformance
GROUP BY sales_performance;

-- Data validation:
-- Expected result at the time of development:
-- 266 sold products without duplicated ProductIDs.
SELECT
    COUNT(*) AS total_products,
    COUNT(DISTINCT ProductID) AS unique_products,
    SUM(total_sold_quantity) AS total_quantity,
    SUM(net_revenue) AS total_revenue,
    MIN(number_of_months_in_offer) AS min_selling_months,
    MIN(sales_velocity) AS min_sales_velocity,
    MAX(sales_velocity) AS max_sales_velocity

FROM dbo.vw_ProductSalesPerformance;



-- Validate the distribution of sales performance groups
-- within each product category.
SELECT
    category_name,
    sales_performance,
    COUNT(*) AS total_products

FROM dbo.vw_ProductSalesPerformance

GROUP BY
    category_name,
    sales_performance

ORDER BY
    category_name,
    sales_performance;
