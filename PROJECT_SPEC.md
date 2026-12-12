# NovaStore – Project Specification

> E-Commerce Database Management System built on Microsoft SQL Server (T-SQL).
> This file is the single source of truth for the project. Any deviation from it requires explicit approval from the project owner.

| Item | Value |
|---|---|
| Project | NovaStore |
| Subtitle | E-Commerce Database Management System |
| Author | Öykü Naz Balseven |
| Database | `NovaStoreDB` |
| Platform | Microsoft SQL Server / T-SQL |
| Spec version | 1.0 (2026-12-13) |
| Status | Phases 0–8 complete; published to GitHub |

---

## 1. Project Overview

NovaStore is a relational database system that lets an e-commerce company manage its categories, products, stock, customers, orders and order lines. The project is **database-only**: no frontend, backend API or mobile application is in scope.

The deliverable is a fully working `NovaStoreDB` database with realistic sample data, analytical T-SQL queries, a reporting view, a backup procedure, an ER diagram, a Word report and a GitHub-ready repository.

## 2. Project Objectives

1. Design a normalized relational schema with five tables.
2. Enforce integrity with PRIMARY KEY, FOREIGN KEY, UNIQUE, DEFAULT and CHECK constraints.
3. Load realistic, internally consistent, fictional sample data.
4. Answer business questions with T-SQL (stock, customer spending, order reports).
5. Encapsulate a recurring report in a view (`vw_SiparisOzet`).
6. Plan and, where possible, execute and verify a database backup.
7. Prove correctness with schema, data, constraint and query tests that were actually executed.
8. Produce professional documentation: README, design notes, test results, Word report, ER diagram.

## 3. Technology Stack

| Area | Technology | Notes |
|---|---|---|
| RDBMS | Microsoft SQL Server (2022, Developer edition) | Mandatory. MySQL, PostgreSQL, SQLite are **not allowed**. |
| Language | Transact-SQL | Use `IDENTITY`, `GETDATE()`, `DATEDIFF()`, `CREATE VIEW`, `BACKUP DATABASE`. |
| Client | VS Code + *SQL Server (mssql)* extension, `sqlcmd` (go-sqlcmd); SSMS if a Windows machine is used | Any SQL Server-compatible client. |
| Container runtime | Docker Desktop for Mac (Apple Silicon, Rosetta emulation enabled) | See Section 4. |
| Version control | Git + GitHub | No push without owner approval. |
| Documentation | Markdown, Microsoft Word (.docx) | |
| Diagram | ERD, Crow's Foot notation, PNG export | |

**Language rules:** all code, identifiers, SQL comments and technical documentation are in English. Communication with the project owner is in Turkish.

## 4. Environment Requirements

### 4.1 Detected host (2026-12-13)

| Check | Result |
|---|---|
| CPU | Apple M2 (`arm64`) |
| OS | macOS 27.0.1 |
| Docker / Colima / Podman / OrbStack | Not installed |
| `sqlcmd` | Not installed |
| Azure Data Studio | Not installed (product retired by Microsoft; not planned) |
| VS Code | Installed |
| Microsoft Word | Installed |

### 4.2 Constraints

- SQL Server does **not** run natively on macOS.
- Official SQL Server Linux container images are `linux/amd64` only. On Apple Silicon they run under x86-64 emulation (Rosetta in Docker Desktop). This is a development setup, not a production-supported configuration.
- Azure SQL Edge (former ARM option) is retired and must not be used.
- The database technology must not be changed to make macOS development easier.

### 4.3 Options

| Option | Description | Verdict |
|---|---|---|
| **A. Docker Desktop + SQL Server 2022 Linux container (Rosetta)** | `mcr.microsoft.com/mssql/server:2022-latest`, Developer edition, port 1433, named volume for data | **Recommended primary option** |
| B. Windows PC / Windows VM (Parallels, Windows 11 ARM) with SQL Server Developer + SSMS | Full SSMS, native `C:\Yedek\` path, Database Diagrams feature | Recommended for screenshots of SSMS and the Windows backup path, if available |
| C. Remote SQL Server (e.g. Azure SQL Database / Azure VM) | Works from any OS | Fallback only; Azure SQL Database does not support `BACKUP DATABASE TO DISK` |

### 4.4 Minimum requirements for Option A

- Docker Desktop for Mac (Apple Silicon build), "Use Rosetta for x86_64/amd64 emulation" enabled.
- ≥ 4 GB RAM allocated to Docker (SQL Server minimum 2 GB).
- `go-sqlcmd` (Homebrew) and/or VS Code `mssql` extension.
- `SA` password stored only in a local, git-ignored `.env` file; never committed.
- A Docker volume for `/var/opt/mssql` so data survives container restarts.
- Version verified with `SELECT @@VERSION;`.

## 5. Functional Requirements

| ID | Requirement | Type |
|---|---|---|
| FR-01 | Create database `NovaStoreDB` (exact name) | Mandatory |
| FR-02 | Create 5 tables in order: Categories, Customers, Products, Orders, OrderDetails | Mandatory |
| FR-03 | Define PK, FK, UNIQUE, DEFAULT constraints as specified | Mandatory |
| FR-04 | Add CHECK constraints: Price ≥ 0, Stock ≥ 0, Quantity > 0 | Recommended (in scope) |
| FR-05 | Insert sample data (Section 9) | Mandatory |
| FR-06 | `TotalAmount` = SUM(Price × Quantity) per order | Mandatory |
| FR-07 | Six mandatory queries (Section 10) | Mandatory |
| FR-08 | View `vw_SiparisOzet` + `SELECT * FROM vw_SiparisOzet;` test | Mandatory |
| FR-09 | `BACKUP DATABASE NovaStoreDB TO DISK = 'C:\Yedek\NovaStoreDB.bak';` in the final SQL file | Mandatory |
| FR-10 | Environment-appropriate backup + `RESTORE VERIFYONLY` | Recommended |
| FR-11 | Additional analytics (Section 11), kept separate | Optional (portfolio) |
| FR-12 | Validation tests (Section 14) | Mandatory |
| FR-13 | ER diagram PNG | Mandatory |
| FR-14 | Word report | Mandatory |
| FR-15 | Single combined delivery SQL file | Mandatory |
| FR-16 | README for GitHub | Mandatory |
| FR-17 | Re-runnable scripts that never drop or wipe existing data | Mandatory |

## 6. Database Schema

Table and mandatory column names must not change. No new columns or tables without owner approval.

### 6.1 Categories

| Column | Type | Constraints |
|---|---|---|
| CategoryID | INT | PRIMARY KEY, IDENTITY(1,1) |
| CategoryName | VARCHAR(50) | NOT NULL |

### 6.2 Customers

| Column | Type | Constraints |
|---|---|---|
| CustomerID | INT | PRIMARY KEY, IDENTITY(1,1) |
| FullName | VARCHAR(50) | — |
| City | VARCHAR(20) | — |
| Email | VARCHAR(100) | UNIQUE |

### 6.3 Products

| Column | Type | Constraints |
|---|---|---|
| ProductID | INT | PRIMARY KEY, IDENTITY(1,1) |
| ProductName | VARCHAR(100) | NOT NULL |
| Price | DECIMAL(10,2) | CHECK (Price >= 0) |
| Stock | INT | DEFAULT 0, CHECK (Stock >= 0) |
| CategoryID | INT | FOREIGN KEY → Categories(CategoryID) |

### 6.4 Orders

| Column | Type | Constraints |
|---|---|---|
| OrderID | INT | PRIMARY KEY, IDENTITY(1,1) |
| CustomerID | INT | FOREIGN KEY → Customers(CustomerID) |
| OrderDate | DATETIME | DEFAULT GETDATE() |
| TotalAmount | DECIMAL(10,2) | Must equal SUM(Price × Quantity) of its lines (data-level rule) |

### 6.5 OrderDetails

| Column | Type | Constraints |
|---|---|---|
| DetailID | INT | PRIMARY KEY, IDENTITY(1,1) |
| OrderID | INT | FOREIGN KEY → Orders(OrderID) |
| ProductID | INT | FOREIGN KEY → Products(ProductID) |
| Quantity | INT | CHECK (Quantity > 0) |

### 6.6 Naming convention for constraints

Constraints are named explicitly so tests and error messages are readable:
`PK_<Table>`, `FK_<Child>_<Parent>`, `UQ_<Table>_<Column>`, `DF_<Table>_<Column>`, `CK_<Table>_<Column>`.

### 6.7 Known schema limitations (documented, not changed)

1. **No historical unit price.** OrderDetails has no `UnitPrice`. Line value is computed from the *current* `Products.Price`. If a price changes, recomputed totals will no longer match stored `TotalAmount`. A `UnitPrice` column would fix this (needs approval).
2. **Stored `TotalAmount` is derived data.** It can drift from its lines; consistency is enforced by the load script and verified by tests, not by the schema (no trigger/computed column without approval).
3. **No stock reservation.** Inserting an order line does not decrement `Products.Stock`. Sample stock is treated as *current* stock after past sales.
4. Nullable columns: `FullName`, `City`, `Email`, `Price`, FK columns, `Quantity`, `TotalAmount` are nullable per the original spec. `UNIQUE` on Email allows only one NULL.
5. `VARCHAR` (non-Unicode): Turkish characters (ı, ş, ğ, ö, ç, ü) are avoided in sample data (e.g. "Yilmaz", "Tekirdag").
6. `City VARCHAR(20)` limits city names to 20 characters.
7. No order status, address, payment or soft-delete fields (out of scope).

## 7. Table Relationships

| Parent | Child | Cardinality | FK |
|---|---|---|---|
| Categories | Products | 1 : N | Products.CategoryID |
| Customers | Orders | 1 : N | Orders.CustomerID |
| Orders | OrderDetails | 1 : N | OrderDetails.OrderID |
| Products | OrderDetails | 1 : N | OrderDetails.ProductID |

**Orders ↔ Products is Many-to-Many**, resolved by the junction table `OrderDetails`. Without it, an order could hold only one product, or product columns would repeat inside Orders (violates 1NF).

**Normalization (to be documented in `docs/DATABASE_DESIGN.md`):**
- 1NF: atomic columns, no repeating groups (order lines in their own table).
- 2NF: single-column surrogate keys, so no partial dependencies.
- 3NF: category name lives only in Categories, customer data only in Customers.
- Deliberate exception: `Orders.TotalAmount` is a stored derived value (required by the spec).

**FK delete behavior:** default `NO ACTION` (no cascade) to protect historical data.

## 8. Data Integrity Rules

| Rule | Mechanism |
|---|---|
| Unique row identity | PRIMARY KEY + IDENTITY |
| Valid category for product | FK_Products_Categories |
| Valid customer for order | FK_Orders_Customers |
| Valid order / product for line | FK_OrderDetails_Orders, FK_OrderDetails_Products |
| No duplicate email | UQ_Customers_Email |
| Default stock 0 | DF_Products_Stock |
| Default order date = now | DF_Orders_OrderDate |
| Non-negative price | CK_Products_Price |
| Non-negative stock | CK_Products_Stock |
| Positive quantity | CK_OrderDetails_Quantity |
| Total consistency | `TotalAmount` computed with an `UPDATE … FROM (SELECT SUM(p.Price*od.Quantity) …)` after loading lines; verified by test |

**Safe re-run rules:**
- No `DROP DATABASE`, no `TRUNCATE`, no unconditional `DELETE`.
- `IF DB_ID('NovaStoreDB') IS NULL CREATE DATABASE …`
- `IF OBJECT_ID('dbo.<Table>','U') IS NULL CREATE TABLE …`
- Sample data inserted only when the target table is empty (`IF NOT EXISTS (SELECT 1 FROM …)`), inside a transaction with `SET XACT_ABORT ON`.
- View created with `CREATE OR ALTER VIEW` (SQL Server 2016 SP1+), in its own batch (`GO`).
- FK IDs resolved by name lookups (not hard-coded IDs) where practical.

## 9. Sample Data Strategy

All people and emails are fictional (`@example.com`).

| Table | Count | Rules |
|---|---|---|
| Categories | 5 | Electronics, Clothing, Books, Cosmetics, Home & Living |
| Products | 20 (4 per category) | Product list from requirements; prices from ~₺89 to ~₺3,500; mix of Stock < 20, Stock > 20, at least one Stock = 0 |
| Customers | 6 | Ahmet Yilmaz (Istanbul), Elif Kaya (Ankara), Mehmet Demir (Izmir), Zeynep Celik (Bursa), Deniz Arslan (Tekirdag), Selin Aydin (Antalya) |
| Orders | 15 | Spread over several months of 2026; some customers with multiple orders; **at least one customer with no orders** (planned: Selin Aydin); Ahmet Yilmaz has ≥ 2 orders |
| OrderDetails | ~25–30 | Mix of single-line and multi-line orders; Quantity > 0 |

Products:
- Electronics: Wireless Headphones, Mechanical Keyboard, Bluetooth Speaker, Portable Power Bank
- Clothing: Cotton T-Shirt, Denim Jacket, Running Shoes, Classic Hoodie
- Books: Clean Code, Database System Concepts, Atomic Habits, Introduction to Algorithms
- Cosmetics: Facial Cleanser, Moisturizing Cream, Sunscreen SPF 50, Vitamin C Serum
- Home & Living: Desk Lamp, Coffee Mug Set, Decorative Vase, Storage Organizer

Loading order: Categories → Customers → Products → Orders (TotalAmount = 0 or NULL) → OrderDetails → `UPDATE Orders SET TotalAmount = computed sum`.

Currency is not stored; documentation assumes TRY.

## 10. Mandatory SQL Queries

Each query has an English header comment stating its purpose.

| # | Title | Output columns | Required constructs | Notes |
|---|---|---|---|---|
| 1 | Low Stock Products | ProductName, Stock | SELECT, WHERE Stock < 20, ORDER BY Stock DESC | Includes the zero-stock product |
| 2 | Customer Order Report | FullName, City, OrderDate, TotalAmount | INNER JOIN Customers–Orders | Customers without orders are excluded by design |
| 3 | Detailed Customer Purchase Report | ProductName, Price, CategoryName | 5-table INNER JOIN chain, WHERE FullName = 'Ahmet Yilmaz' | Must return rows |
| 4 | Product Count by Category | CategoryName, ProductCount | Categories LEFT JOIN Products, GROUP BY, COUNT(p.ProductID) | Empty category shows 0 |
| 5 | Customer Revenue Analysis | CustomerID, FullName, TotalRevenue | SUM, GROUP BY, ORDER BY DESC | Join only Customers–Orders (not OrderDetails) to avoid double counting; LEFT JOIN + `ISNULL(SUM(...),0)` so customers without orders show 0 |
| 6 | Order Age Analysis | OrderID, OrderDate, DaysSinceOrder | `DATEDIFF(DAY, OrderDate, GETDATE())` | Dynamic, depends on run date |

## 11. Additional SQL Analytics

Kept in `sql/07_additional_analysis.sql` and a separate section of the delivery file (after the mandatory part).

| Analysis | Approach |
|---|---|
| Monthly Revenue | `YEAR(OrderDate)`, `MONTH(OrderDate)`, SUM(TotalAmount), GROUP BY |
| Top 5 Selling Products | TOP 5, SUM(Quantity), JOIN Products, GROUP BY, ORDER BY |
| Best Performing Categories | SUM(Price × Quantity) by category, ORDER BY DESC |
| Average Order Value | AVG(TotalAmount) (also SUM/COUNT cross-check) |
| Customers Without Orders | LEFT JOIN … WHERE o.OrderID IS NULL, or NOT EXISTS |
| Inventory Value | Price × Stock per product, plus total |
| Above Average Spending Customers | CTE of per-customer revenue, compared to AVG |
| City-Based Revenue | COUNT(OrderID), SUM(TotalAmount) grouped by City |

Note: revenue by line uses current price (limitation 6.7-1).

## 12. Database View

- Name: `vw_SiparisOzet`
- Columns: `CustomerName` (alias of FullName), `OrderDate`, `ProductName`, `Quantity`
- Joins: Customers → Orders → OrderDetails → Products (INNER JOIN)
- Grain: one row per order line
- Created with `CREATE OR ALTER VIEW` in its own batch, surrounded by `GO`
- No `ORDER BY` inside the view (not allowed without TOP); sort in the calling query.
- Test: `SELECT * FROM vw_SiparisOzet;` row count must equal `SELECT COUNT(*) FROM OrderDetails;`
- Documentation: why a view (reuse, simplicity, security/abstraction, consistency) vs. a normal SELECT (a view is a stored, named query object; it stores no data itself).

## 13. Backup Strategy

1. **Mandatory command (kept verbatim in the delivery file):**
   ```sql
   BACKUP DATABASE NovaStoreDB
   TO DISK = 'C:\Yedek\NovaStoreDB.bak';
   ```
   The path belongs to the machine running SQL Server. On Windows, `C:\Yedek\` must exist and be writable by the service account. On SQL Server for Linux, `C:\` is mapped to `/`, so the same command writes to `/Yedek/NovaStoreDB.bak` once that folder exists and is owned by the `mssql` user (verified in this project's container on 2026-12-13).
2. **Development alternative (Linux container):** documented separately, e.g.
   ```sql
   BACKUP DATABASE NovaStoreDB
   TO DISK = '/var/opt/mssql/backup/NovaStoreDB.bak'
   WITH INIT, CHECKSUM, NAME = 'NovaStoreDB Full Backup';
   RESTORE VERIFYONLY FROM DISK = '/var/opt/mssql/backup/NovaStoreDB.bak' WITH CHECKSUM;
   ```
   The `.bak` can be copied to the Mac with `docker cp`; `.bak` files are git-ignored.
3. A backup is reported as successful **only** if it was executed and `RESTORE VERIFYONLY` passed. Screenshot `15-database-backup.png` is produced only in that case.
4. Restore and scheduling (SQL Agent jobs) are described, not implemented.

## 14. Testing Strategy

All tests live in `sql/08_validation_tests.sql`. Results are recorded in `docs/TEST_RESULTS.md` with the actual output, date and SQL Server version. **A test is marked PASS only after it actually ran.**

### 14.1 Schema validation
Queries against `sys.tables`, `sys.key_constraints`, `sys.foreign_keys`, `sys.identity_columns`, `sys.default_constraints`, `sys.check_constraints`, `INFORMATION_SCHEMA.COLUMNS`:
- 5 tables exist; 5 PKs; 4 FKs; 5 IDENTITY columns; 1 UNIQUE; 2 DEFAULTs; 3 CHECKs; data types match Section 6.

### 14.2 Data validation
- Counts: 5 categories, 20 products, 6 customers, 15 orders, expected number of order lines.
- Orphan check: lines without a valid order/product → 0 rows.
- Total check: orders where `TotalAmount <> SUM(Price × Quantity)` → 0 rows.
- Orders without lines → 0 rows.
- Negative stock → 0; negative price → 0.

### 14.3 Constraint tests (non-destructive)
Each runs inside `BEGIN TRANSACTION … ROLLBACK` with `BEGIN TRY / CATCH`, printing the expected error:

| Test | Expected error |
|---|---|
| Duplicate email | 2627 (UNIQUE) |
| Product with non-existent category | 547 (FK) |
| Order for non-existent customer | 547 (FK) |
| Line with non-existent product | 547 (FK) |
| Negative stock | 547 (CHECK) |
| Negative price | 547 (CHECK) |
| Quantity 0 or negative | 547 (CHECK) |

Row counts are compared before and after to prove the demo data is unchanged. IDENTITY values consumed by rolled-back inserts are noted as expected behavior.

### 14.4 Query tests
- All 6 queries run without error and return the expected columns.
- Q1 sort order, Q3 non-empty, Q4 includes zero for empty category (tested inside a rolled-back transaction), Q5 total = SUM of all TotalAmount and no duplicates per customer, Q6 non-negative days.
- View row count = OrderDetails row count.

## 15. ER Diagram Requirements

- All 5 tables with column names, data types, PK and FK markers.
- Relationships with Crow's Foot cardinality (one / many).
- No overlapping lines or boxes; readable in a single image.
- High-resolution PNG: `diagrams/OykunazBalseven_NovaStore_Proje.png`, copied to `delivery/`.
- If a real SQL Server diagram is available (SSMS Database Diagrams on Windows), prefer it and label it as such. A manually drawn diagram (e.g. dbdiagram.io / draw.io / Mermaid render) is labeled "manually created ERD", never presented as an SSMS screenshot.
- Relationships screenshot `14-database-relationships.png` may come from `sys.foreign_keys` query output if SSMS diagrams are not available.

## 16. Screenshot Requirements

Saved in `screenshots/`. Each shows the SQL and its result together where possible. Only real outputs from executed queries.

| File | Content |
|---|---|
| 01-database-created.png | `SELECT name, create_date FROM sys.databases WHERE name='NovaStoreDB'` |
| 02-categories-table.png | `SELECT * FROM Categories` |
| 03-products-table.png | `SELECT * FROM Products` |
| 04-customers-table.png | `SELECT * FROM Customers` |
| 05-orders-table.png | `SELECT * FROM Orders` |
| 06-order-details-table.png | `SELECT * FROM OrderDetails` |
| 07-low-stock-products.png | Query 1 |
| 08-customer-order-report.png | Query 2 |
| 09-customer-purchase-report.png | Query 3 |
| 10-product-count-by-category.png | Query 4 |
| 11-customer-revenue-analysis.png | Query 5 |
| 12-order-age-analysis.png | Query 6 |
| 13-order-summary-view.png | `SELECT * FROM vw_SiparisOzet` |
| 14-database-relationships.png | Diagram or FK metadata query |
| 15-database-backup.png | Only if a real backup + VERIFYONLY succeeded |

If screenshots cannot be captured automatically, the owner receives step-by-step instructions (which query, which window).

## 17. Word Report Requirements

File: `delivery/OykunazBalseven_NovaStore_Proje.docx`. Professional, plain, consistent, not unnecessarily long.

- **Cover page:** NovaStore; E-Commerce Database Management System; Prepared by Öykü Naz Balseven; Technologies: Microsoft SQL Server and T-SQL; Completion Date.
1. Introduction
2. Database Architecture
3. Table Design
4. Entity Relationship Diagram
5. Database Implementation (CREATE DATABASE / TABLE, constraints)
6. Sample Data (INSERT statements, counts, sample outputs)
7. SQL Queries and Analysis — per query: Title, Objective, SQL Code (monospace code box), Actual Result Screenshot, Result Explanation
8. Database View
9. Database Backup
10. Additional Analysis
11. Testing and Validation
12. Conclusion

The report is not declared complete until real screenshots are inserted.

## 18. Project Folder Structure

```text
NovaStore/
├── sql/
│   ├── 01_create_database.sql
│   ├── 02_create_tables.sql
│   ├── 03_insert_sample_data.sql
│   ├── 04_mandatory_queries.sql
│   ├── 05_create_view.sql
│   ├── 06_backup_database.sql
│   ├── 07_additional_analysis.sql
│   └── 08_validation_tests.sql
├── screenshots/
├── diagrams/
│   └── OykunazBalseven_NovaStore_Proje.png
├── docs/
│   ├── DATABASE_DESIGN.md
│   └── TEST_RESULTS.md
├── delivery/
│   ├── OykunazBalseven_NovaStore_Proje.sql
│   ├── OykunazBalseven_NovaStore_Proje.docx
│   └── OykunazBalseven_NovaStore_Proje.png
├── PROJECT_SPEC.md
├── README.md
└── .gitignore
```

`.gitignore` covers: `.env`, `*.bak`, `*.trn`, `.DS_Store`, `~$*.docx`, local connection files.

Delivery SQL file order: 1) Database Creation, 2) Table Creation, 3) Constraints and Relationships, 4) Sample Data Insertion, 5–10) Queries 1–6, 11) View Creation, 12) View Testing, 13) Database Backup; then (optional) Additional Analytics section.

## 19. Development Roadmap

| Phase | Scope | Exit criteria |
|---|---|---|
| 0 – Planning | This spec | Owner approval |
| 1 – Environment | Install Docker Desktop + sqlcmd/VS Code mssql, run SQL Server 2022 container, connect, `SELECT @@VERSION` | Working connection, version recorded |
| 2 – Schema | `01`, `02` scripts | Schema tests pass |
| 3 – Sample data | `03` script, total computation | Data tests pass |
| 4 – Queries | `04`, `07` scripts | All queries run, results verified |
| 5 – View & backup | `05`, `06` scripts | View test passes; dev backup + VERIFYONLY (if possible) |
| 6 – Testing & ERD | `08` script, `TEST_RESULTS.md`, ERD PNG | All tests executed and recorded |
| 7 – Screenshots & docs | Screenshots, Word report, README, DATABASE_DESIGN.md | Real outputs inserted |
| 8 – Delivery | Combined SQL, docx, PNG in `delivery/`; Git repo ready | Checklist complete; push only after approval |

Each phase ends with a Turkish summary listing completed and open items.

## 20. Delivery Checklist

- [x] `delivery/OykunazBalseven_NovaStore_Proje.sql` – runs end-to-end on a clean server and safely re-runs
- [x] `delivery/OykunazBalseven_NovaStore_Proje.docx` – all 12 sections + cover, real screenshots
- [x] `delivery/OykunazBalseven_NovaStore_Proje.png` – ERD, high resolution
- [x] `sql/01`–`08` modular scripts
- [x] `screenshots/01`–`14` (+ `15` if backup executed)
- [x] `docs/DATABASE_DESIGN.md`, `docs/TEST_RESULTS.md`
- [x] `README.md` with all required sections, ERD and screenshots embedded
- [x] `.gitignore`; no passwords or connection strings in the repo
- [x] Git history clean (local commit on `main`)
- [x] Pushed to GitHub (https://github.com/oykunazbalseven52-web/NovaStore) with owner approval

## 21. Definition of Done

- [x] Microsoft SQL Server environment is running
- [x] `NovaStoreDB` created
- [x] Five mandatory tables created
- [x] PK and FK relationships correct
- [x] Sample data fully inserted
- [x] Order totals consistent
- [x] Six mandatory queries run correctly
- [x] `vw_SiparisOzet` created and tested
- [x] `BACKUP DATABASE` command prepared
- [x] Data integrity tests executed
- [x] ER diagram prepared
- [x] Real SQL screenshots captured
- [x] Word report completed (page layout to be checked by the owner in Word)
- [x] Single combined SQL file prepared
- [x] README completed
- [x] Three core delivery files ready
