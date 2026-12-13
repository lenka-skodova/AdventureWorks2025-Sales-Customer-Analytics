Vymaž aktuálny obsah v editore README.md a skopíruj tam celý nasledujúci text:
# AdventureWorks2025 – Sales & Customer Analytics

## Table of Contents

- [Overview](#overview)
- [Dataset](#dataset)
- [Project Objectives](#project-objectives)
- [Tools and Technologies](#tools-and-technologies)
- [Analysis Approach](#analysis-approach)
- [SQL Implementation](#sql-implementation)
- [Key Findings](#key-findings)
- [Business Recommendations](#business-recommendations)
- [Power BI Dashboard](#power-bi-dashboard)
- [How to Run the Project](#how-to-run-the-project)
- [Future Improvements](#future-improvements)

## Overview

This end-to-end data analytics project explores the business performance of AdventureWorks using Microsoft SQL Server (T-SQL) and Power BI.

The project focuses on transforming relational data into actionable business insights through sales analysis, customer segmentation, cohort retention analysis, and product performance evaluation.

SQL is used as the primary tool for data extraction, transformation, validation, and analytical calculations, while Power BI is used for data modelling, visualisation, and interactive reporting.

## Dataset

The analysis is based on the AdventureWorks2025 sample database provided by Microsoft.

- **Source:** [Microsoft – AdventureWorks Sample Databases](https://learn.microsoft.com/en-us/sql/samples/adventureworks-install-configure)
- **Database:** AdventureWorks2025 (OLTP)

The dataset includes transactional sales data, customer information, products, product categories, and sales territories.

## Project Objectives

- Evaluate sales performance and revenue trends.
- Understand customer purchasing behaviour.
- Identify valuable and at-risk customer segments.
- Measure customer retention over time.
- Analyse revenue concentration and customer dependency.
- Evaluate product performance and profitability.
- Provide actionable business recommendations.

## Tools and Technologies

| Tool | Purpose |
| --- | --- |
| Microsoft SQL Server | Relational database |
| T-SQL | Data extraction, transformation and analysis |
| SSMS | SQL development and query execution |
| Power BI | Data modelling and interactive reporting |
| Power Query | Data preparation |
| DAX | Measures and KPI calculations |

## Analysis Approach

### 1. Sales Overview

**Business question:** How is the business performing across different periods, regions, and sales channels?

- Total revenue, gross profit and number of orders
- Average Order Value (AOV)
- Monthly and yearly revenue trends
- Month-over-Month and Year-over-Year growth
- Sales territory performance
- Online vs. non-online sales performance

### 2. Customer Analysis

**Business question:** Who are the most valuable customers, and which customers require retention strategies?

- Customer purchasing behaviour
- Repeat purchase rate
- Customer revenue contribution
- Pareto analysis (80/20 rule)
- RFM customer segmentation

The RFM model evaluates customers based on three dimensions:

- **Recency:** Time since the customer's last purchase.
- **Frequency:** Number of orders placed.
- **Monetary:** Total customer spending.

Customers are classified into segments based on their purchasing behaviour:

- Champions
- Loyal Customers
- Potential Loyalists
- New Customers
- High-Value At-Risk Customers
- At-Risk Customers
- Inactive Customers
- Other Customers

### 3. Cohort Analysis

**Business question:** How effectively does the business retain customers after their first purchase?

- Identification of each customer's first purchase month
- Customer acquisition cohorts
- Monthly customer activity
- Cohort size and retention rate
- Cohort revenue
- Cohort grid to include periods without customer activity

### 4. Product Analysis

**Business question:** Which products and categories contribute most to business performance?

- Product and category revenue
- Gross profit and profit margin
- Gross and net revenue
- Discount analysis
- Average selling price
- Product repurchase behaviour
- Products without recorded sales

## SQL Implementation

The project uses T-SQL to prepare structured, reusable datasets for Power BI reporting.

### SQL Techniques

- Common Table Expressions (CTEs)
- Window functions (LAG, ROW_NUMBER, NTILE)
- JOINs and subqueries
- CASE expressions
- Conditional aggregation
- Date and time functions
- NULL handling (NULLIF, COALESCE)
- Data validation and transformation
- SQL Views

### Data Validation and Business Logic

- Shipped orders are selected using `Status = 5`.
- Customer revenue is calculated using `SalesOrderHeader.SubTotal`.
- Product-level net revenue is calculated using `SalesOrderDetail.LineTotal`.
- Finished goods are identified using `FinishedGoodsFlag`.
- Missing customer activity is included through a cohort grid.
- Partial years are considered when interpreting annual performance.

## Key Findings

| Metric | Result |
| --- | ---: |
| Total Revenue | $109.85M |
| Gross Profit | $12.56M |
| Total Orders | 31,465 |
| Unique Customers | 19,119 |
| Repeat Purchase Rate | 39.07% |
| Customers Generating 80% of Revenue | 8.4% |
| Online Revenue Share | 26.73% |
| Online Gross Profit Share | 96.20% |

### Business Insights

- Approximately 8.4% of customers generate 80% of total revenue, indicating significant customer concentration risk.
- Online sales generate approximately 27% of revenue but contribute over 96% of gross profit, highlighting substantial profitability differences between sales channels.
- The repeat purchase rate indicates opportunities to strengthen customer retention.
- RFM segmentation identifies valuable customer groups that may benefit from targeted retention campaigns.
- Cohort analysis provides visibility into customer engagement beyond the initial purchase.

## Business Recommendations

- Prioritise retention campaigns for high-value, at-risk customers.
- Reduce dependency on a relatively small customer base.
- Investigate profitability drivers behind online and non-online sales.
- Encourage repeat purchases through targeted marketing and loyalty strategies.
- Review product pricing, discounts, and profitability.
- Monitor customer retention and revenue contribution through regular cohort reporting.

## Power BI Dashboard

The Power BI report consists of four interactive pages.

### Sales Overview

Analysis of revenue, orders, profitability, sales trends, and regional performance.

### Customer Analysis

Customer behaviour, repeat purchase rate, Pareto analysis, and RFM segmentation.

### Cohort Analysis

Customer acquisition, monthly retention, cohort revenue, and customer activity.

### Product Analysis

Product performance, profitability, discounts, and repurchase behaviour.

## How to Run the Project

1. Download the AdventureWorks2025 database from Microsoft.
2. Restore the database in Microsoft SQL Server using SSMS.
3. Execute the SQL scripts provided in this repository.
4. Create the required SQL views.
5. Open the Power BI report.
6. Update the SQL Server connection settings.
7. Refresh the data.
