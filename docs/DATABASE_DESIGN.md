# NovaStore Database Design

## Architecture

NovaStore is a database-only e-commerce project implemented in `NovaStoreDB`, using Microsoft SQL Server 2022 Developer Edition and T-SQL. Five `dbo` tables separate category and customer master data, products and current stock, order headers, and order lines. There is no application frontend or API. The recorded development environment runs SQL Server for Linux in Docker through Colima and Rosetta on an Apple M2 Mac.

## Table Definitions

The definitions below follow `sql/02_create_tables.sql`. All primary keys are `INT IDENTITY(1,1) NOT NULL`. Other nullability is explicit; DEFAULT and CHECK constraints do not make a column mandatory.

### Categories

| Column | Type | Nullability | Constraints / properties |
|---|---|---|---|
| CategoryID | INT | NOT NULL | IDENTITY(1,1); `PK_Categories` PRIMARY KEY |
| CategoryName | VARCHAR(50) | NOT NULL | Required category name |

### Customers

| Column | Type | Nullability | Constraints / properties |
|---|---|---|---|
| CustomerID | INT | NOT NULL | IDENTITY(1,1); `PK_Customers` PRIMARY KEY |
| FullName | VARCHAR(50) | NULL | — |
| City | VARCHAR(20) | NULL | — |
| Email | VARCHAR(100) | NULL | `UQ_Customers_Email` UNIQUE |

### Products

| Column | Type | Nullability | Constraints / properties |
|---|---|---|---|
| ProductID | INT | NOT NULL | IDENTITY(1,1); `PK_Products` PRIMARY KEY |
| ProductName | VARCHAR(100) | NOT NULL | Required product name |
| Price | DECIMAL(10,2) | NULL | `CK_Products_Price` CHECK (Price >= 0) |
| Stock | INT | NULL | `DF_Products_Stock` DEFAULT 0; `CK_Products_Stock` CHECK (Stock >= 0) |
| CategoryID | INT | NULL | `FK_Products_Categories` REFERENCES dbo.Categories(CategoryID) |

### Orders

| Column | Type | Nullability | Constraints / properties |
|---|---|---|---|
| OrderID | INT | NOT NULL | IDENTITY(1,1); `PK_Orders` PRIMARY KEY |
| CustomerID | INT | NULL | `FK_Orders_Customers` REFERENCES dbo.Customers(CustomerID) |
| OrderDate | DATETIME | NULL | `DF_Orders_OrderDate` DEFAULT GETDATE() |
| TotalAmount | DECIMAL(10,2) | NULL | Derived total maintained by the sample loader; no schema constraint enforces its formula |

### OrderDetails

| Column | Type | Nullability | Constraints / properties |
|---|---|---|---|
| DetailID | INT | NOT NULL | IDENTITY(1,1); `PK_OrderDetails` PRIMARY KEY |
| OrderID | INT | NULL | `FK_OrderDetails_Orders` REFERENCES dbo.Orders(OrderID) |
| ProductID | INT | NULL | `FK_OrderDetails_Products` REFERENCES dbo.Products(ProductID) |
| Quantity | INT | NULL | `CK_OrderDetails_Quantity` CHECK (Quantity > 0) |

## Relationships and Cardinality

| Parent | Child foreign key | Logical relationship |
|---|---|---|
| Categories.CategoryID | Products.CategoryID | One category to many products |
| Customers.CustomerID | Orders.CustomerID | One customer to many orders |
| Orders.OrderID | OrderDetails.OrderID | One order to many lines |
| Products.ProductID | OrderDetails.ProductID | One product to many lines |

A parent can have zero or many children. Because every foreign key column is nullable, the schema permits a child with no referenced parent; a non-NULL foreign key must identify exactly one existing parent. All four foreign keys use the default `NO ACTION` behavior, with no cascading deletion.

`OrderDetails` resolves the many-to-many relationship between Orders and Products: an order can contain several products, and a product can occur in several orders. Each line records its quantity. Without this junction table, repeated product columns or repeating groups would be needed in Orders, or each order would be limited to one product.

## Normalization

- **1NF:** columns contain atomic values; products within an order are represented by separate order-line rows rather than repeating groups.
- **2NF:** each table uses a single-column surrogate primary key, avoiding partial dependencies on a composite primary key.
- **3NF:** category names are held in Categories, customer attributes in Customers, and product attributes in Products rather than duplicated in order headers or lines.

`Orders.TotalAmount` is a deliberate stored derived value required by the specification. After inserting lines, the loader calculates `SUM(Products.Price * OrderDetails.Quantity)` for each order and updates its header. This introduces redundant data: tests verify consistency, but no trigger or computed column maintains it automatically.

## Integrity Rules

Primary keys enforce unique row identity, while IDENTITY generates identifiers. Foreign keys reject invalid non-NULL references. `UQ_Customers_Email` rejects duplicate emails and permits only one NULL. The two DEFAULT constraints supply stock zero and the current order date when those columns are omitted. The three CHECK constraints reject negative prices, negative stock, and zero or negative quantities; the columns remain nullable.

The sample loader uses a transaction with `SET XACT_ABORT ON`, resolves identifiers through category names, product names and customer emails, and checks that order headers and lines resolve successfully. Validation checks row counts, orphan records, orders without lines, total consistency, defaults, rejected invalid data, query outputs, and the view. The recorded final result is 48/48 PASS; see [Test Results](TEST_RESULTS.md).

## Reporting View

`dbo.vw_SiparisOzet` joins Customers → Orders → OrderDetails → Products with INNER JOINs. It exposes `CustomerName` (FullName), `OrderDate`, `ProductName`, and `Quantity`, at one row per order line. The recorded sample result has 27 rows, matching OrderDetails.

A plain SELECT is a query executed directly. A view is a stored, named query object that can be reused by calling SELECT against it; this view stores no data itself. It simplifies recurring reports, centralizes join logic and provides an abstraction over the underlying tables. It contains no ORDER BY; callers choose their ordering. `CREATE OR ALTER VIEW` is isolated in its own `GO` batch.

## Backup Design

`sql/06_backup_database.sql` runs the required full backup and verifies it:

```sql
BACKUP DATABASE NovaStoreDB
TO DISK = 'C:\Yedek\NovaStoreDB.bak';
GO
RESTORE VERIFYONLY
FROM DISK = 'C:\Yedek\NovaStoreDB.bak';
GO
```

The path belongs to the SQL Server host. On Windows, `C:\Yedek` must exist and be writable by the SQL Server service account. SQL Server on Linux maps `C:\` to `/`; the project created `/Yedek` inside the container and assigned ownership to `mssql`. The same command therefore writes `/Yedek/NovaStoreDB.bak`.

The recorded backup processed 618 pages (4.90 MB), and RESTORE VERIFYONLY reported that the backup set on file 1 was valid. Verification checks completeness and readability without restoring the database. The script also queries backup history in `msdb`. There is no `WITH INIT`, so re-runs append backup sets; the screenshot capture appended a second set. `/Yedek` is in the container layer, outside the named volume mounted at `/var/opt/mssql`, and is lost when the container is recreated. Copy the backup out for retention. The specification also documents `/var/opt/mssql/backup` as an alternative within the persistent volume. Restore execution and scheduled backup jobs are not implemented.

## Safe Re-run Design

- Database creation uses `IF DB_ID(...) IS NULL`; tables and named constraints use object-existence guards.
- Sample categories, customers and products are inserted only if their tables are empty. Orders and lines are loaded together only if Orders is empty; this is a guarded demo loader, not a repair or migration mechanism.
- The loader never wipes existing data and performs its inserts and total calculation in a transaction.
- The view uses `CREATE OR ALTER`; reporting queries read existing data. Backup re-runs append sets.
- Constraint tests use TRY/CATCH and rollback guards. The recorded before/after count for Customers, Products, Orders and OrderDetails remains 68.

Scripts 01–03 and 05 were each run twice successfully, with the second run creating or inserting nothing. No database drop, truncation or unconditional deletion is used to reset project data.

## Known Limitations

- OrderDetails has no historical `UnitPrice`; line revenue uses the current Products.Price. Later price changes can invalidate comparisons with stored order totals.
- Stored TotalAmount can drift after changes to products or lines; consistency is checked rather than continuously enforced.
- Inserting order lines does not decrement or reserve stock. Sample stock represents current stock after past sales.
- Most non-key columns are nullable, including all foreign keys, Price, Stock, OrderDate, Quantity and TotalAmount. Missing relationships or values are therefore possible outside the validated sample.
- The project uses non-Unicode VARCHAR and avoids Turkish characters in sample data. City is limited to 20 characters.
- Order status, address, payment and soft-delete fields are outside scope. Currency is not stored; documentation assumes TRY.
- SQL Server runs through Rosetta emulation on Apple Silicon; this is a development setup, not a production-supported configuration.
- Rolled-back test inserts consume IDENTITY values. Gaps in subsequent identifiers are expected and do not imply missing committed records.
