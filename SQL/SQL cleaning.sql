USE SuperstoreDB;
GO
    
DELETE FROM Fact_Order_Items;
DELETE FROM Dim_Orders;
DELETE FROM Dim_Products;
DELETE FROM Dim_Geography;
DELETE FROM Dim_Customers;
GO

INSERT INTO Dim_Customers (Customer_ID, Customer_Name, Segment)
SELECT
    Customer_ID,
    MAX(Customer_Name),
    MAX(Segment)
FROM Staging_Superstore
GROUP BY Customer_ID;
GO

INSERT INTO Dim_Geography (Country, Region, State, City, Postal_Code)
SELECT DISTINCT
    Country,
    Region,
    State,
    City,
    CASE
        WHEN Postal_Code IS NULL OR LTRIM(RTRIM(Postal_Code)) = '' THEN NULL
        ELSE RIGHT('00000' + CAST(TRY_CAST(TRY_CAST(Postal_Code AS FLOAT) AS INT) AS VARCHAR(10)), 5)
    END
FROM Staging_Superstore;
GO

INSERT INTO Dim_Products (Product_ID, Product_Name, Category, Sub_Category)
SELECT
    Product_ID,
    MAX(Product_Name),
    MAX(Category),
    MAX(Sub_Category)
FROM Staging_Superstore
GROUP BY Product_ID;
GO

INSERT INTO Dim_Orders (Order_ID, Customer_ID, Geo_ID, Order_Date, Ship_Date, Ship_Mode)
SELECT
    s.Order_ID,
    MAX(s.Customer_ID),
    MIN(g.Geo_ID),
    MIN(
        CASE
            WHEN COALESCE(TRY_CONVERT(DATE, s.Order_Date, 103), TRY_CAST(s.Order_Date AS DATE))
               <= COALESCE(TRY_CONVERT(DATE, s.Ship_Date, 103), TRY_CAST(s.Ship_Date AS DATE))
            THEN COALESCE(TRY_CONVERT(DATE, s.Order_Date, 103), TRY_CAST(s.Order_Date AS DATE))
            ELSE COALESCE(TRY_CONVERT(DATE, s.Ship_Date, 103), TRY_CAST(s.Ship_Date AS DATE))
        END
    ),
    MAX(
        CASE
            WHEN COALESCE(TRY_CONVERT(DATE, s.Order_Date, 103), TRY_CAST(s.Order_Date AS DATE))
               <= COALESCE(TRY_CONVERT(DATE, s.Ship_Date, 103), TRY_CAST(s.Ship_Date AS DATE))
            THEN COALESCE(TRY_CONVERT(DATE, s.Ship_Date, 103), TRY_CAST(s.Ship_Date AS DATE))
            ELSE COALESCE(TRY_CONVERT(DATE, s.Order_Date, 103), TRY_CAST(s.Order_Date AS DATE))
        END
    ),
    MAX(s.Ship_Mode)
FROM Staging_Superstore s
JOIN Dim_Geography g
  ON s.City = g.City
 AND s.State = g.State
 AND ISNULL(
       CASE
           WHEN s.Postal_Code IS NULL OR LTRIM(RTRIM(s.Postal_Code)) = '' THEN NULL
           ELSE RIGHT('00000' + CAST(TRY_CAST(TRY_CAST(s.Postal_Code AS FLOAT) AS INT) AS VARCHAR(10)), 5)
       END, ''
     ) = ISNULL(g.Postal_Code, '')
GROUP BY s.Order_ID;
GO

INSERT INTO Fact_Order_Items (Row_ID, Order_ID, Product_ID, Sales)
SELECT
    TRY_CAST(Row_ID AS INT),
    Order_ID,
    Product_ID,
    CAST(
        LTRIM(RTRIM(REPLACE(REPLACE(Sales, '$', ''), ',', '')))
        AS DECIMAL(12,2)
    )
FROM Staging_Superstore;
GO

SELECT 'Staging_Superstore' AS Table_Name, COUNT(*) AS [Row_Count] FROM Staging_Superstore
UNION ALL SELECT 'Dim_Customers', COUNT(*) FROM Dim_Customers
UNION ALL SELECT 'Dim_Geography', COUNT(*) FROM Dim_Geography
UNION ALL SELECT 'Dim_Products', COUNT(*) FROM Dim_Products
UNION ALL SELECT 'Dim_Orders', COUNT(*) FROM Dim_Orders
UNION ALL SELECT 'Fact_Order_Items', COUNT(*) FROM Fact_Order_Items;
GO