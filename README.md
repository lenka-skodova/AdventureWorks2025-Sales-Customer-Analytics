# AdventureWorks2025 – Sales & Customer Analytics

**Project files:**

- [View full PDF report](PowerBI/AdventureWorks2025.pdf)
- [Download Power BI report (.pbix)](PowerBI/AdventureWorks2025.pbix)
- [Explore SQL scripts](SQL/Analysis)
- [Explore additional SQL analyses](SQL/Additional_Analysis)
- [View dashboard screenshots](Screenshots)

![Project Overview](Screenshots/01_Project_Overview.png)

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
- **Data coverage:** May 2022 – June 2025
- **Reference date:** 29 June 2025

The dataset includes transactional sales data, customer information, products, historical product costs, product categories, and sales territories.

2022 and 2025 are partial years and should be interpreted accordingly.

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
| Power Query | Data transformation, merge queries and data preparation |
| DAX | Measures and KPI calculations |

## Analysis Approach

### 1. Sales Overview

**Business question:** How is the business performing across different periods, regions, and sales channels?

- Total revenue, gross profit and number of orders
- Average Order Value (AOV)
- Monthly and yearly revenue trends
- Month-over-Month and Year-over-Year growth
- Regional and sales territory performance
- Online vs. non-online sales performance
- Gross margin analysis

### 2. Customer Analysis

**Business question:** Who are the most valuable customers, and which customers require retention strategies?

- Customer purchasing behaviour
- Repeat purchase rate
- Customer revenue contribution
- Pareto analysis (80/20 rule)
- RFM customer segmentation
- Identification of high-value customers at risk
- Product preferences of repeat customers
- Product repurchase behaviour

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

- Identification of each customer's first recorded purchase month
- Customer acquisition cohorts
- Monthly customer activity
- Cohort size and retention rate
- Cohort revenue and order counts
- Cohort grid to include observed periods without customer activity
- Identification of recurring purchasing patterns

The cohort grid distinguishes between:

- **0% retention:** No customer activity in an observed month.
- **Blank values:** Observation period not yet reached.

The SQL cohort grid uses CROSS JOIN and distinct calendar months derived from shipped orders.

Calendar coverage was validated to ensure that all 38 months of the available sales history are included.

### 4. Product Analysis

**Business question:** Which products and categories contribute most to business performance, and which require further investigation?

- Product and category revenue
- Gross profit and gross margin
- Gross and net revenue
- Discount analysis
- Average selling price
- Historical standard cost analysis
- Product repurchase behaviour
- Sales velocity and category benchmarks
- Products with below-average sales velocity
- Products without recorded sales

## SQL Implementation

The project uses T-SQL to prepare structured, reusable datasets for Power BI reporting and standalone SQL analysis.

The SQL implementation consists of eight analytical scripts and twelve SQL views, organised into four business analysis areas:

- Sales Analysis
- Customer Analysis
- Cohort Analysis
- Product Analysis

### Additional SQL Analyses

The following standalone analyses provide further insights and support the findings presented in the project:

- [Regional Revenue Growth Contribution](SQL/Additional_Analysis/regional_revenue_growth_contribution.sql)
- [Regional Profitability Analysis](SQL/Additional_Analysis/regional_profitability_analysis.sql)
- [European Sales Channel Profitability](SQL/Additional_Analysis/europe_sales_channel_profitability.sql)
- [Active Products Without Sales](SQL/Additional_Analysis/active_products_without_sales.sql)

### SQL Techniques

- Common Table Expressions (CTEs)
- Window functions (LAG, ROW_NUMBER, SUM OVER, AVG OVER)
- INNER JOIN, LEFT JOIN and CROSS JOIN
- Subqueries and NOT EXISTS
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
- Finished goods are identified using `FinishedGoodsFlag = 1`.
- Revenue excludes tax and freight.
- Historical standard costs are matched to the order date.
- Current standard costs are used as estimates when historical costs are unavailable.
- Customer and order counts are calculated according to the required data granularity.
- Missing customer activity within observed months is included through a cohort grid.
- Data validation checks verify uniqueness, metric consistency and revenue totals across views.
- Partial years are considered when interpreting annual performance.
- Power BI retention calculations exclude the incomplete final month (June 2025).

### Cohort Grid Validation

The CROSS JOIN implementation was validated against the original cohort grid implementation.

| Validation | Result |
| --- | ---: |
| Actual calendar months | 38 |
| Expected calendar months | 38 |
| Original result | 741 rows |
| CROSS JOIN result | 741 rows |
| Differences detected | 0 |

The implementations produce identical results for the AdventureWorks2025 dataset.

The repository contains the CROSS JOIN implementation, while the original Power BI report was developed using the CROSS APPLY implementation. Both versions were validated to produce identical results for the current dataset.

**Limitation:** The CROSS JOIN calendar is derived from existing shipped orders. Calendar months without any shipped orders across the entire dataset would not be included.

### Profitability Methodology

Gross profit is calculated as net revenue minus standard product costs.

Historical standard costs are used whenever available. Estimated cost rows are tracked for data quality purposes.

Gross profit excludes operating and marketing expenses and does not represent net profit.

## Key Findings

The following results refer to the full available sales history unless otherwise stated.

| Metric | Result |
| --- | ---: |
| Total Revenue | $109.85M |
| Gross Profit | $12.56M |
| Total Orders | 31,465 |
| Unique Customers | 19,119 |
| Repeat Customers | 7,470 |
| Repeat Purchase Rate | 39.07% |
| Customers Generating 80% of Revenue | 8.41% |
| High-Value Customers at Risk | 1,974 |
| Historical Revenue from High-Value Customers at Risk | $9.5M |
| Online Revenue Share | 26.7% |
| Online Gross Profit Share | 96.2% |

### 1. Regional Performance

North America generates **72.2% of total revenue** but has the lowest gross margin of all regions (**6.87%**).

Pacific generates approximately **9.7% of total revenue** and **28.5% of gross profit**, achieving the highest regional gross margin of **33.57%**.

### 2. European Growth and Profitability

Europe was the main driver of revenue growth in 2024, contributing **52.56% of the company's total YoY revenue increase**. European revenue grew by **172.10%**, increasing from $3.69M in 2023 to $10.03M in 2024.

However, non-online gross margin declined from **4.28% in 2023 to -3.22% in 2024**, while online gross margin increased from 40.55% to **41.08%**.

This highlights the importance of evaluating revenue growth alongside sales channel profitability.

### 3. Sales Channel Profitability

Online sales account for only **26.7% of total revenue** but generate **96.2% of gross profit**, highlighting substantial profitability differences between sales channels.

### 4. Customer Concentration

Only **8.41% of customers generate 80% of total revenue**, indicating significant customer concentration risk.

### 5. High-Value Customers at Risk

RFM segmentation identifies **1,974 high-value customers at risk**, who generated approximately **$9.5M in historical revenue**.

### 6. Customer Acquisition Growth

Customer acquisition increased significantly from July 2024, indicating a substantial change in customer acquisition performance.

### 7. Customer Retention and Purchasing Patterns

Customer retention shows recurring peaks at months 3, 6, 9 and 12 after the first purchase.

| Months Since First Purchase | Retention Rate |
| --- | ---: |
| Month 1 | 1.89% |
| Month 3 | 6.03% |
| Month 6 | 7.24% |
| Month 9 | 9.20% |
| Month 12 | 11.83% |

These patterns suggest potential recurring purchasing cycles that require further investigation.

### 8. Product Category Profitability

Bikes generate **86.2% of total revenue**, while accessories achieve the highest gross margin (**49.88%**).

### 9. High Revenue Does Not Guarantee Profitability

In 2024, Road-350-W Yellow, 48 generated approximately **$1.1M in revenue** but recorded a gross loss of approximately **$24K**.

This highlights the importance of evaluating product profitability alongside revenue.

### 10. Active Products Without Sales

**14 active finished goods** were identified without recorded sales in shipped orders during the available observation period. Based on their product names, all identified products appear to be bicycle components.



## Business Recommendations

| Business Area | Recommendation |
| --- | --- |
| 1. Regional Performance | Investigate low profitability in North America and explore growth opportunities in more profitable regions. |
| 2. European Growth and Profitability | Evaluate profitability across sales channels and product categories before increasing investment in Europe. Review selling prices, discounts and product costs to support sustainable and profitable growth. |
| 3. Sales Channel Profitability | Investigate profitability differences between sales channels and identify opportunities to improve non-online margins. |
| 4. Customer Concentration | Maintain strong relationships with key customers while developing other customer segments to reduce dependency. |
| 5. High-Value Customers at Risk | Review previous purchases, identify possible reasons for customer inactivity and prepare targeted reactivation offers. |
| 6. Customer Acquisition Growth | Investigate the drivers of acquisition growth and monitor the retention of newly acquired customers. |
| 7. Customer Retention | Investigate recurring purchasing cycles to improve inventory, production and marketing planning. |
| 8. Product Category Profitability | Encourage cross-selling and product bundles to increase order value and gross profit. |
| 9. Product-Level Profitability | Evaluate product profitability alongside revenue and investigate selling prices, discounts and standard costs. |
| 10. Products Without Sales | Investigate the intended use of these components and determine whether the absence of recorded sales represents a business issue. |

![Key Findings and Business Recommendations](Screenshots/06_Key_Findings_Recommendations.png)

## Power BI Dashboard

The Power BI report consists of six pages, including four interactive analytical dashboards, a project overview and a summary of key findings and business recommendations.

- [View the complete PDF report](PowerBI/AdventureWorks2025.pdf)
- [Download the interactive Power BI report](PowerBI/AdventureWorks2025.pbix)

### Sales Overview

Analysis of revenue, orders, profitability, sales trends, regional performance, and sales channels.

![Sales Overview](Screenshots/02_Sales_Overview.png)

### Customer Analysis

Customer behaviour, repeat purchase rate, Pareto analysis, RFM segmentation, customer risk and product repurchase behaviour.

![Customer Analysis](Screenshots/03_Customer_Analysis.png)

### Cohort Analysis

Customer acquisition, monthly retention, cohort revenue, customer activity, and recurring purchasing patterns.

![Cohort Analysis](Screenshots/04_Cohort_Analysis.png)

### Product Analysis

Product performance, profitability, sales velocity, and products without recorded sales.

![Product Analysis](Screenshots/05_Product_Analysis.png)

**Report filter context:** The Sales Overview and Product
Analysis screenshots show 2024 as the selected year.
Project Overview summarises the full available sales
history. Key Findings refer to the full available sales
history unless a specific year is stated.
Product tables explicitly labelled as full-period analyses
are not affected by the year filter.

## How to Run the Project

### 1. Restore the Database

- Download the AdventureWorks2025 sample database from Microsoft.
- Restore the database using SQL Server Management Studio (SSMS).
- Use a SQL Server version compatible with AdventureWorks2025 and supporting the DATETRUNC function.

### 2. Create the SQL Views

Execute the view scripts in the following order to satisfy their dependencies, including validation dependencies.

**Customer Analysis:**

1. `vw_CustomerRFM.sql`
2. `vw_CustomerPareto.sql`

**Cohort Analysis:**

1. `vw_CohortRetentionRevenue.sql`

**Product Analysis:**

1. `vw_DimProduct.sql`
2. `vw_MonthlyProductSales.sql`
3. `vw_ProductPerformance.sql`
4. `vw_ProductProfitability.sql`
5. `vw_RepeatCustomerProducts.sql`
6. `vw_ProductRepurchaseAnalysis.sql`
7. `vw_ProductsWithoutSales.sql`
8. `vw_ProductSalesPerformance.sql`
9. `vw_OrderProfitabilityAnalysis.sql`

### 3. Execute the Analytical Scripts

After creating the required views, execute:

1. `01_Sales_Analysis.sql`
2. `02_Customer_Analysis.sql`
3. `03_Cohort_Analysis.sql`
4. `04_Product_Analysis.sql`

The additional standalone analytical scripts can be executed independently after restoring the AdventureWorks2025 database:

- `regional_revenue_growth_contribution.sql`
- `regional_profitability_analysis.sql`
- `europe_sales_channel_profitability.sql`
- `active_products_without_sales.sql`

These scripts are available in the [Additional Analysis folder](SQL/Additional_Analysis).

### 4. Open the Power BI Report

1. Download `AdventureWorks2025.pbix`.
2. Open the file in Power BI Desktop.
3. Update the SQL Server connection settings to match your local environment.
4. Refresh the data.

Alternatively, view the PDF report or dashboard screenshots without installing Power BI Desktop.

## Future Improvements

- Implement stored procedures for reusable, parameterised analytical queries.
- Extend automated data validation and reporting processes.

---

**Author:** Lenka Škodová

**LinkedIn:** [Lenka Škodová](https://www.linkedin.com/in/lenka-škodová1990)

**Tools:** Microsoft SQL Server | T-SQL | SSMS | Power Query | Power BI
