/*
====================================================
PROJECT: AdventureWorks - Sales Analysis
DATABASE: AdventureWorks2025
TOOL: Microsoft SQL Server Management Studio (SSMS)

OBJECTIVE:
Analyze sales performance using SQL Server.
The analysis focuses on sales trends, revenue,
orders and sales territories.

BUSINESS LOGIC:
- Only shipped orders (Status = 5) are included.
- Revenue is calculated using SalesOrderHeader.SubTotal,
  excluding tax and freight.

SQL TECHNIQUES:
- Aggregate functions
- GROUP BY
- JOIN
- Common Table Expressions (CTEs)
- Window functions (LAG, DENSE_RANK)
- Date functions
- NULL handling (NULLIF)
====================================================
*/


USE AdventureWorks2025;
GO

/*
============================================================
1. SALES OVERVIEW - KEY PERFORMANCE INDICATORS
============================================================
Business question:
What is the overall sales performance across the entire
available period?

Metrics:
- Total orders
- Total revenue
- Average order value (AOV)
- First and last order date
============================================================
*/

SELECT
	COUNT(SalesOrderID) AS total_orders,
	SUM(SubTotal) AS total_revenue,
	AVG(SubTotal) AS average_order_value,
	MIN(OrderDate) AS first_order_date,
	MAX(OrderDate) AS last_order_date
FROM Sales.SalesOrderHeader
WHERE Status = 5;



/*
============================================================
2. MONTHLY SALES ANALYSIS
============================================================
Business question:
How do monthly revenue and order volumes change over time?

Approach:
- Aggregate revenue and orders by year and month.
- Use LAG to retrieve the previous month's revenue.
- Calculate Month-over-Month (MoM) revenue growth.

Note:
LAG assumes consecutive months are present in the dataset.
NULLIF prevents division by zero.
============================================================
*/


WITH monthly_sales AS(
	SELECT
		YEAR(OrderDate) AS year,
		MONTH(OrderDate) AS month,
		COUNT(SalesOrderID) AS total_orders,
		SUM(SubTotal) AS monthly_revenue
	FROM Sales.SalesOrderHeader
	WHERE Status = 5
	GROUP BY 
		YEAR(OrderDate), 
		MONTH(OrderDate)
		),

previous_month AS(
	SELECT
		year,
		month,
		total_orders,
		monthly_revenue,
		LAG(monthly_revenue) OVER (
			ORDER BY year, month) 
		AS previous_month_revenue
	FROM monthly_sales)

SELECT
	year,
	month,
	total_orders,
	monthly_revenue,
	previous_month_revenue,
	(monthly_revenue -previous_month_revenue) 
		/NULLIF(previous_month_revenue, 0) * 100 
	AS MoM_Growth_pct
FROM previous_month
ORDER BY 
	year,
	month;


/*
============================================================
3. YEARLY SALES ANALYSIS
============================================================
Business question:
How has annual revenue changed compared to the previous year?

Approach:
- Aggregate revenue and orders by year.
- Use LAG to retrieve the previous year's revenue.
- Calculate Year-over-Year (YoY) revenue growth.

Note:
Partial years are not directly comparable with full years.
For an accurate comparison, use equivalent reporting periods.
============================================================
*/

WITH yearly_revenue AS(
	SELECT
		YEAR(OrderDate) AS year,
		COUNT(SalesOrderID) AS total_orders,
		SUM(SubTotal) AS yearly_revenue
	FROM Sales.SalesOrderHeader
	WHERE Status = 5
	GROUP BY 
		YEAR(OrderDate)),

previous_year AS(
	SELECT
		year,
		total_orders,
		yearly_revenue,
		LAG(yearly_revenue) OVER (
			ORDER BY year) 
		AS previous_year_revenue
	FROM yearly_revenue)

SELECT
	year,
	total_orders,
	yearly_revenue,
	previous_year_revenue,
	(yearly_revenue - previous_year_revenue)
		/ NULLIF(previous_year_revenue,0) *100 
	AS YoY_Growth_pct
FROM previous_year
ORDER BY year
;

/*
============================================================
4. SALES TERRITORY ANALYSIS
============================================================
Business question:
Which sales territories generate the highest revenue
within each country?

Metrics:
- Total orders
- Total revenue
- Average order value (AOV)
- Revenue rank within each country

Approach:
- Join sales orders with sales territory information.
- Aggregate sales metrics by territory and country.
- Use DENSE_RANK to rank territories within each country.
============================================================
*/


WITH region_revenue AS(
	SELECT
		st.Name,
		st.CountryRegionCode,
		COUNT(soh.SalesOrderID) AS total_orders,
		SUM(soh.SubTotal) AS total_revenue,
		AVG(soh.SubTotal) AS average_order_value

	FROM Sales.SalesTerritory st

	JOIN Sales.SalesOrderHeader soh
		ON st.TerritoryID = soh.TerritoryID

	WHERE soh.Status = 5

	GROUP BY 
		st.Name, 
		st.CountryRegionCode)

SELECT
	Name,
    CountryRegionCode,
	total_orders,
	total_revenue,
	average_order_value,
	DENSE_RANK() OVER (
		PARTITION BY CountryRegionCode
		ORDER BY total_revenue DESC) 
	AS revenue_rank
FROM region_revenue
ORDER BY 
	CountryRegionCode,
    revenue_rank;
