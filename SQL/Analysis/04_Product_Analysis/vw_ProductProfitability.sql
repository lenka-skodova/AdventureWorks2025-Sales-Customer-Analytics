USE AdventureWorks2025;
GO

-- ============================================================
-- PRODUCT PROFITABILITY ANALYSIS
-- ============================================================
-- Purpose:
-- Analyze revenue, costs, gross profit, gross margin
-- and profit per unit for each sold product.
--
-- Cost methodology:
-- Use historical standard costs valid on the order date.
-- If historical costs are unavailable, use current standard
-- costs as an estimate.
--
-- DEFINITIONS:
-- Net Revenue: Revenue after discounts, excluding tax and freight.
-- Total Cost: Total standard cost of units sold.
-- Gross Profit: Net revenue minus total standard cost.
-- Gross Margin: Gross profit divided by net revenue.
-- Profit per Unit: Gross profit divided by total units sold.
-- Estimated Cost Rows: Number of order lines using
-- current standard cost instead of historical cost.
--
-- OUTPUT FORMAT:
-- Gross margin is expressed as a decimal ratio.
-- Percentage formatting is applied in Power BI.
--
--
-- Data quality:
-- 121,317 order lines validated without JOIN duplicates.
-- 64 order lines require estimated costs.
--
-- Filters: shipped orders (Status = 5), finished goods only.
-- Period: all available sales history.
-- Final granularity: one row per sold product.
--
--
-- LIMITATIONS:
-- Products without sales are not included.
-- Profitability is based on standard costs, not actual costs.
-- Current standard costs are used as estimates when
-- historical costs are unavailable.
-- Historical cost periods must not overlap.
-- ============================================================

CREATE OR ALTER VIEW dbo.vw_ProductProfitability AS

-- 1. Assign unit costs to individual order lines.
-- Granularity: one row per order line.

WITH product_costs AS(
SELECT 
        sod.ProductID,
        p.Name AS product_name,
        sod.SalesOrderDetailID,
        soh.OrderDate,
        sod.OrderQty,
        sod.LineTotal,
        pch.StandardCost AS historical_cost,
        p.StandardCost AS current_cost,

         -- Use current cost only if historical cost is missing.
        COALESCE(pch.StandardCost, p.StandardCost) AS unit_cost,

        -- Calculate total standard cost for each order line.
        sod.OrderQty * COALESCE(pch.StandardCost, p.StandardCost) 
            AS line_cost,
        
        -- Identify order lines with estimated costs.
        CASE WHEN pch.StandardCost IS NULL THEN 'Estimated' ELSE 'Historical' END
        AS cost_source

FROM Sales.SalesOrderDetail sod
    
    JOIN Sales.SalesOrderHeader soh
        ON sod.SalesOrderID = soh.SalesOrderID


     -- Match historical costs valid on the order date.
    -- LEFT JOIN preserves order lines without historical costs.
    -- NULL EndDate indicates an open-ended cost period.
        LEFT JOIN Production.ProductCostHistory pch
        ON sod.ProductID = pch.ProductID
         AND soh.OrderDate >= pch.StartDate
        AND (soh.OrderDate <= pch.EndDate 
        OR pch.EndDate IS NULL)

       -- Retrieve product information and fallback costs.
    JOIN Production.Product p
    ON sod.ProductID = p.ProductID

WHERE soh.Status = 5 
    AND p.FinishedGoodsFlag = 1),

    -- 2. Aggregate quantity, revenue and costs by product.
-- Track the number of order lines with estimated costs.
-- Granularity: one row per product.
    product_summary AS(
    SELECT 
        ProductID,
        product_name, 
        SUM(OrderQty) AS total_sold_quantity,
        SUM(LineTotal) AS net_revenue,
        SUM(line_cost) AS total_cost,
        
        SUM(
        CASE
        WHEN cost_source = 'Estimated' THEN 1 ELSE 0 
        END)AS estimated_cost_rows

    FROM product_costs

    GROUP BY ProductID, 
            product_name)

    
-- 3. Calculate final product profitability metrics.
-- NULLIF prevents division by zero.
-- Gross margin is returned as a decimal ratio for Power BI.
        SELECT
            ProductID,
            product_name, 
            total_sold_quantity,
            net_revenue,
            total_cost,
            net_revenue - total_cost AS gross_profit,
            (net_revenue - total_cost) * 1.0/ NULLIF(net_revenue,0) AS gross_margin_pct,
            (net_revenue - total_cost) *1.0 / NULLIF(total_sold_quantity,0) AS profit_per_unit, 
            estimated_cost_rows

        FROM product_summary;
GO

-- Data validation:
-- Expected at the time of development:
-- 266 sold products and 64 estimated cost order lines.

SELECT
    COUNT(*) AS total_products,
    SUM(total_sold_quantity) AS total_quantity,
    SUM(net_revenue) AS total_revenue,
    SUM(total_cost) AS total_cost,
    SUM(gross_profit) AS total_gross_profit,
    SUM(estimated_cost_rows) AS estimated_cost_rows

FROM dbo.vw_ProductProfitability;
