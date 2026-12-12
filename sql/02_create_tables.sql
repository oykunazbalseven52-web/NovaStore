-- ============================================
-- 02: Table Creation, Constraints and Relationships
-- Order follows foreign key dependencies:
-- Categories -> Customers -> Products -> Orders -> OrderDetails
-- Each object is created only if missing (safe to re-run).
-- ============================================
USE NovaStoreDB;
GO

-- --------------------------------------------
-- Table Creation
-- --------------------------------------------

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

-- --------------------------------------------
-- Constraints and Relationships
-- --------------------------------------------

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
