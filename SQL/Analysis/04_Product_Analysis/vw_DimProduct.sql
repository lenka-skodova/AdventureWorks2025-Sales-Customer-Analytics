USE
AdventureWorks2025;

GO

/*
==========================================================
View: dbo.vw_DimProduct
Database: AdventureWorks2025

BUSINESS OBJECTIVE:
Create a product dimension to support consistent product
filtering and classification across analytical datasets
in Power BI.

DEFINITIONS:
- ProductID: Unique product identifier.
- Product Name: Name of the individual product.
- Category: Main product category.
- Subcategory: Detailed product classification.

GRANULARITY:
One row per product.

FILTERS:
Finished goods only (FinishedGoodsFlag = 1).

SCOPE:
Includes products with and without historical sales.

DATA MODEL:
Serves as a shared product dimension in Power BI.
ProductID is used as the relationship key.

NOTE:
No order status filter is applied because the dimension
is independent of sales transactions.
==========================================================
*/

CREATE OR ALTER VIEW dbo.vw_DimProduct
AS

SELECT
   -- Unique product identifier
   p.ProductID,
  -- Product name and classification
  p.Name AS product_name,
  psc.Name AS subcategory_name,
  pc.Name AS category_name

FROM Production.Product p

     -- Retrieve product subcategories
    -- LEFT JOIN preserves products without a subcategory
LEFT JOIN Production.ProductSubcategory psc
   ON p.ProductSubcategoryID = psc.ProductSubcategoryID

      -- Retrieve product categories
    -- Preserve products without a category
LEFT JOIN Production.ProductCategory pc
   ON psc.ProductCategoryID = pc.ProductCategoryID

-- Include only finished goods intended for sale
WHERE p.FinishedGoodsFlag = 1;
GO


-- Validate product dimension granularity

SELECT
    COUNT(*) AS total_products,
    COUNT(DISTINCT ProductID) AS unique_products
FROM dbo.vw_DimProduct;


-- Identify products without product classification

SELECT *
FROM dbo.vw_DimProduct
WHERE category_name IS NULL
    OR subcategory_name IS NULL;


-- Validate the number of finished goods
-- against the source table

SELECT COUNT(*) AS total_finished_goods
FROM Production.Product
WHERE FinishedGoodsFlag = 1;


