
--=======================================================
-- Script: regional_profitability_analysis.sql
-- Database: AdventureWorks2025
-- Purpose: Evaluate regional profitability, revenue
-- contribution and gross profit contribution using
-- historical standard product costs.
--=======================================================

USE AdventureWorks2025;
GO

-- ==================================================
-- BLOCK 1: BUILD SALES DATASET WITH HISTORICAL COSTS
-- ==================================================

WITH SalesWithCosts AS(
	SELECT
		st.[Group] AS region,
		soh.SalesOrderID,
		sod.SalesOrderDetailID,
		sod.OrderQty,
		sod.LineTotal,
	-- Use historical standard cost when available.
	-- Otherwise, use current standard cost as an estimate.
		COALESCE(pch.StandardCost,p.StandardCost) AS unit_cost,
		sod.OrderQty * COALESCE(pch.StandardCost,p.StandardCost)
			AS total_cost,
		sod.LineTotal - sod.OrderQty * COALESCE(pch.StandardCost,p.StandardCost)
			AS gross_profit,
		CASE WHEN pch.StandardCost IS NULL THEN 1 ELSE 0
			END AS is_estimated_cost

	FROM Sales.SalesOrderHeader soh
	
		LEFT JOIN Sales.SalesOrderDetail sod
			ON soh.SalesOrderID = sod.SalesOrderID

		LEFT JOIN Sales.SalesTerritory st
			ON soh.TerritoryID = st.TerritoryID

		LEFT JOIN Production.Product p
			ON sod.ProductID = p.ProductID

-- Match the historical product cost valid on the order date.
-- Preserve sales records even if historical costs are missing.

		LEFT JOIN Production.ProductCostHistory pch
			ON p.ProductID = pch.ProductID
			AND soh.OrderDate >= pch.StartDate
			AND (soh.OrderDate <=pch.EndDate OR pch.EndDate IS NULL)

	WHERE soh.Status =5),

-- ==================================================
-- BLOCK 2: AGGREGATE REGIONAL PROFITABILITY
-- ==================================================

SalesProfitability AS(
	SELECT	
		region,
		COUNT(DISTINCT SalesOrderID) AS total_orders,
		SUM(OrderQty) AS total_quantity,
		SUM(LineTotal) AS net_revenue,
		SUM(total_cost) AS total_cost,
		SUM(gross_profit) AS gross_profit,
		SUM(gross_profit) / NULLIF(SUM(LineTotal),0) *100 AS gross_margin_pct
		
	FROM SalesWithCosts
	GROUP BY region)

-- ==================================================
-- BLOCK 3: CALCULATE AND DISPLAY FINAL METRICS
-- ==================================================

	SELECT 
		region,
		total_orders,
		total_quantity, 
		net_revenue,
		total_cost,
		gross_profit,
		SUM(gross_profit)OVER() AS total_gross_profit,
		gross_profit / NULLIF (SUM(gross_profit)OVER(),0) *100 AS gross_profit_share_pct,
		gross_margin_pct,
		SUM(net_revenue)OVER() AS total_revenue,
		net_revenue / NULLIF(SUM(net_revenue)OVER(),0) *100 AS revenue_share_pct
	FROM SalesProfitability
	ORDER BY gross_profit DESC;

-- ==================================================
-- BLOCK 4: DATA VALIDATION
-- Validation results:
-- Total rows: 121,317
-- Unique order details: 121,317
-- Total orders: 31,465
-- Estimated cost rows: 64
-- Estimated cost rows percentage: 0.0528%
-- Missing unit costs: 0
-- ==================================================
	
WITH SalesWithCosts AS(
	SELECT
		st.[Group] AS region,
		soh.SalesOrderID,
		sod.SalesOrderDetailID,
		sod.OrderQty,
		sod.LineTotal,
		COALESCE(pch.StandardCost,p.StandardCost) AS unit_cost,
		sod.OrderQty * COALESCE(pch.StandardCost,p.StandardCost)
			AS total_cost,
		sod.LineTotal - sod.OrderQty * COALESCE(pch.StandardCost,p.StandardCost)
			AS gross_profit,
		CASE WHEN pch.StandardCost IS NULL THEN 1 ELSE 0
			END AS is_estimated_cost

	FROM Sales.SalesOrderHeader soh
	
		LEFT JOIN Sales.SalesOrderDetail sod
			ON soh.SalesOrderID = sod.SalesOrderID

		LEFT JOIN Sales.SalesTerritory st
			ON soh.TerritoryID = st.TerritoryID

		LEFT JOIN Production.Product p
			ON sod.ProductID = p.ProductID

		LEFT JOIN Production.ProductCostHistory pch
			ON p.ProductID = pch.ProductID
			AND soh.OrderDate >= pch.StartDate
			AND (soh.OrderDate <=pch.EndDate OR pch.EndDate IS NULL)

	WHERE soh.Status =5)

	SELECT COUNT(*) AS rows_count,
			COUNT(DISTINCT SalesOrderDetailID) AS unique_details,
			COUNT(DISTINCT SalesOrderID)AS total_orders,
			SUM(LineTotal)AS net_revenue,
			SUM(is_estimated_cost) AS estimated_cost_rows,
			COUNT(*) - COUNT(unit_cost) AS missing_costs,
			SUM(is_estimated_cost) *100.0/ NULLIF(COUNT(DISTINCT SalesOrderDetailID),0)
			AS estimated_cost_pct

	FROM SalesWithCosts;


-- Validation: Baseline order detail count

SELECT
    COUNT(*) AS baseline_row_count
FROM Sales.SalesOrderHeader soh
JOIN Sales.SalesOrderDetail sod
    ON soh.SalesOrderID = sod.SalesOrderID
WHERE soh.Status = 5;

--=======================================================
-- KEY FINDING:
-- Pacific generates approximately 9.7% of total revenue
-- and 28.5% of total gross profit, achieving the highest
-- regional gross margin of 33.57%.
--
-- North America generates 72.2% of total revenue but
-- has the lowest regional gross margin of 6.87%.
--
-- BUSINESS RECOMMENDATION:
-- Investigate the drivers of low profitability in
-- North America and evaluate growth opportunities
-- in more profitable regions.
--=======================================================
