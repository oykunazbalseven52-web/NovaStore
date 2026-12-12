-- ============================================================
-- NovaStore - E-Commerce Database Management System
-- Database   : NovaStoreDB (Microsoft SQL Server / T-SQL)
-- Author     : Oyku Naz Balseven
-- File       : OykunazBalseven_NovaStore_Proje.sql
-- Purpose    : Single delivery script with every mandatory step.
-- Safe re-run: objects and sample data are created only when missing;
--              the script never drops or deletes existing data.
-- Tested on  : SQL Server 2022 (RTM-CU28-GDR) 16.0.4335.5 Developer
-- ============================================================

-- ============================================
-- 1. Database Creation
-- ============================================
IF DB_ID(N'NovaStoreDB') IS NULL
BEGIN
    CREATE DATABASE NovaStoreDB;
    PRINT 'NovaStoreDB created.';
END
ELSE
    PRINT 'NovaStoreDB already exists. Skipped.';
GO

-- ============================================
-- 2. Table Creation
-- ============================================
-- Order follows foreign key dependencies:
-- Categories -> Customers -> Products -> Orders -> OrderDetails
USE NovaStoreDB;
GO


-- Categories: product categories
IF OBJECT_ID(N'dbo.Categories', N'U') IS NULL
CREATE TABLE dbo.Categories (
    CategoryID   INT IDENTITY(1,1) NOT NULL,
    CategoryName VARCHAR(50)       NOT NULL,
    CONSTRAINT PK_Categories PRIMARY KEY (CategoryID)
);
GO

-- Customers: customer master data
IF OBJECT_ID(N'dbo.Customers', N'U') IS NULL
CREATE TABLE dbo.Customers (
    CustomerID INT IDENTITY(1,1) NOT NULL,
    FullName   VARCHAR(50)  NULL,
    City       VARCHAR(20)  NULL,
    Email      VARCHAR(100) NULL,
    CONSTRAINT PK_Customers PRIMARY KEY (CustomerID)
);
GO

-- Products: items sold in the store
IF OBJECT_ID(N'dbo.Products', N'U') IS NULL
CREATE TABLE dbo.Products (
    ProductID   INT IDENTITY(1,1) NOT NULL,
    ProductName VARCHAR(100)  NOT NULL,
    Price       DECIMAL(10,2) NULL,
    Stock       INT           NULL,
    CategoryID  INT           NULL,
    CONSTRAINT PK_Products PRIMARY KEY (ProductID)
);
GO

-- Orders: order headers placed by customers
IF OBJECT_ID(N'dbo.Orders', N'U') IS NULL
CREATE TABLE dbo.Orders (
    OrderID     INT IDENTITY(1,1) NOT NULL,
    CustomerID  INT           NULL,
    OrderDate   DATETIME      NULL,
    TotalAmount DECIMAL(10,2) NULL,
    CONSTRAINT PK_Orders PRIMARY KEY (OrderID)
);
GO

-- OrderDetails: order lines (junction table for Orders <-> Products)
IF OBJECT_ID(N'dbo.OrderDetails', N'U') IS NULL
CREATE TABLE dbo.OrderDetails (
    DetailID  INT IDENTITY(1,1) NOT NULL,
    OrderID   INT NULL,
    ProductID INT NULL,
    Quantity  INT NULL,
    CONSTRAINT PK_OrderDetails PRIMARY KEY (DetailID)
);
GO


-- ============================================
-- 3. Constraints and Relationships
-- ============================================
USE NovaStoreDB;
GO


-- One email address can belong to only one customer
IF OBJECT_ID(N'dbo.UQ_Customers_Email', N'UQ') IS NULL
    ALTER TABLE dbo.Customers ADD CONSTRAINT UQ_Customers_Email UNIQUE (Email);

-- New products start with zero stock unless a value is given
IF OBJECT_ID(N'dbo.DF_Products_Stock', N'D') IS NULL
    ALTER TABLE dbo.Products ADD CONSTRAINT DF_Products_Stock DEFAULT 0 FOR Stock;

-- Prices and stock levels cannot be negative
IF OBJECT_ID(N'dbo.CK_Products_Price', N'C') IS NULL
    ALTER TABLE dbo.Products ADD CONSTRAINT CK_Products_Price CHECK (Price >= 0);
IF OBJECT_ID(N'dbo.CK_Products_Stock', N'C') IS NULL
    ALTER TABLE dbo.Products ADD CONSTRAINT CK_Products_Stock CHECK (Stock >= 0);

-- Categories (1) -> Products (N)
IF OBJECT_ID(N'dbo.FK_Products_Categories', N'F') IS NULL
    ALTER TABLE dbo.Products ADD CONSTRAINT FK_Products_Categories
        FOREIGN KEY (CategoryID) REFERENCES dbo.Categories (CategoryID);

-- Orders default to the current date and time
IF OBJECT_ID(N'dbo.DF_Orders_OrderDate', N'D') IS NULL
    ALTER TABLE dbo.Orders ADD CONSTRAINT DF_Orders_OrderDate DEFAULT GETDATE() FOR OrderDate;

-- Customers (1) -> Orders (N)
IF OBJECT_ID(N'dbo.FK_Orders_Customers', N'F') IS NULL
    ALTER TABLE dbo.Orders ADD CONSTRAINT FK_Orders_Customers
        FOREIGN KEY (CustomerID) REFERENCES dbo.Customers (CustomerID);

-- Orders (1) -> OrderDetails (N)
IF OBJECT_ID(N'dbo.FK_OrderDetails_Orders', N'F') IS NULL
    ALTER TABLE dbo.OrderDetails ADD CONSTRAINT FK_OrderDetails_Orders
        FOREIGN KEY (OrderID) REFERENCES dbo.Orders (OrderID);

-- Products (1) -> OrderDetails (N)
IF OBJECT_ID(N'dbo.FK_OrderDetails_Products', N'F') IS NULL
    ALTER TABLE dbo.OrderDetails ADD CONSTRAINT FK_OrderDetails_Products
        FOREIGN KEY (ProductID) REFERENCES dbo.Products (ProductID);

-- Order lines must have a positive quantity
IF OBJECT_ID(N'dbo.CK_OrderDetails_Quantity', N'C') IS NULL
    ALTER TABLE dbo.OrderDetails ADD CONSTRAINT CK_OrderDetails_Quantity CHECK (Quantity > 0);
GO

PRINT 'Tables and constraints are in place.';
GO

-- ============================================
-- 4. Sample Data Insertion
-- ============================================
USE NovaStoreDB;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;   -- any error rolls back the whole transaction
GO

BEGIN TRANSACTION;

-- --------------------------------------------
-- Categories (5)
-- --------------------------------------------
IF NOT EXISTS (SELECT 1 FROM dbo.Categories)
BEGIN
    INSERT INTO dbo.Categories (CategoryName)
    VALUES ('Electronics'), ('Clothing'), ('Books'), ('Cosmetics'), ('Home & Living');
    PRINT 'Categories inserted.';
END

-- --------------------------------------------
-- Customers (6) - fictional people, example.com emails
-- --------------------------------------------
IF NOT EXISTS (SELECT 1 FROM dbo.Customers)
BEGIN
    INSERT INTO dbo.Customers (FullName, City, Email)
    VALUES ('Ahmet Yilmaz',  'Istanbul', 'ahmet.yilmaz@example.com'),
           ('Elif Kaya',     'Ankara',   'elif.kaya@example.com'),
           ('Mehmet Demir',  'Izmir',    'mehmet.demir@example.com'),
           ('Zeynep Celik',  'Bursa',    'zeynep.celik@example.com'),
           ('Deniz Arslan',  'Tekirdag', 'deniz.arslan@example.com'),
           ('Selin Aydin',   'Antalya',  'selin.aydin@example.com');
    PRINT 'Customers inserted.';
END

-- --------------------------------------------
-- Products (20) - 4 per category
-- Stock mix: below 20, above 20, and one product out of stock (0)
-- --------------------------------------------
IF NOT EXISTS (SELECT 1 FROM dbo.Products)
BEGIN
    INSERT INTO dbo.Products (ProductName, Price, Stock, CategoryID)
    SELECT v.ProductName, v.Price, v.Stock, c.CategoryID
    FROM (VALUES
        ('Wireless Headphones',        2499.90,  15, 'Electronics'),
        ('Mechanical Keyboard',        1899.00,   8, 'Electronics'),
        ('Bluetooth Speaker',          1299.50,  25, 'Electronics'),
        ('Portable Power Bank',         749.99,  40, 'Electronics'),
        ('Cotton T-Shirt',              249.90, 120, 'Clothing'),
        ('Denim Jacket',               1149.00,  12, 'Clothing'),
        ('Running Shoes',              2199.00,  18, 'Clothing'),
        ('Classic Hoodie',              649.90,  35, 'Clothing'),
        ('Clean Code',                  459.00,  22, 'Books'),
        ('Database System Concepts',    899.00,   5, 'Books'),
        ('Atomic Habits',               289.50,  60, 'Books'),
        ('Introduction to Algorithms', 1349.00,   3, 'Books'),
        ('Facial Cleanser',             189.90,  45, 'Cosmetics'),
        ('Moisturizing Cream',          329.00,  30, 'Cosmetics'),
        ('Sunscreen SPF 50',            399.90,  14, 'Cosmetics'),
        ('Vitamin C Serum',             549.00,   9, 'Cosmetics'),
        ('Desk Lamp',                   579.00,  27, 'Home & Living'),
        ('Coffee Mug Set',              349.90,  50, 'Home & Living'),
        ('Decorative Vase',             449.00,   0, 'Home & Living'),
        ('Storage Organizer',           229.90,  16, 'Home & Living')
    ) AS v (ProductName, Price, Stock, CategoryName)
    INNER JOIN dbo.Categories AS c ON c.CategoryName = v.CategoryName;
    PRINT 'Products inserted.';
END

-- --------------------------------------------
-- Orders (15) and OrderDetails
-- OrderNo is a script-only key used to link lines to their order header.
-- Selin Aydin intentionally has no orders (tests LEFT JOIN behaviour).
-- --------------------------------------------
IF NOT EXISTS (SELECT 1 FROM dbo.Orders)
BEGIN
    DECLARE @OrderHeaders TABLE (OrderNo INT, Email VARCHAR(100), OrderDate DATETIME);
    INSERT INTO @OrderHeaders (OrderNo, Email, OrderDate)
    VALUES ( 1, 'ahmet.yilmaz@example.com',  '2026-06-03 10:15:00'),
           ( 2, 'elif.kaya@example.com',     '2026-06-18 14:40:00'),
           ( 3, 'mehmet.demir@example.com',  '2026-07-02 09:05:00'),
           ( 4, 'ahmet.yilmaz@example.com',  '2026-07-21 19:30:00'),
           ( 5, 'zeynep.celik@example.com',  '2026-08-09 11:20:00'),
           ( 6, 'deniz.arslan@example.com',  '2026-08-27 16:45:00'),
           ( 7, 'elif.kaya@example.com',     '2026-09-12 13:10:00'),
           ( 8, 'mehmet.demir@example.com',  '2026-09-30 20:25:00'),
           ( 9, 'ahmet.yilmaz@example.com',  '2026-10-14 08:50:00'),
           (10, 'deniz.arslan@example.com',  '2026-10-29 17:35:00'),
           (11, 'zeynep.celik@example.com',  '2026-11-08 12:00:00'),
           (12, 'elif.kaya@example.com',     '2026-11-22 15:55:00'),
           (13, 'mehmet.demir@example.com',  '2026-12-01 10:40:00'),
           (14, 'deniz.arslan@example.com',  '2026-12-06 18:15:00'),
           (15, 'ahmet.yilmaz@example.com',  '2026-12-10 21:05:00');

    DECLARE @OrderLines TABLE (OrderNo INT, ProductName VARCHAR(100), Quantity INT);
    INSERT INTO @OrderLines (OrderNo, ProductName, Quantity)
    VALUES ( 1, 'Wireless Headphones',        1),
           ( 1, 'Clean Code',                 1),
           ( 2, 'Cotton T-Shirt',             3),
           ( 2, 'Facial Cleanser',            2),
           ( 3, 'Mechanical Keyboard',        1),
           ( 4, 'Database System Concepts',   1),
           ( 4, 'Coffee Mug Set',             2),
           ( 5, 'Running Shoes',              1),
           ( 5, 'Sunscreen SPF 50',           1),
           ( 5, 'Vitamin C Serum',            1),
           ( 6, 'Bluetooth Speaker',          1),
           ( 7, 'Atomic Habits',              2),
           ( 7, 'Moisturizing Cream',         1),
           ( 8, 'Denim Jacket',               1),
           ( 8, 'Classic Hoodie',             1),
           ( 9, 'Portable Power Bank',        2),
           ( 9, 'Desk Lamp',                  1),
           (10, 'Introduction to Algorithms', 1),
           (11, 'Storage Organizer',          3),
           (11, 'Decorative Vase',            1),
           (12, 'Wireless Headphones',        1),
           (13, 'Atomic Habits',              1),
           (13, 'Clean Code',                 1),
           (13, 'Coffee Mug Set',             1),
           (14, 'Cotton T-Shirt',             2),
           (15, 'Running Shoes',              1),
           (15, 'Classic Hoodie',             2);

    -- Insert headers one by one in OrderNo order and remember the generated OrderID
    DECLARE @OrderMap TABLE (OrderNo INT, OrderID INT);
    DECLARE @No INT = 1, @NewOrderID INT;
    WHILE @No <= (SELECT MAX(OrderNo) FROM @OrderHeaders)
    BEGIN
        INSERT INTO dbo.Orders (CustomerID, OrderDate, TotalAmount)
        SELECT c.CustomerID, h.OrderDate, 0
        FROM @OrderHeaders AS h
        INNER JOIN dbo.Customers AS c ON c.Email = h.Email
        WHERE h.OrderNo = @No;

        IF @@ROWCOUNT <> 1
            THROW 50001, 'Order header refers to an unknown customer.', 1;

        SET @NewOrderID = SCOPE_IDENTITY();
        INSERT INTO @OrderMap (OrderNo, OrderID) VALUES (@No, @NewOrderID);
        SET @No += 1;
    END

    -- Insert order lines, resolving OrderID and ProductID
    INSERT INTO dbo.OrderDetails (OrderID, ProductID, Quantity)
    SELECT m.OrderID, p.ProductID, l.Quantity
    FROM @OrderLines AS l
    INNER JOIN @OrderMap    AS m ON m.OrderNo = l.OrderNo
    INNER JOIN dbo.Products AS p ON p.ProductName = l.ProductName;

    IF @@ROWCOUNT <> (SELECT COUNT(*) FROM @OrderLines)
        THROW 50002, 'Order line refers to an unknown product.', 1;

    -- TotalAmount = SUM(Price x Quantity) of each order's lines
    UPDATE o
    SET o.TotalAmount = t.LineTotal
    FROM dbo.Orders AS o
    INNER JOIN (
        SELECT od.OrderID, SUM(p.Price * od.Quantity) AS LineTotal
        FROM dbo.OrderDetails AS od
        INNER JOIN dbo.Products AS p ON p.ProductID = od.ProductID
        GROUP BY od.OrderID
    ) AS t ON t.OrderID = o.OrderID;

    PRINT 'Orders and order details inserted; totals calculated.';
END

COMMIT TRANSACTION;
GO

USE NovaStoreDB;
GO

-- ============================================
-- 5. Query 1 - Low Stock Products
-- Lists products with fewer than 20 units in stock,
-- ordered from the highest to the lowest stock.
-- ============================================
SELECT ProductName, Stock
FROM dbo.Products
WHERE Stock < 20
ORDER BY Stock DESC;
GO

-- ============================================
-- 6. Query 2 - Customer Order Report
-- Shows which customer placed an order, from which city, when,
-- and the order total. INNER JOIN returns only customers with orders.
-- ============================================
SELECT c.FullName, c.City, o.OrderDate, o.TotalAmount
FROM dbo.Customers AS c
INNER JOIN dbo.Orders AS o ON o.CustomerID = c.CustomerID
ORDER BY o.OrderDate;
GO

-- ============================================
-- 7. Query 3 - Detailed Customer Purchase Report
-- Lists the products bought by Ahmet Yilmaz with price and category,
-- chaining all five tables with INNER JOINs.
-- ============================================
SELECT p.ProductName, p.Price, cat.CategoryName
FROM dbo.Customers AS c
INNER JOIN dbo.Orders       AS o   ON o.CustomerID   = c.CustomerID
INNER JOIN dbo.OrderDetails AS od  ON od.OrderID     = o.OrderID
INNER JOIN dbo.Products     AS p   ON p.ProductID    = od.ProductID
INNER JOIN dbo.Categories   AS cat ON cat.CategoryID = p.CategoryID
WHERE c.FullName = 'Ahmet Yilmaz'
ORDER BY o.OrderDate, p.ProductName;
GO

-- ============================================
-- 8. Query 4 - Product Count by Category
-- Counts distinct products per category. LEFT JOIN keeps categories
-- without products; COUNT(p.ProductID) returns 0 for them.
-- ============================================
SELECT cat.CategoryName, COUNT(p.ProductID) AS ProductCount
FROM dbo.Categories AS cat
LEFT JOIN dbo.Products AS p ON p.CategoryID = cat.CategoryID
GROUP BY cat.CategoryID, cat.CategoryName
ORDER BY cat.CategoryName;
GO

-- ============================================
-- 9. Query 5 - Customer Revenue Analysis
-- Total revenue per customer, highest first. Only Orders is joined
-- (not OrderDetails), so each order total is counted exactly once.
-- LEFT JOIN + ISNULL shows customers without orders with 0 revenue.
-- ============================================
SELECT c.CustomerID, c.FullName, ISNULL(SUM(o.TotalAmount), 0) AS TotalRevenue
FROM dbo.Customers AS c
LEFT JOIN dbo.Orders AS o ON o.CustomerID = c.CustomerID
GROUP BY c.CustomerID, c.FullName
ORDER BY TotalRevenue DESC;
GO

-- ============================================
-- 10. Query 6 - Order Age Analysis
-- Number of days since each order, calculated at run time.
-- ============================================
SELECT OrderID, OrderDate, DATEDIFF(DAY, OrderDate, GETDATE()) AS DaysSinceOrder
FROM dbo.Orders
ORDER BY OrderID;
GO

-- ============================================
-- 11. View Creation
-- ============================================
USE NovaStoreDB;
GO

CREATE OR ALTER VIEW dbo.vw_SiparisOzet
AS
SELECT c.FullName     AS CustomerName,
       o.OrderDate,
       p.ProductName,
       od.Quantity
FROM dbo.Customers AS c
INNER JOIN dbo.Orders       AS o  ON o.CustomerID = c.CustomerID
INNER JOIN dbo.OrderDetails AS od ON od.OrderID   = o.OrderID
INNER JOIN dbo.Products     AS p  ON p.ProductID  = od.ProductID;
GO

-- ============================================
-- 12. View Testing
-- ============================================
USE NovaStoreDB;
GO
SELECT * FROM vw_SiparisOzet;
GO

-- ============================================
-- 13. Database Backup
-- ============================================
-- Writes a full backup to C:\Yedek\NovaStoreDB.bak on the machine running SQL Server.
-- The folder must exist and be writable by the SQL Server service account.
-- (SQL Server on Linux maps C:\ to /, so the folder there is /Yedek.)
USE master;
GO

BACKUP DATABASE NovaStoreDB
TO DISK = 'C:\Yedek\NovaStoreDB.bak';
GO

-- --------------------------------------------
-- Backup verification: checks the backup file is complete and readable
-- (does not restore anything)
-- --------------------------------------------
RESTORE VERIFYONLY
FROM DISK = 'C:\Yedek\NovaStoreDB.bak';
GO

-- --------------------------------------------
-- Backup history recorded by SQL Server
-- --------------------------------------------
SELECT TOP 1 bs.database_name, bs.backup_start_date, bs.backup_finish_date,
       CAST(bs.backup_size / 1024.0 / 1024.0 AS DECIMAL(10,2)) AS BackupSizeMB,
       bmf.physical_device_name
FROM msdb.dbo.backupset AS bs
INNER JOIN msdb.dbo.backupmediafamily AS bmf ON bmf.media_set_id = bs.media_set_id
WHERE bs.database_name = 'NovaStoreDB'
ORDER BY bs.backup_finish_date DESC;
GO

-- ============================================
-- ADDITIONAL SQL ANALYTICS (optional, not part of the mandatory steps)
-- ============================================
USE NovaStoreDB;
GO

-- ============================================
-- A1: Monthly Revenue Analysis
-- ============================================
SELECT YEAR(OrderDate) AS OrderYear, MONTH(OrderDate) AS OrderMonth,
       COUNT(*) AS OrderCount, SUM(TotalAmount) AS MonthlyRevenue
FROM dbo.Orders
GROUP BY YEAR(OrderDate), MONTH(OrderDate)
ORDER BY OrderYear, OrderMonth;
GO

-- ============================================
-- A2: Top 5 Selling Products (by units sold)
-- ============================================
SELECT TOP 5 p.ProductName, SUM(od.Quantity) AS UnitsSold
FROM dbo.OrderDetails AS od
INNER JOIN dbo.Products AS p ON p.ProductID = od.ProductID
GROUP BY p.ProductID, p.ProductName
ORDER BY UnitsSold DESC, p.ProductName;
GO

-- ============================================
-- A3: Best Performing Categories (by sales revenue)
-- ============================================
SELECT cat.CategoryName, SUM(p.Price * od.Quantity) AS CategoryRevenue
FROM dbo.OrderDetails AS od
INNER JOIN dbo.Products   AS p   ON p.ProductID    = od.ProductID
INNER JOIN dbo.Categories AS cat ON cat.CategoryID = p.CategoryID
GROUP BY cat.CategoryName
ORDER BY CategoryRevenue DESC;
GO

-- ============================================
-- A4: Average Order Value
-- ============================================
SELECT COUNT(*) AS OrderCount, SUM(TotalAmount) AS TotalRevenue,
       CAST(AVG(TotalAmount) AS DECIMAL(10,2)) AS AverageOrderValue,
       CAST(SUM(TotalAmount) / NULLIF(COUNT(*), 0) AS DECIMAL(10,2)) AS CrossCheckSumDivCount
FROM dbo.Orders;
GO

-- ============================================
-- A5: Customers Without Orders
-- ============================================
SELECT c.CustomerID, c.FullName, c.City
FROM dbo.Customers AS c
WHERE NOT EXISTS (SELECT 1 FROM dbo.Orders AS o WHERE o.CustomerID = c.CustomerID);
GO

-- ============================================
-- A6: Inventory Value Analysis (Price x Stock)
-- ============================================
SELECT ProductName, Price, Stock, Price * Stock AS InventoryValue
FROM dbo.Products
ORDER BY InventoryValue DESC;

SELECT SUM(Price * Stock) AS TotalInventoryValue FROM dbo.Products;
GO

-- ============================================
-- A7: Above Average Spending Customers (CTE)
-- Average is taken over customers who placed at least one order.
-- ============================================
WITH CustomerSpend AS (
    SELECT c.CustomerID, c.FullName, SUM(o.TotalAmount) AS TotalSpent
    FROM dbo.Customers AS c
    INNER JOIN dbo.Orders AS o ON o.CustomerID = c.CustomerID
    GROUP BY c.CustomerID, c.FullName
)
SELECT CustomerID, FullName, TotalSpent
FROM CustomerSpend
WHERE TotalSpent > (SELECT AVG(TotalSpent) FROM CustomerSpend)
ORDER BY TotalSpent DESC;
GO

-- ============================================
-- A8: City-Based Revenue Analysis
-- ============================================
SELECT c.City, COUNT(o.OrderID) AS OrderCount, ISNULL(SUM(o.TotalAmount), 0) AS CityRevenue
FROM dbo.Customers AS c
LEFT JOIN dbo.Orders AS o ON o.CustomerID = c.CustomerID
GROUP BY c.City
ORDER BY CityRevenue DESC;
GO
