USE [AdventureWorks2025]
GO


/****** Object:  View [dbo].[vw_CustomerRFM]    Script Date: 27. 11. 2026 14:27:32 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO
/*
==========================================================
View: dbo.vw_CustomerRFM
Database: AdventureWorks2025

BUSINESS OBJECTIVE:
Segment customers based on their purchasing behavior
using Recency, Frequency and Monetary value.

GRANULARITY:
One row per customer with at least one shipped order.

BUSINESS LOGIC:
- Only shipped orders (Status = 5) are included.
- The reference date is the latest shipped order date.
- Revenue is calculated using SalesOrderHeader.SubTotal.
- The analysis covers the entire available sales history.

MONETARY METHODOLOGY:
Fixed thresholds derived from customer revenue percentiles.
P25 = 54.98
P50 = 548.98
P75 = 2822.39

Final thresholds: 50, 550 and 3000.

Customers with equal monetary values receive equal scores.
==========================================================
*/

CREATE OR ALTER VIEW dbo.vw_CustomerRFM AS

/*
============================================================
1. REFERENCE DATE
============================================================
Use the latest shipped order date as the reference point
for calculating customer recency.
============================================================
*/
WITH reference_date AS(
    SELECT
        CAST(MAX(soh.OrderDate) AS DATE) AS max_date 
    FROM Sales.SalesOrderHeader soh
    WHERE soh.Status = 5),

/*
============================================================
2. CUSTOMER RFM METRICS
============================================================
Calculate the last order date, days since the last order,
number of shipped orders and total revenue per customer.
============================================================
*/
customer_rfm AS(
    SELECT
        c.CustomerID,
        CONCAT(p.FirstName, ' ', p.LastName) AS customer_name,
        CAST(MAX(soh.OrderDate) AS DATE) AS last_order_date,

        -- Recency   - days since the customer's last order
        DATEDIFF(DAY,CAST(MAX(soh.OrderDate) AS DATE), rd.max_date) AS recency_days, 

        -- Frequency - total number of orders
        COUNT(soh.SalesOrderID) AS frequency,

        -- Monetary  - total order value (SubTotal)
        SUM(soh.SubTotal) AS monetary
    FROM Sales.Customer c

    JOIN Sales.SalesOrderHeader soh
        ON c.CustomerID = soh.CustomerID


    LEFT JOIN Person.Person p
        ON p.BusinessEntityID = c.PersonID

    CROSS JOIN reference_date rd

    WHERE soh.Status = 5
    GROUP BY c.CustomerID,CONCAT(p.FirstName, ' ', p.LastName), rd.max_date),

/*
============================================================
3. RFM SCORING
============================================================
Assign scores from 1 to 4 for each RFM dimension.
Higher scores represent more favorable purchasing behavior.

Monetary: fixed revenue thresholds (50, 550, 3000).
Recency: fixed intervals of 3, 6 and 12 calendar months.
Frequency: 1, 2, 3-4 or 5+ shipped orders.
============================================================
*/
rfm_scoring AS(
    SELECT
        CustomerID,
        customer_name,
        last_order_date,
        recency_days,
        frequency,
        monetary,

    -- MONETARY SCORE:
    -- Fixed monetary thresholds based on the observed
    -- customer revenue distribution (P25, P50 and P75).
    -- Customers with equal revenue receive equal scores.

    CASE
        WHEN monetary <= 50 THEN 1
        WHEN monetary <= 550 THEN 2
        WHEN monetary <= 3000 THEN 3
        ELSE 4
    END AS M_score,

    -- RECENCY (R_score):
    -- Uses fixed time intervals based on the latest order date
    -- in the dataset (reference_date).
    -- R = 4: Last purchase within 3 months
    -- R = 3: Last purchase within 3-6 months
    -- R = 2: Last purchase within 6-12 months
    -- R = 1: Last purchase more than 12 months ago

    CASE 
        WHEN last_order_date >= DATEADD(MONTH, -3, rd.max_date) THEN 4
        WHEN last_order_date >= DATEADD(MONTH, -6, rd.max_date) THEN 3
        WHEN last_order_date >= DATEADD(MONTH, -12, rd.max_date) THEN 2
        ELSE 1
    END AS R_score, 

    -- customers with the same number of orders receive the same F_score.
    -- F_score:
    -- 1 order     = 1
    -- 2 orders    = 2
    -- 3-4 orders  = 3
    -- 5+ orders   = 4
    CASE 
        WHEN frequency = 1 THEN 1
        WHEN frequency = 2 THEN 2
        WHEN frequency BETWEEN 3 AND 4 THEN 3
        ELSE 4
    END AS F_score
    FROM customer_rfm
    CROSS JOIN reference_date rd),

/*
============================================================
4. RFM CODE GENERATION
============================================================
Combine the three scores into a single RFM code.
Example: 444 represents the highest score in each dimension.
============================================================
*/
rfm_code AS(
    SELECT 
        CustomerID,
        customer_name,
        last_order_date,
        recency_days,
        frequency,
        monetary,
        R_score,
        F_score,
        M_score,
    CONCAT(R_score, F_score, M_score) AS RFM_code
    FROM rfm_scoring),

/*
=====================================================
5. CUSTOMER SEGMENTATION
=====================================================
Customers are assigned to segments based on
combinations of R, F and M scores.

CHAMPIONS:
R = 4, F = 4, M >= 3
Recent, frequent customers with high purchase value.

LOYAL CUSTOMERS:
R >= 3, F >= 3
Customers who purchase regularly and recently.

NEW CUSTOMERS:
R >= 3, F = 1
Customers with exactly one order recorded
in the dataset and a last purchase within 6 months.

POTENTIAL LOYALISTS:
R >= 3, F = 2
Customers with two relatively recent orders.

HIGH-VALUE AT RISK:
R = 2, F >= 2, M >= 3
Customers whose last purchase was 6-12 months ago,
with at least two shipped orders and total revenue
above 550.
Priority customers for retention campaigns.

AT RISK:
R = 2
Remaining customers whose last purchase was
6-12 months ago and who do not meet the
High-Value at Risk criteria.

Inactive Customers
R = 1
Last purchase more than 12 months ago.

OTHER:
Remaining customers who do not match the rules above.
======================================================
 */
segment_customers AS(
    SELECT
        CustomerID,
        customer_name,
        last_order_date,
        recency_days,
        frequency,
        monetary,
        R_score,
        F_score,
        M_score,
        RFM_code, 
        CASE
            WHEN R_score = 4 AND F_score = 4 AND M_score >= 3
                THEN 'champions'

            WHEN R_score >= 3 AND F_score >= 3 
            THEN 'loyal_customers'

            WHEN R_score >= 3 AND F_score = 1 
                THEN 'new_customers'

            WHEN R_score >= 3 AND F_score = 2
                THEN 'potential_loyalists'

           WHEN R_score = 2 AND F_score >= 2  AND M_score >= 3
                THEN 'high_value_at_risk'

            WHEN R_score = 2
                THEN 'at_risk'

             WHEN R_score = 1
                THEN 'inactive_customers'
                    ELSE 'other'
        END AS rfm_segment
    FROM rfm_code)

/*
============================================================
6. FINAL VIEW OUTPUT
============================================================
Return one row per purchasing customer for Power BI
and further customer analytics.
============================================================
*/
SELECT 
    CustomerID,
    customer_name,
    last_order_date,
    recency_days,
    frequency,
    monetary,
    R_score,
     F_score,
     M_score,
    RFM_code, 
    rfm_segment
FROM segment_customers;
GO


/*
============================================================
7. MONETARY DISTRIBUTION ANALYSIS
============================================================
Explore the cumulative distribution of customer revenue.
These queries are read-only and do not modify the view.
============================================================
*/
SELECT
    CustomerID,
    monetary,
    M_score,
    CUME_DIST() OVER (
        ORDER BY monetary ASC
    ) AS monetary_distribution

FROM dbo.vw_CustomerRFM;

/*
============================================================
8. MONETARY PERCENTILE ANALYSIS
============================================================
Inspect the revenue distribution used to establish fixed
monetary thresholds. The thresholds are not recalculated
automatically by the view.
============================================================
*/
SELECT DISTINCT
    PERCENTILE_CONT(0.25) 
        WITHIN GROUP (ORDER BY monetary) OVER() AS P25,

    PERCENTILE_CONT(0.50) 
        WITHIN GROUP (ORDER BY monetary) OVER() AS P50,

    PERCENTILE_CONT(0.75) 
        WITHIN GROUP (ORDER BY monetary) OVER() AS P75,

    PERCENTILE_CONT(0.90) 
        WITHIN GROUP (ORDER BY monetary) OVER() AS P90,

    PERCENTILE_CONT(0.95) 
        WITHIN GROUP (ORDER BY monetary) OVER() AS P95

FROM dbo.vw_CustomerRFM;

/*
============================================================
9. RFM SEGMENT VALIDATION
============================================================
Review customer counts and total revenue by RFM segment.
============================================================
*/
SELECT
rfm_segment,
COUNT(CustomerID)AS total_customers,
SUM(monetary) AS monetary
FROM dbo.vw_CustomerRFM
GROUP BY rfm_segment
ORDER BY monetary DESC;

/*
============================================================
10. MONETARY SCORE VALIDATION
============================================================
Review customer and revenue shares, average revenue,
and minimum and maximum monetary values by score.
============================================================
*/
SELECT
    M_score,
    COUNT(CustomerID) AS total_customers,
    COUNT(CustomerID) * 100.0 /
        SUM(COUNT(CustomerID)) OVER() AS customer_share_pct,
    SUM(monetary) AS total_revenue,
    SUM(monetary) * 100.0 /
        NULLIF(SUM(SUM(monetary)) OVER(), 0) AS revenue_share_pct,
    AVG(monetary) AS avg_monetary,
    MIN(monetary) AS min_monetary,
    MAX(monetary) AS max_monetary
FROM dbo.vw_CustomerRFM
GROUP BY M_score
ORDER BY M_score;


-- Check for missing customer names.
SELECT
    CustomerID,
    customer_name,
    monetary,
    rfm_segment
FROM dbo.vw_CustomerRFM
WHERE TRIM(customer_name) = ''
    OR customer_name IS NULL;

-- Check for customers not assigned to a defined segment.
    SELECT *
FROM dbo.vw_CustomerRFM
WHERE rfm_segment = 'other';
