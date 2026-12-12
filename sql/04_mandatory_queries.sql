-- ============================================
-- 04: Mandatory SQL Queries
-- ============================================
USE NovaStoreDB;
GO

-- ============================================
-- Query 1: Low Stock Products
-- Lists products with fewer than 20 units in stock,
-- ordered from the highest to the lowest stock.
-- ============================================
SELECT ProductName, Stock
FROM dbo.Products
WHERE Stock < 20
ORDER BY Stock DESC;
GO

-- ============================================
-- Query 2: Customer Order Report
-- Shows which customer placed an order, from which city, when,
-- and the order total. INNER JOIN returns only customers with orders.
-- ============================================
SELECT c.FullName, c.City, o.OrderDate, o.TotalAmount
FROM dbo.Customers AS c
INNER JOIN dbo.Orders AS o ON o.CustomerID = c.CustomerID
ORDER BY o.OrderDate;
GO

-- ============================================
-- Query 3: Detailed Customer Purchase Report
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
-- Query 4: Product Count by Category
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
-- Query 5: Customer Revenue Analysis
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
-- Query 6: Order Age Analysis
-- Number of days since each order, calculated at run time.
-- ============================================
SELECT OrderID, OrderDate, DATEDIFF(DAY, OrderDate, GETDATE()) AS DaysSinceOrder
FROM dbo.Orders
ORDER BY OrderID;
GO
