USE [AdventureWorks2025]
GO

/****** Object:  View [dbo].[vw_MonthlyProductSales]    Script Date: 27. 11. 2026 15:30:34 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

/*
==========================================================
View: dbo.vw_MonthlyProductSales
Database: AdventureWorks2025

BUSINESS OBJECTIVE:
Analyze monthly product sales performance, revenue,
discounts and average selling prices.

The analysis supports:
- Monthly sales trend analysis.
- Product and category performance comparisons.
- Discount analysis.
- Average selling price monitoring.

DEFINITIONS:
- Quantity: Total number of units sold.
- Gross Revenue: Revenue before discounts.
- Total Discount: Difference between gross and net revenue.
- Net Revenue: Revenue after discounts, excluding
  tax and freight.
- Average Selling Price: Net revenue per unit sold.
- Total Orders: Number of distinct orders containing
  the product within the month.
- Total Cost: Total standard cost of units sold.
  Historical standard costs are matched to the order date.
  Current standard costs are used when historical costs
  are unavailable.
- Estimated Cost Rows: Number of order lines where
  current standard cost is used instead of historical cost.

GRANULARITY:
One row per product and calendar month with sales.

FILTERS:
- Shipped orders (Status = 5).
- Finished goods (FinishedGoodsFlag = 1).

PERIOD:
Entire available sales history.

LIMITATIONS:
- Products without sales are not included.
- Months without product sales are not returned.
- Order counts and average selling prices cannot be
  directly summed across products.
- Profitability calculations may include estimated costs
  when historical standard costs are unavailable.
- Historical cost periods must not overlap to avoid
  duplicate sales records.
==========================================================
*/


CREATE OR ALTER VIEW [dbo].[vw_MonthlyProductSales]
AS

SELECT
    -- Identify the sales period
            YEAR(sh.OrderDate) AS order_year,
            MONTH(sh.OrderDate) AS month_number,

     -- Convert the order date to the first day of the month
            CAST(DATETRUNC(month,sh.OrderDate) AS DATE) AS month_start,

    -- Product identification and classification
        pp.ProductID,
        pp.Name AS product_name, 
        ps.Name AS subcategory_name,
        pc.Name AS category_name, 

        -- Total standard costs based on the order date.
        -- Use current standard cost if historical cost is unavailable.
        SUM(sd.OrderQty * COALESCE(pch.StandardCost, pp.StandardCost))
        AS total_cost,

        -- Total number of units sold
        SUM(OrderQty) AS quantity, 

            -- Gross revenue before discounts
        SUM(sd.OrderQty * sd.UnitPrice) AS gross_revenue,

        -- Total discount: Gross Revenue - Net Revenue
        SUM(sd.OrderQty * sd.UnitPrice - sd.LineTotal) AS total_discount,

   -- Net revenue after discounts, excluding tax and freight
        SUM(sd.LineTotal) AS   net_revenue,

   -- Weighted average selling price per unit
    -- NULLIF prevents division by zero
            SUM(sd.LineTotal) *1.0/ NULLIF(SUM(OrderQty),0) AS average_selling_price,

    -- Number of distinct orders containing the product
           COUNT(DISTINCT sd.SalesOrderID) AS total_orders,

    -- Count order lines with estimated costs.
            SUM(
                CASE
                    WHEN pch.StandardCost IS NULL THEN 1
                    ELSE 0
                END
            ) AS estimated_cost_rows

FROM Production.Product pp

    -- Connect products with their subcategories
    JOIN Production.ProductSubcategory ps
    ON pp.ProductSubcategoryID = ps.ProductSubcategoryID

        -- Connect subcategories with product categories
    JOIN Production.ProductCategory pc
    ON ps.ProductCategoryID = pc.ProductCategoryID

         -- Retrieve product sales transactions
    JOIN Sales.SalesOrderDetail sd
    ON pp.ProductID = sd.ProductID

     -- Retrieve order dates and order status
    JOIN Sales.SalesOrderHeader sh
    ON sd.SalesOrderID = sh.SalesOrderID

    -- Match historical standard costs to the order date
    LEFT JOIN Production.ProductCostHistory pch
    ON pp.ProductID = pch.ProductID
        AND sh.OrderDate >= pch.StartDate
        AND (
            sh.OrderDate <= pch.EndDate
            OR pch.EndDate IS NULL
        )
  

     -- Include only finished goods and shipped orders
WHERE FinishedGoodsFlag =1 AND sh.Status = 5

        -- Aggregate sales metrics at product and month level
        GROUP BY 
               YEAR(sh.OrderDate), 
               MONTH(sh.OrderDate),
              CAST(DATETRUNC(month,sh.OrderDate) AS DATE),
        pp.ProductID,
        pp.Name, 
        ps.Name,
        pc.Name;
GO

-- Validate monthly product sales metrics

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT ProductID) AS total_products,
    SUM(quantity) AS total_quantity,
    SUM(net_revenue) AS total_revenue,
    SUM(total_cost) AS total_cost,
    SUM(net_revenue) - SUM(total_cost) AS gross_profit,
    SUM(estimated_cost_rows) AS estimated_cost_rows

FROM dbo.vw_MonthlyProductSales;

