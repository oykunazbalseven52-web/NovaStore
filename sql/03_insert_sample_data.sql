-- ============================================
-- 03: Sample Data Insertion
-- Loads fictional demo data. Each table is filled only when it is empty,
-- so re-running the script never duplicates or deletes data.
-- Foreign keys are resolved by name/email lookups, not hard-coded IDs.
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
