USE AdventureWorks2025
GO

/*
==========================================================
View: dbo.vw_OrderProfitabilityAnalysis
Database: AdventureWorks2025

BUSINESS OBJECTIVE:
Analyze revenue and standard costs at order level
to support order profitability analysis.

DEFINITIONS:
- Net Revenue: Revenue after discounts, excluding
  tax and freight.
- Total Cost: Total standard cost of units sold.
  Historical standard costs are matched to the order date.
  Current standard costs are used when historical costs
  are unavailable.
- Estimated Cost Rows: Number of order lines using
  current standard cost instead of historical cost.

GRANULARITY:
One row per SalesOrderID.

FILTERS:
- Shipped orders (Status = 5).
- Finished goods (FinishedGoodsFlag = 1).

PERIOD:
Entire available sales history.

LIMITATIONS:
- Profitability is based on standard costs, not actual costs.
- Historical cost periods must not overlap.
- Profitability calculations may include estimated costs.
==========================================================
*/

CREATE OR ALTER VIEW dbo.vw_OrderProfitabilityAnalysis AS

	SELECT 
		soh.SalesOrderID,

		 -- Net revenue after discounts, excluding tax and freight.
		SUM(sod.LineTotal) AS net_revenue, 

		  -- Calculate standard costs using historical costs.
		-- Use current standard costs when historical costs are missing.
		SUM(sod.OrderQty * COALESCE(pch.StandardCost, p.StandardCost)) AS
		total_cost,
	
		-- Count order lines with estimated costs.
		 SUM(
				CASE
					 WHEN pch.StandardCost IS NULL THEN 1
					 ELSE 0
				  END
				) AS estimated_cost_rows

	FROM Sales.SalesOrderDetail sod
		JOIN Production.Product p
			ON sod.ProductID = p.ProductID

			JOIN Sales.SalesOrderHeader soh
			ON sod.SalesOrderID = soh.SalesOrderID

		LEFT JOIN Production.ProductCostHistory pch
			ON p.ProductID = pch.ProductID
			AND soh.OrderDate >= pch.StartDate
			AND (soh.OrderDate <= pch.EndDate OR pch.EndDate IS NULL)

		JOIN Production.ProductSubcategory ps
			ON p.ProductSubcategoryID = ps.ProductSubcategoryID

		JOIN Production.ProductCategory pc
			ON ps.ProductCategoryID = pc.ProductCategoryID


	WHERE soh.Status = 5
		AND p.FinishedGoodsFlag = 1

	GROUP BY soh.SalesOrderID;
GO
		

-- Review order-level profitability data.

SELECT * FROM dbo.vw_OrderProfitabilityAnalysis


-- Validate order count, revenue and standard costs.
SELECT 
COUNT(SalesOrderID) AS total_orders,
SUM(net_revenue)AS total_revenue,
SUM(total_cost) AS total_cost
FROM dbo.vw_OrderProfitabilityAnalysis



