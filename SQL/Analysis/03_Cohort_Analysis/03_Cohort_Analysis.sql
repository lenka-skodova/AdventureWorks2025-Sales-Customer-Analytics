/*
============================================================
PROJECT: AdventureWorks - Cohort Analysis
DATABASE: AdventureWorks2025
TOOL: Microsoft SQL Server Management Studio (SSMS)

OBJECTIVE:
Analyze customer acquisition, retention, purchasing
activity and revenue contribution over time.

ANALYSIS AREAS:
- Cohort Overview
- Customer Acquisition by Cohort
- Month 1 Customer Retention
- Cohort Revenue Contribution
- Data Validation

BUSINESS LOGIC:
- Only shipped orders (Status = 5) are included.
- Customers are grouped by their first purchase month.
- Each customer is counted once per activity month.
- Revenue is calculated using SalesOrderHeader.SubTotal.
- Retention rates are expressed as ratios between 0 and 1.

DEPENDENCY:
dbo.vw_CohortRetentionRevenue must exist before
running this script.

SQL TECHNIQUES:
- SELECT
- Aggregate functions
- WHERE
- GROUP BY
- ORDER BY
============================================================
*/

USE AdventureWorks2025;
GO


-- =====================================================
-- 1. COHORT OVERVIEW
-- =====================================================
-- Analyze customer activity, retention, orders and
-- revenue for each cohort and observed relative month.

SELECT
    cohort_month,
    month_number,
    activity_month,
    cohort_size,
    active_customers,
    retention_rate,
    number_of_orders,
    cohort_revenue
FROM dbo.vw_CohortRetentionRevenue
ORDER BY
    cohort_month,
    month_number;


-- =====================================================
-- 2. CUSTOMER ACQUISITION BY COHORT
-- =====================================================
-- Identify cohorts with the highest number of
-- newly acquired customers.
--
-- Month 0 represents the first purchase month.
-- Filtering Month 0 prevents counting the same
-- cohort size multiple times.

SELECT
    cohort_month,
    cohort_size
FROM dbo.vw_CohortRetentionRevenue
WHERE month_number = 0
ORDER BY
    cohort_size DESC;


-- =====================================================
-- 3. MONTH 1 CUSTOMER RETENTION
-- =====================================================
-- Identify cohorts with the highest retention rate
-- in the first calendar month after acquisition.

SELECT
    cohort_month,
    cohort_size,
    active_customers,
    retention_rate
FROM dbo.vw_CohortRetentionRevenue
WHERE month_number = 1
ORDER BY
    retention_rate DESC;


-- =====================================================
-- 4. COHORT REVENUE CONTRIBUTION
-- =====================================================
-- Identify cohorts generating the highest total
-- revenue and number of orders.
--
-- Older cohorts have had more time to generate
-- revenue than recently acquired cohorts.

SELECT
    cohort_month,
    SUM(cohort_revenue) AS total_revenue,
    SUM(number_of_orders) AS total_orders
FROM dbo.vw_CohortRetentionRevenue
GROUP BY
    cohort_month
ORDER BY
    total_revenue DESC;


-- =====================================================
-- 5. DATA VALIDATION
-- =====================================================
-- Validate customer retention in Month 0.
--
-- Active customers must equal the original cohort size.
-- Retention rate must equal 1 (100%).
--
-- Expected result: Zero rows.

SELECT
    cohort_month,
    cohort_size,
    active_customers,
    retention_rate
FROM dbo.vw_CohortRetentionRevenue
WHERE month_number = 0
    AND (
        active_customers <> cohort_size
        OR retention_rate <> 1
        OR retention_rate IS NULL
    );

