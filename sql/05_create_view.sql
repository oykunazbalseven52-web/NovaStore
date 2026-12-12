-- ============================================
-- 05: View Creation
-- vw_SiparisOzet (order summary): one row per order line with the
-- customer name, order date, product name and quantity.
-- CREATE OR ALTER keeps the script safe to re-run.
-- CREATE VIEW must be the first statement in its batch, so GO is used.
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
-- View Testing
-- ============================================
SELECT * FROM vw_SiparisOzet;
GO
