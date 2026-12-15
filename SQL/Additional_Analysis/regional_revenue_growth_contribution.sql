USE AdventureWorks2025;
GO

--=======================================================
-- Script: regional_revenue_growth_contribution.sql
-- Database: AdventureWorks2025
-- Purpose: Analyse regional revenue growth between
-- 2023 and 2024 and identify each region's contribution
-- to total company revenue growth.
--=======================================================

--=======================================================
-- BLOCK 1: Regional Revenue by Year
--=======================================================
WITH RevenueByRegion AS(

	SELECT
		st.[Group] AS region,
		SUM(
			CASE WHEN YEAR(soh.OrderDate) = 2023 THEN soh.SubTotal ELSE 0 END)
		AS revenue_2023, 

		SUM(
			CASE WHEN YEAR(soh.OrderDate) = 2024 THEN soh.SubTotal ELSE 0 END)
		AS revenue_2024

	FROM Sales.SalesTerritory st
	JOIN Sales.SalesOrderHeader soh
		ON st.TerritoryID = soh.TerritoryID

	WHERE soh.Status = 5
		AND YEAR(soh.OrderDate) IN(2023, 2024)
	GROUP BY st.[Group]),

	--=======================================================
-- BLOCK 2: Revenue Growth and YoY Change
--=======================================================

	RevenueDifference AS(
	SELECT
		region,
		revenue_2023, 
		revenue_2024,
		
		revenue_2024 - revenue_2023 AS revenue_difference,
		
		(revenue_2024 - revenue_2023) *100
			/ NULLIF(revenue_2023,0)
		AS yoy_change_pct,
	
		SUM(revenue_2024 - revenue_2023) 
			OVER() 
		AS company_revenue_growth
	FROM RevenueByRegion)

--=======================================================
-- BLOCK 3: Regional Contribution to Revenue Growth
--=======================================================
	
	SELECT 
		region,
		revenue_2023, 
		revenue_2024,
		revenue_difference,
		yoy_change_pct,
		company_revenue_growth,

		revenue_difference *100
			/ NULLIF(company_revenue_growth,0)
		AS growth_contribution_pct
	FROM RevenueDifference
	ORDER BY growth_contribution_pct DESC;


--=======================================================
-- KEY FINDING:
-- Europe was the main driver of revenue growth in 2024,
-- contributing 52.56% of the company's total YoY revenue
-- increase.
-- European revenue increased by 172.10%, from $3.69M
-- in 2023 to $10.03M in 2024.
--
-- BUSINESS RECOMMENDATION:
-- Evaluate regional profitability alongside revenue
-- growth before making further investment decisions.
--=======================================================
