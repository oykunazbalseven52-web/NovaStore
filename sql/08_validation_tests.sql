-- ============================================
-- 08: Validation Tests
-- Schema, data, constraint and query tests.
-- Every test writes one row to #TestResults (PASS / FAIL).
-- Constraint tests run inside transactions that are always rolled back,
-- so demo rows are never changed. Note: rolled-back inserts still consume
-- IDENTITY values, so the next real insert may skip some ID numbers.
-- This is expected SQL Server behaviour and does not affect data integrity.
-- ============================================
USE NovaStoreDB;
GO
SET NOCOUNT ON;
SET XACT_ABORT OFF;   -- allow TRY/CATCH to handle expected errors
GO

IF OBJECT_ID('tempdb..#TestResults') IS NOT NULL DROP TABLE #TestResults;
CREATE TABLE #TestResults (
    TestID   INT IDENTITY(1,1),
    Category VARCHAR(20),
    TestName VARCHAR(100),
    Expected VARCHAR(200),
    Actual   VARCHAR(200),
    Result   AS (CASE WHEN Expected = Actual THEN 'PASS' ELSE 'FAIL' END)
);
GO

-- ============================================
-- 1. Schema Validation
-- ============================================
INSERT INTO #TestResults (Category, TestName, Expected, Actual)
SELECT 'Schema', 'Five tables exist', '5',
       CAST(COUNT(*) AS VARCHAR) FROM sys.tables
WHERE name IN ('Categories','Customers','Products','Orders','OrderDetails');

INSERT INTO #TestResults (Category, TestName, Expected, Actual)
SELECT 'Schema', 'Primary keys', '5', CAST(COUNT(*) AS VARCHAR)
FROM sys.key_constraints WHERE type = 'PK';

INSERT INTO #TestResults (Category, TestName, Expected, Actual)
SELECT 'Schema', 'Foreign keys', '4', CAST(COUNT(*) AS VARCHAR) FROM sys.foreign_keys;

INSERT INTO #TestResults (Category, TestName, Expected, Actual)
SELECT 'Schema', 'FK targets correct', '4', CAST(COUNT(*) AS VARCHAR)
FROM sys.foreign_keys AS fk
WHERE (fk.name = 'FK_Products_Categories'   AND OBJECT_NAME(fk.parent_object_id) = 'Products'     AND OBJECT_NAME(fk.referenced_object_id) = 'Categories')
   OR (fk.name = 'FK_Orders_Customers'      AND OBJECT_NAME(fk.parent_object_id) = 'Orders'       AND OBJECT_NAME(fk.referenced_object_id) = 'Customers')
   OR (fk.name = 'FK_OrderDetails_Orders'   AND OBJECT_NAME(fk.parent_object_id) = 'OrderDetails' AND OBJECT_NAME(fk.referenced_object_id) = 'Orders')
   OR (fk.name = 'FK_OrderDetails_Products' AND OBJECT_NAME(fk.parent_object_id) = 'OrderDetails' AND OBJECT_NAME(fk.referenced_object_id) = 'Products');

INSERT INTO #TestResults (Category, TestName, Expected, Actual)
SELECT 'Schema', 'IDENTITY(1,1) columns', '5', CAST(COUNT(*) AS VARCHAR)
FROM sys.identity_columns
WHERE OBJECTPROPERTY(object_id, 'IsUserTable') = 1 AND seed_value = 1 AND increment_value = 1;

INSERT INTO #TestResults (Category, TestName, Expected, Actual)
SELECT 'Schema', 'UNIQUE constraint on Customers.Email', '1', CAST(COUNT(*) AS VARCHAR)
FROM sys.key_constraints WHERE type = 'UQ' AND name = 'UQ_Customers_Email';

INSERT INTO #TestResults (Category, TestName, Expected, Actual)
SELECT 'Schema', 'DEFAULT constraints (Stock, OrderDate)', '2', CAST(COUNT(*) AS VARCHAR)
FROM sys.default_constraints WHERE name IN ('DF_Products_Stock', 'DF_Orders_OrderDate');

INSERT INTO #TestResults (Category, TestName, Expected, Actual)
SELECT 'Schema', 'CHECK constraints', '3', CAST(COUNT(*) AS VARCHAR)
FROM sys.check_constraints
WHERE name IN ('CK_Products_Price', 'CK_Products_Stock', 'CK_OrderDetails_Quantity');

INSERT INTO #TestResults (Category, TestName, Expected, Actual)
SELECT 'Schema', 'Column data types match spec', '19', CAST(COUNT(*) AS VARCHAR)
FROM INFORMATION_SCHEMA.COLUMNS AS c
INNER JOIN (VALUES
    ('Categories','CategoryID','int',NULL),        ('Categories','CategoryName','varchar',50),
    ('Customers','CustomerID','int',NULL),          ('Customers','FullName','varchar',50),
    ('Customers','City','varchar',20),              ('Customers','Email','varchar',100),
    ('Products','ProductID','int',NULL),            ('Products','ProductName','varchar',100),
    ('Products','Price','decimal',NULL),            ('Products','Stock','int',NULL),
    ('Products','CategoryID','int',NULL),           ('Orders','OrderID','int',NULL),
    ('Orders','CustomerID','int',NULL),             ('Orders','OrderDate','datetime',NULL),
    ('Orders','TotalAmount','decimal',NULL),        ('OrderDetails','DetailID','int',NULL),
    ('OrderDetails','OrderID','int',NULL),          ('OrderDetails','ProductID','int',NULL),
    ('OrderDetails','Quantity','int',NULL)
) AS s (TableName, ColumnName, DataType, MaxLen)
    ON  s.TableName = c.TABLE_NAME AND s.ColumnName = c.COLUMN_NAME AND s.DataType = c.DATA_TYPE
    AND (s.MaxLen IS NULL OR s.MaxLen = c.CHARACTER_MAXIMUM_LENGTH)
    AND (s.DataType <> 'decimal' OR (c.NUMERIC_PRECISION = 10 AND c.NUMERIC_SCALE = 2));
GO

-- ============================================
-- 2. Data Validation
-- ============================================
INSERT INTO #TestResults (Category, TestName, Expected, Actual)
SELECT 'Data', 'Category count', '5',  CAST(COUNT(*) AS VARCHAR) FROM dbo.Categories UNION ALL
SELECT 'Data', 'Product count',  '20', CAST(COUNT(*) AS VARCHAR) FROM dbo.Products   UNION ALL
SELECT 'Data', 'Customer count', '6',  CAST(COUNT(*) AS VARCHAR) FROM dbo.Customers  UNION ALL
SELECT 'Data', 'Order count',    '15', CAST(COUNT(*) AS VARCHAR) FROM dbo.Orders     UNION ALL
SELECT 'Data', 'Order line count', '27', CAST(COUNT(*) AS VARCHAR) FROM dbo.OrderDetails;

INSERT INTO #TestResults (Category, TestName, Expected, Actual)
SELECT 'Data', 'Order lines with invalid order or product', '0', CAST(COUNT(*) AS VARCHAR)
FROM dbo.OrderDetails AS od
LEFT JOIN dbo.Orders   AS o ON o.OrderID   = od.OrderID
LEFT JOIN dbo.Products AS p ON p.ProductID = od.ProductID
WHERE o.OrderID IS NULL OR p.ProductID IS NULL;

INSERT INTO #TestResults (Category, TestName, Expected, Actual)
SELECT 'Data', 'Orders with invalid customer', '0', CAST(COUNT(*) AS VARCHAR)
FROM dbo.Orders AS o
LEFT JOIN dbo.Customers AS c ON c.CustomerID = o.CustomerID
WHERE c.CustomerID IS NULL;

INSERT INTO #TestResults (Category, TestName, Expected, Actual)
SELECT 'Data', 'Orders without any order line', '0', CAST(COUNT(*) AS VARCHAR)
FROM dbo.Orders AS o
WHERE NOT EXISTS (SELECT 1 FROM dbo.OrderDetails AS od WHERE od.OrderID = o.OrderID);

INSERT INTO #TestResults (Category, TestName, Expected, Actual)
SELECT 'Data', 'TotalAmount <> SUM(Price x Quantity)', '0', CAST(COUNT(*) AS VARCHAR)
FROM dbo.Orders AS o
INNER JOIN (
    SELECT od.OrderID, SUM(p.Price * od.Quantity) AS LineTotal
    FROM dbo.OrderDetails AS od
    INNER JOIN dbo.Products AS p ON p.ProductID = od.ProductID
    GROUP BY od.OrderID
) AS t ON t.OrderID = o.OrderID
WHERE o.TotalAmount <> t.LineTotal;

INSERT INTO #TestResults (Category, TestName, Expected, Actual)
SELECT 'Data', 'Products with negative stock', '0', CAST(COUNT(*) AS VARCHAR) FROM dbo.Products WHERE Stock < 0 UNION ALL
SELECT 'Data', 'Products with negative price', '0', CAST(COUNT(*) AS VARCHAR) FROM dbo.Products WHERE Price < 0;
GO

-- ============================================
-- 3. Constraint Testing (every change is rolled back)
-- Error 2627 = UNIQUE violation, 547 = FOREIGN KEY / CHECK violation
-- ============================================
DECLARE @Before INT = (SELECT COUNT(*) FROM dbo.Customers) + (SELECT COUNT(*) FROM dbo.Products)
                    + (SELECT COUNT(*) FROM dbo.Orders)    + (SELECT COUNT(*) FROM dbo.OrderDetails);
DECLARE @Err INT;

-- 3.1 Duplicate email
SET @Err = 0;
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.Customers (FullName, City, Email) VALUES ('Test User', 'Istanbul', 'ahmet.yilmaz@example.com');
END TRY
BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT INTO #TestResults (Category, TestName, Expected, Actual)
VALUES ('Constraint', 'Duplicate email rejected', 'Error 2627', 'Error ' + CAST(@Err AS VARCHAR));

-- 3.2 Product with non-existent category
SET @Err = 0;
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.Products (ProductName, Price, Stock, CategoryID) VALUES ('Test Product', 10, 1, 99999);
END TRY
BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT INTO #TestResults (Category, TestName, Expected, Actual)
VALUES ('Constraint', 'Product with unknown category rejected', 'Error 547', 'Error ' + CAST(@Err AS VARCHAR));

-- 3.3 Order for non-existent customer
SET @Err = 0;
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.Orders (CustomerID, TotalAmount) VALUES (99999, 0);
END TRY
BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT INTO #TestResults (Category, TestName, Expected, Actual)
VALUES ('Constraint', 'Order with unknown customer rejected', 'Error 547', 'Error ' + CAST(@Err AS VARCHAR));

-- 3.4 Order line with non-existent product
SET @Err = 0;
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.OrderDetails (OrderID, ProductID, Quantity)
    VALUES ((SELECT MIN(OrderID) FROM dbo.Orders), 99999, 1);
END TRY
BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT INTO #TestResults (Category, TestName, Expected, Actual)
VALUES ('Constraint', 'Order line with unknown product rejected', 'Error 547', 'Error ' + CAST(@Err AS VARCHAR));

-- 3.5 Negative stock
SET @Err = 0;
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.Products (ProductName, Price, Stock, CategoryID)
    VALUES ('Test Product', 10, -1, (SELECT MIN(CategoryID) FROM dbo.Categories));
END TRY
BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT INTO #TestResults (Category, TestName, Expected, Actual)
VALUES ('Constraint', 'Negative stock rejected', 'Error 547', 'Error ' + CAST(@Err AS VARCHAR));

-- 3.6 Negative price
SET @Err = 0;
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.Products (ProductName, Price, Stock, CategoryID)
    VALUES ('Test Product', -10, 1, (SELECT MIN(CategoryID) FROM dbo.Categories));
END TRY
BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT INTO #TestResults (Category, TestName, Expected, Actual)
VALUES ('Constraint', 'Negative price rejected', 'Error 547', 'Error ' + CAST(@Err AS VARCHAR));

-- 3.7 Zero quantity
SET @Err = 0;
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.OrderDetails (OrderID, ProductID, Quantity)
    VALUES ((SELECT MIN(OrderID) FROM dbo.Orders), (SELECT MIN(ProductID) FROM dbo.Products), 0);
END TRY
BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT INTO #TestResults (Category, TestName, Expected, Actual)
VALUES ('Constraint', 'Zero quantity rejected', 'Error 547', 'Error ' + CAST(@Err AS VARCHAR));

-- 3.8 Negative quantity
SET @Err = 0;
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.OrderDetails (OrderID, ProductID, Quantity)
    VALUES ((SELECT MIN(OrderID) FROM dbo.Orders), (SELECT MIN(ProductID) FROM dbo.Products), -2);
END TRY
BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT INTO #TestResults (Category, TestName, Expected, Actual)
VALUES ('Constraint', 'Negative quantity rejected', 'Error 547', 'Error ' + CAST(@Err AS VARCHAR));

-- 3.9 DEFAULT values work (rolled back)
DECLARE @DefStock INT, @DefDateOk INT;
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.Products (ProductName, Price, CategoryID)
    VALUES ('Default Test', 1, (SELECT MIN(CategoryID) FROM dbo.Categories));
    SELECT @DefStock = Stock FROM dbo.Products WHERE ProductID = SCOPE_IDENTITY();
    INSERT INTO dbo.Orders (CustomerID, TotalAmount) VALUES ((SELECT MIN(CustomerID) FROM dbo.Customers), 0);
    SELECT @DefDateOk = CASE WHEN ABS(DATEDIFF(SECOND, OrderDate, GETDATE())) < 60 THEN 1 ELSE 0 END
    FROM dbo.Orders WHERE OrderID = SCOPE_IDENTITY();
END TRY
BEGIN CATCH
    PRINT 'Unexpected error in DEFAULT test: ' + ERROR_MESSAGE();
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT INTO #TestResults (Category, TestName, Expected, Actual)
VALUES ('Constraint', 'DEFAULT Stock = 0', '0', CAST(@DefStock AS VARCHAR)),
       ('Constraint', 'DEFAULT OrderDate = GETDATE()', '1', CAST(@DefDateOk AS VARCHAR));

-- Demo data unchanged after all constraint tests
DECLARE @After INT = (SELECT COUNT(*) FROM dbo.Customers) + (SELECT COUNT(*) FROM dbo.Products)
                   + (SELECT COUNT(*) FROM dbo.Orders)    + (SELECT COUNT(*) FROM dbo.OrderDetails);
INSERT INTO #TestResults (Category, TestName, Expected, Actual)
VALUES ('Constraint', 'Row counts unchanged after tests', CAST(@Before AS VARCHAR), CAST(@After AS VARCHAR));
GO

-- ============================================
-- 4. Query Testing
-- ============================================

-- Q1: every row has Stock < 20 and rows are sorted descending
WITH Q1 AS (
    SELECT ProductName, Stock, ROW_NUMBER() OVER (ORDER BY Stock DESC) AS rn
    FROM dbo.Products WHERE Stock < 20
)
INSERT INTO #TestResults (Category, TestName, Expected, Actual)
SELECT 'Query', 'Q1 low stock rows (Stock < 20)', '10', CAST(COUNT(*) AS VARCHAR) FROM Q1;

-- Q1 order: run the real query, store output with its row position,
-- then count rows whose stock is higher than the previous row (must be 0)
DECLARE @Q1 TABLE (Pos INT IDENTITY(1,1), ProductName VARCHAR(100), Stock INT);
INSERT INTO @Q1 (ProductName, Stock)
SELECT ProductName, Stock FROM dbo.Products WHERE Stock < 20 ORDER BY Stock DESC;
INSERT INTO #TestResults (Category, TestName, Expected, Actual)
SELECT 'Query', 'Q1 sorted by Stock DESC (out-of-order rows)', '0', CAST(COUNT(*) AS VARCHAR)
FROM @Q1 AS cur INNER JOIN @Q1 AS prev ON prev.Pos = cur.Pos - 1
WHERE cur.Stock > prev.Stock;

-- Q2: one row per order (no duplication from the join)
INSERT INTO #TestResults (Category, TestName, Expected, Actual)
SELECT 'Query', 'Q2 rows = order count', CAST((SELECT COUNT(*) FROM dbo.Orders) AS VARCHAR), CAST(COUNT(*) AS VARCHAR)
FROM dbo.Customers AS c INNER JOIN dbo.Orders AS o ON o.CustomerID = c.CustomerID;

-- Q3: must return rows (fixed expectation from the sample data)
INSERT INTO #TestResults (Category, TestName, Expected, Actual)
SELECT 'Query', 'Q3 returns rows for Ahmet Yilmaz', '8', CAST(COUNT(*) AS VARCHAR)
FROM dbo.Customers AS c
INNER JOIN dbo.Orders       AS o   ON o.CustomerID   = c.CustomerID
INNER JOIN dbo.OrderDetails AS od  ON od.OrderID     = o.OrderID
INNER JOIN dbo.Products     AS p   ON p.ProductID    = od.ProductID
INNER JOIN dbo.Categories   AS cat ON cat.CategoryID = p.CategoryID
WHERE c.FullName = 'Ahmet Yilmaz';

-- Q3: Ahmet Yilmaz purchase report returns his order lines
INSERT INTO #TestResults (Category, TestName, Expected, Actual)
SELECT 'Query', 'Q3 rows for Ahmet Yilmaz = his order lines',
       CAST((SELECT COUNT(*) FROM dbo.OrderDetails od
             INNER JOIN dbo.Orders o ON o.OrderID = od.OrderID
             INNER JOIN dbo.Customers c ON c.CustomerID = o.CustomerID
             WHERE c.FullName = 'Ahmet Yilmaz') AS VARCHAR),
       CAST(COUNT(*) AS VARCHAR)
FROM dbo.Customers AS c
INNER JOIN dbo.Orders       AS o   ON o.CustomerID   = c.CustomerID
INNER JOIN dbo.OrderDetails AS od  ON od.OrderID     = o.OrderID
INNER JOIN dbo.Products     AS p   ON p.ProductID    = od.ProductID
INNER JOIN dbo.Categories   AS cat ON cat.CategoryID = p.CategoryID
WHERE c.FullName = 'Ahmet Yilmaz';

-- Q4: a category without products shows 0 (tested in a rolled-back transaction)
DECLARE @EmptyCount INT;
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.Categories (CategoryName) VALUES ('Empty Test Category');
    SELECT @EmptyCount = COUNT(p.ProductID)
    FROM dbo.Categories AS cat
    LEFT JOIN dbo.Products AS p ON p.CategoryID = cat.CategoryID
    WHERE cat.CategoryName = 'Empty Test Category'
    GROUP BY cat.CategoryID, cat.CategoryName;
END TRY
BEGIN CATCH
    PRINT 'Unexpected error in Q4 test: ' + ERROR_MESSAGE();
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT INTO #TestResults (Category, TestName, Expected, Actual)
VALUES ('Query', 'Q4 empty category shows ProductCount 0', '0', CAST(@EmptyCount AS VARCHAR));

-- Q5: revenue total equals SUM(TotalAmount); one row per customer
INSERT INTO #TestResults (Category, TestName, Expected, Actual)
SELECT 'Query', 'Q5 revenue total = SUM(Orders.TotalAmount)',
       CAST((SELECT SUM(TotalAmount) FROM dbo.Orders) AS VARCHAR), CAST(SUM(r.TotalRevenue) AS VARCHAR)
FROM (
    SELECT c.CustomerID, ISNULL(SUM(o.TotalAmount), 0) AS TotalRevenue
    FROM dbo.Customers AS c LEFT JOIN dbo.Orders AS o ON o.CustomerID = c.CustomerID
    GROUP BY c.CustomerID, c.FullName
) AS r;

INSERT INTO #TestResults (Category, TestName, Expected, Actual)
SELECT 'Query', 'Q5 one row per customer', CAST((SELECT COUNT(*) FROM dbo.Customers) AS VARCHAR), CAST(COUNT(*) AS VARCHAR)
FROM (SELECT c.CustomerID FROM dbo.Customers AS c LEFT JOIN dbo.Orders AS o ON o.CustomerID = c.CustomerID
      GROUP BY c.CustomerID, c.FullName) AS r;

-- Q6: no negative order age
INSERT INTO #TestResults (Category, TestName, Expected, Actual)
SELECT 'Query', 'Q6 negative DaysSinceOrder', '0', CAST(COUNT(*) AS VARCHAR)
FROM dbo.Orders WHERE DATEDIFF(DAY, OrderDate, GETDATE()) < 0;

-- View: one row per order line, required columns present
INSERT INTO #TestResults (Category, TestName, Expected, Actual)
SELECT 'Query', 'View rows = OrderDetails rows',
       CAST((SELECT COUNT(*) FROM dbo.OrderDetails) AS VARCHAR), CAST(COUNT(*) AS VARCHAR)
FROM dbo.vw_SiparisOzet;

INSERT INTO #TestResults (Category, TestName, Expected, Actual)
SELECT 'Query', 'View has required columns', '4', CAST(COUNT(*) AS VARCHAR)
FROM sys.columns
WHERE object_id = OBJECT_ID('dbo.vw_SiparisOzet')
  AND name IN ('CustomerName', 'OrderDate', 'ProductName', 'Quantity');
GO

-- ============================================
-- 5. Output Column Tests
-- sp_describe_first_result_set compiles each mandatory query exactly as
-- written in 04_mandatory_queries.sql and returns its output columns.
-- ============================================
DECLARE @Queries TABLE (QueryName VARCHAR(10), QueryText NVARCHAR(MAX), ExpectedColumns VARCHAR(200));
INSERT INTO @Queries VALUES
('Q1', N'SELECT ProductName, Stock FROM dbo.Products WHERE Stock < 20 ORDER BY Stock DESC;',
       'ProductName,Stock'),
('Q2', N'SELECT c.FullName, c.City, o.OrderDate, o.TotalAmount FROM dbo.Customers AS c INNER JOIN dbo.Orders AS o ON o.CustomerID = c.CustomerID ORDER BY o.OrderDate;',
       'FullName,City,OrderDate,TotalAmount'),
('Q3', N'SELECT p.ProductName, p.Price, cat.CategoryName FROM dbo.Customers AS c INNER JOIN dbo.Orders AS o ON o.CustomerID = c.CustomerID INNER JOIN dbo.OrderDetails AS od ON od.OrderID = o.OrderID INNER JOIN dbo.Products AS p ON p.ProductID = od.ProductID INNER JOIN dbo.Categories AS cat ON cat.CategoryID = p.CategoryID WHERE c.FullName = ''Ahmet Yilmaz'' ORDER BY o.OrderDate, p.ProductName;',
       'ProductName,Price,CategoryName'),
('Q4', N'SELECT cat.CategoryName, COUNT(p.ProductID) AS ProductCount FROM dbo.Categories AS cat LEFT JOIN dbo.Products AS p ON p.CategoryID = cat.CategoryID GROUP BY cat.CategoryID, cat.CategoryName ORDER BY cat.CategoryName;',
       'CategoryName,ProductCount'),
('Q5', N'SELECT c.CustomerID, c.FullName, ISNULL(SUM(o.TotalAmount), 0) AS TotalRevenue FROM dbo.Customers AS c LEFT JOIN dbo.Orders AS o ON o.CustomerID = c.CustomerID GROUP BY c.CustomerID, c.FullName ORDER BY TotalRevenue DESC;',
       'CustomerID,FullName,TotalRevenue'),
('Q6', N'SELECT OrderID, OrderDate, DATEDIFF(DAY, OrderDate, GETDATE()) AS DaysSinceOrder FROM dbo.Orders ORDER BY OrderID;',
       'OrderID,OrderDate,DaysSinceOrder');

DECLARE @Name VARCHAR(10), @Sql NVARCHAR(MAX), @Exp VARCHAR(200), @Got VARCHAR(200);
DECLARE @Cols TABLE (is_hidden BIT, column_ordinal INT, name SYSNAME NULL, is_nullable BIT, system_type_id INT,
    system_type_name NVARCHAR(256), max_length SMALLINT, precision TINYINT, scale TINYINT, collation_name SYSNAME NULL,
    user_type_id INT, user_type_database SYSNAME NULL, user_type_schema SYSNAME NULL, user_type_name SYSNAME NULL,
    assembly_qualified_type_name NVARCHAR(4000), xml_collection_id INT, xml_collection_database SYSNAME NULL,
    xml_collection_schema SYSNAME NULL, xml_collection_name SYSNAME NULL, is_xml_document BIT, is_case_sensitive BIT,
    is_fixed_length_clr_type BIT, source_server SYSNAME NULL, source_database SYSNAME NULL, source_schema SYSNAME NULL,
    source_table SYSNAME NULL, source_column SYSNAME NULL, is_identity_column BIT, is_part_of_unique_key BIT,
    is_updateable BIT, is_computed_column BIT, is_sparse_column_set BIT, ordinal_in_order_by_list SMALLINT,
    order_by_list_length SMALLINT, order_by_is_descending SMALLINT, tds_type_id INT, tds_length INT,
    tds_collation_id INT, tds_collation_sort_id TINYINT);

DECLARE q CURSOR LOCAL FAST_FORWARD FOR SELECT QueryName, QueryText, ExpectedColumns FROM @Queries;
OPEN q;
FETCH NEXT FROM q INTO @Name, @Sql, @Exp;
WHILE @@FETCH_STATUS = 0
BEGIN
    DELETE FROM @Cols;
    INSERT INTO @Cols EXEC sys.sp_describe_first_result_set @Sql;
    SELECT @Got = STRING_AGG(name, ',') WITHIN GROUP (ORDER BY column_ordinal) FROM @Cols WHERE is_hidden = 0;
    INSERT INTO #TestResults (Category, TestName, Expected, Actual)
    VALUES ('Columns', @Name + ' output columns', @Exp, @Got);
    FETCH NEXT FROM q INTO @Name, @Sql, @Exp;
END
CLOSE q; DEALLOCATE q;
GO

-- ============================================
-- Test Summary
-- ============================================
SELECT TestID, Category, TestName, Expected, Actual, Result FROM #TestResults ORDER BY TestID;
SELECT Result, COUNT(*) AS Tests FROM #TestResults GROUP BY Result;
GO
