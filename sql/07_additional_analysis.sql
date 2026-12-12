-- ============================================
-- 07: Additional SQL Analytics (optional, portfolio)
-- Note: line revenue uses the current product price because
-- OrderDetails has no historical unit price (see DATABASE_DESIGN.md).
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
