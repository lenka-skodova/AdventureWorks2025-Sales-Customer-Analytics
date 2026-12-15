USE AdventureWorks2025;
GO
--=======================================================
-- Script: active_products_without_sales.sql
-- Database: AdventureWorks2025
-- Purpose: Identify active finished goods without
-- recorded sales in shipped orders and calculate
-- their observation period in days.
--=======================================================

WITH ReferenceDate AS(

--=======================================================
-- BLOCK 1: Reference Date
--=======================================================

SELECT	
	CAST(MIN(soh.OrderDate) AS DATE) AS first_observation_date,
	CAST(MAX(soh.OrderDate) AS DATE) AS last_observation_date
FROM Sales.SalesOrderHeader soh
WHERE soh.Status = 5),

--=======================================================
-- BLOCK 2: Active Products Without Sales
--=======================================================

ProductWithoutSales AS(
SELECT
	p.ProductID,
	p.Name AS product_name,
	p.SellStartDate,
	p.SellEndDate, 
	p.DiscontinuedDate,
	p.StandardCost,
	p.ListPrice, 
	rd.first_observation_date,
	rd.last_observation_date AS observation_end_date,
	CASE 
		WHEN p.SellStartDate > rd.first_observation_date THEN p.SellStartDate
			ELSE rd.first_observation_date
		END AS observation_start_date

FROM Production.Product p

CROSS JOIN ReferenceDate rd

WHERE
	p.FinishedGoodsFlag =1
	AND p.SellStartDate <= rd.last_observation_date
	AND (p.SellEndDate >= rd.last_observation_date OR p.SellEndDate IS NULL)
	AND (p.DiscontinuedDate > rd.last_observation_date OR p.DiscontinuedDate IS NULL)
	AND NOT EXISTS( SELECT
						p2.ProductID

					FROM Production.Product p2

						LEFT JOIN Sales.SalesOrderDetail sod2
							ON sod2.ProductID = p2.ProductID

					LEFT JOIN Sales.SalesOrderHeader soh2
						ON sod2.SalesOrderID = soh2.SalesOrderID

					WHERE soh2.Status = 5
					AND p.ProductID = p2.ProductID))

--=======================================================
-- BLOCK 3: Final Results
--=======================================================

	SELECT
		ProductID,
		product_name,
		SellStartDate,
		SellEndDate,
		DiscontinuedDate,
		StandardCost,
		ListPrice, 
		first_observation_date,
		observation_end_date,
		observation_start_date,
		DATEDIFF(DAY,observation_start_date, observation_end_date)
		AS days_without_sales
	FROM ProductWithoutSales
	ORDER BY days_without_sales DESC;



--=======================================================
-- Validation 1: Product uniqueness
-- Purpose: Verify that each product appears only once.
-- Expected result: row_count = unique_products.
-- Actual result: 14 = 14.
--=======================================================
		WITH ReferenceDate AS(

			SELECT	
				CAST(MIN(soh.OrderDate) AS DATE) AS first_observation_date,
				CAST(MAX(soh.OrderDate) AS DATE) AS last_observation_date
			FROM Sales.SalesOrderHeader soh
			WHERE soh.Status = 5),

			ProductWithoutSales AS(
			SELECT
				p.ProductID,
				p.Name AS product_name,
				p.SellStartDate,
				p.SellEndDate, 
				p.DiscontinuedDate,
				p.StandardCost,
				p.ListPrice, 
				rd.first_observation_date,
				rd.last_observation_date AS observation_end_date,
				CASE 
					WHEN p.SellStartDate > rd.first_observation_date THEN p.SellStartDate
						ELSE rd.first_observation_date
					END AS observation_start_date

			FROM Production.Product p

			CROSS JOIN ReferenceDate rd

			WHERE
				p.FinishedGoodsFlag =1
				AND p.SellStartDate <= rd.last_observation_date
				AND (p.SellEndDate >= rd.last_observation_date OR p.SellEndDate IS NULL)
				AND (p.DiscontinuedDate > rd.last_observation_date OR p.DiscontinuedDate IS NULL)
				AND NOT EXISTS( SELECT
									p2.ProductID

								FROM Production.Product p2

									LEFT JOIN Sales.SalesOrderDetail sod2
										ON sod2.ProductID = p2.ProductID

								LEFT JOIN Sales.SalesOrderHeader soh2
									ON sod2.SalesOrderID = soh2.SalesOrderID

								WHERE soh2.Status = 5
								AND p.ProductID = p2.ProductID))

					SELECT
						COUNT(*) AS row_count,
						COUNT(DISTINCT ProductID) AS unique_products

					FROM ProductWithoutSales;

--=======================================================
-- Validation 2: Check for products with sales
-- Purpose: Verify that none of the identified products
-- appears in shipped orders.
-- Expected result: 0.
-- Actual result: 0.
--=======================================================

WITH ReferenceDate AS(

			SELECT	
				CAST(MIN(soh.OrderDate) AS DATE) AS first_observation_date,
				CAST(MAX(soh.OrderDate) AS DATE) AS last_observation_date
			FROM Sales.SalesOrderHeader soh
			WHERE soh.Status = 5),

	ProductWithoutSales AS(
		SELECT
				p.ProductID,
				p.Name AS product_name,
				p.SellStartDate,
				p.SellEndDate, 
				p.DiscontinuedDate,
				p.StandardCost,
				p.ListPrice, 
				rd.first_observation_date,
				rd.last_observation_date AS observation_end_date,
				CASE 
					WHEN p.SellStartDate > rd.first_observation_date THEN p.SellStartDate
						ELSE rd.first_observation_date
					END AS observation_start_date

		FROM Production.Product p

			CROSS JOIN ReferenceDate rd

		WHERE
				p.FinishedGoodsFlag =1
				AND p.SellStartDate <= rd.last_observation_date
				AND (p.SellEndDate >= rd.last_observation_date OR p.SellEndDate IS NULL)
				AND (p.DiscontinuedDate > rd.last_observation_date OR p.DiscontinuedDate IS NULL)
				AND NOT EXISTS( SELECT
									p2.ProductID

								FROM Production.Product p2

									LEFT JOIN Sales.SalesOrderDetail sod2
										ON sod2.ProductID = p2.ProductID

								LEFT JOIN Sales.SalesOrderHeader soh2
									ON sod2.SalesOrderID = soh2.SalesOrderID

								WHERE soh2.Status = 5
								AND p.ProductID = p2.ProductID))

					SELECT
						COUNT(DISTINCT pws.ProductID) AS products_with_sales

					FROM ProductWithoutSales pws
						
						JOIN Sales.SalesOrderDetail sod
							ON pws.ProductID = sod.ProductID

						JOIN Sales.SalesOrderHeader soh
							ON sod.SalesOrderID = soh.SalesOrderID
					WHERE soh.Status = 5;


--=======================================================
-- KEY FINDING:
-- 14 active finished goods have no recorded sales
-- in shipped orders. All identified products appear
-- to be bicycle components.
--
-- BUSINESS RECOMMENDATION:
-- Verify whether these components are intended for
-- direct sales or internal production before making
-- product portfolio decisions.
--=======================================================
