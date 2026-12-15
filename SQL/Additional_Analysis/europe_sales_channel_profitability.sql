USE AdventureWorks2025;
GO 

--=======================================================
-- Script: europe_sales_channel_profitability.sql
-- Database: AdventureWorks2025
-- Purpose: Evaluate whether European revenue growth
-- in 2024 was accompanied by improved profitability.
-- Compare online and non-online sales channels
-- between 2023 and 2024.
--=======================================================

--=======================================================
-- 	BLOCK 1: BUILD BASE SALES DATASET
--=======================================================
WITH BaseSales AS(
	SELECT
		soh.OrderDate AS OrderDate,
		soh.OnlineOrderFlag,
		soh.SalesOrderID,
		sod.SalesOrderDetailID,
		p.ProductID,
		p.StandardCost,
		sod.OrderQty,
		sod.LineTotal

	FROM Sales.SalesOrderHeader soh

		LEFT JOIN Sales.SalesTerritory st
			ON soh.TerritoryID = st.TerritoryID

		LEFT JOIN Sales.SalesOrderDetail sod
			ON soh.SalesOrderID = sod.SalesOrderID

		LEFT JOIN Production.Product p
			ON sod.ProductID = p.ProductID

	WHERE soh.Status = 5
		AND YEAR(soh.OrderDate) IN(2023, 2024)
		AND st.[Group] = 'Europe'),

--=======================================================
-- 	BLOCK 2: MATCH HISTORICAL PRODUCT COSTS
--=======================================================

	SalesWithCosts AS(
	SELECT
		bs.OrderDate,
		bs.OnlineOrderFlag,
		bs.SalesOrderID,
		bs.SalesOrderDetailID,
		bs.ProductID,
		bs.OrderQty,
		bs.LineTotal,
		COALESCE(pch.StandardCost,bs.StandardCost) AS unit_cost,
		CASE
			WHEN pch.StandardCost IS NULL THEN 1
			ELSE 0
		END AS is_estimated_cost
	FROM BaseSales bs
		
		LEFT JOIN Production.ProductCostHistory pch
		ON bs.ProductID = pch.ProductID
		AND bs.OrderDate >= pch.StartDate
		AND (bs.OrderDate <= pch.EndDate OR pch.EndDate IS NULL)),

--=======================================================
-- 	BLOCK 3: CALCULATE SALES PROFITABILITY
--=======================================================

SalesProfitability AS(
		SELECT 
			OrderDate,
			OnlineOrderFlag,
			SalesOrderID,
			SalesOrderDetailID,
			ProductID, 
			OrderQty,
			Unit_cost,
			is_estimated_cost,
			OrderQty * unit_cost AS total_cost,
			LineTotal,
			LineTotal - (OrderQty * unit_cost)
				AS gross_profit
		FROM SalesWithCosts),

--=======================================================
-- 	BLOCK 4: AGGREGATE SALES CHANNEL PERFORMANCE
--=======================================================

	ChannelSummary AS(	
		SELECT
		YEAR(OrderDate) AS order_year, 
		CASE 
			WHEN OnlineOrderFlag = 1 THEN 'Online'
			ELSE 'Non-online' END
		AS sales_channel, 
		COUNT(DISTINCT SalesOrderID) AS total_orders,
		SUM(OrderQty) AS total_quantity,
		SUM(LineTotal) AS net_revenue,
		SUM(total_cost) AS total_cost,
		SUM(gross_profit) AS gross_profit
		
		FROM SalesProfitability
		GROUP BY 
			YEAR(OrderDate),
			CASE WHEN OnlineOrderFlag = 1 THEN 'Online'
			ELSE 'Non-online' END)

--=======================================================
-- 	BLOCK 5: FINAL RESULTS
--=======================================================

		SELECT
			order_year, 
			sales_channel, 
			total_orders,
			total_quantity, 
			net_revenue, 
			total_cost, 
			gross_profit, 
			gross_profit *100
				/ NULLIF(net_revenue,0)
			AS gross_margin_pct

		FROM ChannelSummary
		ORDER BY 
			order_year,
			sales_channel;

--=======================================================
-- KEY FINDING:
-- European non-online gross margin declined from
-- 4.28% in 2023 to -3.22% in 2024.
--
-- Online gross margin increased from 40.55% in 2023
-- to 41.08% in 2024.
--
-- Revenue growth was therefore accompanied by
-- deteriorating profitability in the non-online channel.
--
-- BUSINESS RECOMMENDATION:
-- Investigate selling prices, discounts, product mix
-- and product costs in the European non-online channel
-- to support sustainable and profitable growth.
--=======================================================
