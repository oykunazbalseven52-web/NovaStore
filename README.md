# NovaStore

## Project Overview

NovaStore is an e-commerce database management project built with Microsoft SQL Server and T-SQL. `NovaStoreDB` manages categories, products, current stock, customers, orders and order lines. Its scope is database implementation, reporting, validation and documentation.

## Project Objectives

- Design five normalized relational tables with named integrity constraints.
- Load consistent fictional sample data and calculate order totals.
- Provide six mandatory business queries, additional analytics and a reusable reporting view.
- Execute and verify a full backup and document actual validation results.
- Supply an ERD, SQL scripts, screenshots and project documentation.

## Technology Stack

| Area | Technology |
|---|---|
| Database | Microsoft SQL Server 2022 Developer Edition, Linux container |
| SQL | Transact-SQL |
| Recorded runtime | Apple M2 macOS; Lima 2.3.1, Colima 0.10.3, Rosetta; Docker CLI 29.10.2 |
| SQL execution | Container sqlcmd via `scripts/run_sql.sh`; Windows option: SSMS |
| Screenshot client | SQLPad in a local Docker container |
| ERD | Python and matplotlib, Crow's Foot notation |
| Documentation | Markdown and Word report delivery format |

The recorded server version is SQL Server 2022 RTM-CU28-GDR 16.0.4335.5.

## Database Schema

| Table | Primary key | Purpose |
|---|---|---|
| Categories | CategoryID | Product category names |
| Customers | CustomerID | Customer names, cities and unique emails |
| Products | ProductID | Product names, prices, current stock and category references |
| Orders | OrderID | Customer references, order dates and stored totals |
| OrderDetails | DetailID | Order/product references and quantities |

Categories → Products, Customers → Orders, Orders → OrderDetails and Products → OrderDetails are one-to-many relationships. OrderDetails resolves the Orders–Products many-to-many relationship. Foreign keys are nullable and use NO ACTION. See [Database Design](docs/DATABASE_DESIGN.md) for all columns, exact constraint names, normalization and integrity rules.

## Entity Relationship Diagram

This is a manually generated ERD from `scripts/generate_erd.py`, using the schema in `sql/02_create_tables.sql`. It uses Crow's Foot notation and is not an SSMS screenshot.

![NovaStore entity relationship diagram](diagrams/OykunazBalseven_NovaStore_Proje.png)

## Database Installation

### macOS Apple Silicon

The recorded setup uses Rosetta and installs Lima, Colima and the Docker CLI in `~/.local/bin` without Homebrew. Prepare those tools and Rosetta before starting the VM. The project VM uses 2 CPUs, 4 GB RAM and a 30 GB disk.

```bash
export PATH="$HOME/.local/bin:$PATH"
colima start --vm-type vz --vz-rosetta --cpu 2 --memory 4 --disk 30
```

Create a local, git-ignored `.env` containing only your own credentials. The password below is a placeholder:

```dotenv
MSSQL_SA_PASSWORD=<YourStrongPassword>
```

From the project directory, create the named data volume and SQL Server container:

```bash
docker volume create novastore_mssql
docker run -d --name novastore-sql \
  --platform linux/amd64 \
  --restart unless-stopped \
  -p 1433:1433 \
  --env-file .env \
  -e ACCEPT_EULA=Y -e MSSQL_PID=Developer \
  -v novastore_mssql:/var/opt/mssql \
  mcr.microsoft.com/mssql/server:2022-latest
```

The named volume persists SQL Server data at `/var/opt/mssql`. After reboot, restore the local PATH and run `colima start`. SQL Server is emulated through Rosetta on Apple Silicon. Verify the server with `SELECT @@VERSION;` in a connected SQL client.

### Windows and SSMS

Install SQL Server Developer Edition and SQL Server Management Studio, connect to the local SQL Server instance, and execute the numbered scripts in order. Create `C:\Yedek` and grant the SQL Server service account write access before executing the backup script. The shell helper is intended for the local Docker setup; SSMS can execute the T-SQL files directly.

## Running SQL Scripts

Run these files in order:

| Order | File | Purpose |
|---|---|---|
| 01 | `sql/01_create_database.sql` | Create NovaStoreDB if missing |
| 02 | `sql/02_create_tables.sql` | Create tables and named constraints |
| 03 | `sql/03_insert_sample_data.sql` | Load sample rows and calculate totals |
| 04 | `sql/04_mandatory_queries.sql` | Execute six required reports |
| 05 | `sql/05_create_view.sql` | Create or alter and query the view |
| 06 | `sql/06_backup_database.sql` | Back up, verify and show backup history |
| 07 | `sql/07_additional_analysis.sql` | Execute eight additional analyses |
| 08 | `sql/08_validation_tests.sql` | Run validation and show PASS/FAIL results |

Prepare the backup folder as described below before step 06. For each file, use the helper, for example:

```bash
scripts/run_sql.sh sql/01_create_database.sql
scripts/run_sql.sh sql/08_validation_tests.sql
```

`scripts/run_sql.sh` loads the local `.env` and calls sqlcmd inside `novastore-sql`, using `-b` for SQL errors. The single-file delivery entry point is `delivery/OykunazBalseven_NovaStore_Proje.sql`: the specified delivery sequence combines database creation, tables, constraints, sample data, mandatory queries, view creation/testing and backup, followed by additional analytics. Validation remains in script 08.

Creation uses existence guards, the sample loader skips populated targets, and the view uses CREATE OR ALTER. These scripts preserve existing data; they do not repair an arbitrary partially populated database.

## Sample Data

| Table | Recorded rows |
|---|---:|
| Categories | 5 |
| Products | 20 |
| Customers | 6 |
| Orders | 15 |
| OrderDetails | 27 |

The five categories are Electronics, Clothing, Books, Cosmetics, and Home & Living, with four products each. Fictional customers use `example.com` emails. Orders span June–December 2026; Selin Aydin intentionally has no orders. Ten products have stock below 20, including the zero-stock Decorative Vase. Recorded total revenue is 26,904.08 and average order value is 1,793.61. Currency is not stored; documentation assumes TRY.

## Mandatory Queries

| # | Query | Purpose |
|---|---|---|
| 1 | Low Stock Products | List Stock < 20, ordered by Stock DESC |
| 2 | Customer Order Report | Join customers and orders to show customer, city, date and total |
| 3 | Detailed Customer Purchase Report | Join all five tables for Ahmet Yilmaz's products, current prices and categories |
| 4 | Product Count by Category | LEFT JOIN and COUNT product IDs, retaining empty categories with zero |
| 5 | Customer Revenue Analysis | Sum order totals per customer without line duplication; retain zero-revenue customers |
| 6 | Order Age Analysis | Calculate DATEDIFF(DAY, OrderDate, GETDATE()) at execution time |

### Low Stock Products

![Low stock products](screenshots/07-low-stock-products.png)

### Customer Order Report

![Customer order report](screenshots/08-customer-order-report.png)

### Detailed Customer Purchase Report

![Customer purchase report](screenshots/09-customer-purchase-report.png)

### Product Count by Category

![Product count by category](screenshots/10-product-count-by-category.png)

### Customer Revenue Analysis

![Customer revenue analysis](screenshots/11-customer-revenue-analysis.png)

### Order Age Analysis

![Order age analysis](screenshots/12-order-age-analysis.png)

## Additional Analytics

`sql/07_additional_analysis.sql` contains monthly revenue, top five products by units sold, category revenue, average order value with a SUM/COUNT cross-check, customers without orders, inventory value, above-average spending customers, and city-based revenue. The spending comparison averages customers who have placed orders. Line-based revenue uses current product prices.

## Database Views

`dbo.vw_SiparisOzet` exposes CustomerName, OrderDate, ProductName and Quantity through four INNER JOINed tables, with one row per order line. The recorded result is 27 rows. A view is a reusable named query stored in the database; a plain SELECT is executed directly. This view stores no data and leaves sorting to its caller.

```sql
SELECT * FROM dbo.vw_SiparisOzet;
```

![Order summary view](screenshots/13-order-summary-view.png)

## Backup Instructions

Before script 06, prepare the backup directory in the Linux container:

```bash
docker exec -u root novastore-sql mkdir -p /Yedek
docker exec -u root novastore-sql chown mssql /Yedek
scripts/run_sql.sh sql/06_backup_database.sql
```

The script executes:

```sql
BACKUP DATABASE NovaStoreDB
TO DISK = 'C:\Yedek\NovaStoreDB.bak';
GO
RESTORE VERIFYONLY
FROM DISK = 'C:\Yedek\NovaStoreDB.bak';
GO
```

On Windows the directory is `C:\Yedek` on the server. SQL Server on Linux maps `C:\` to `/`, so this project writes `/Yedek/NovaStoreDB.bak`, in a folder owned by `mssql`. The recorded backup processed 618 pages (4.90 MB), and RESTORE VERIFYONLY reported a valid backup set. Verification does not restore the database.

There is no WITH INIT: subsequent runs append backup sets, including the second set created during screenshot capture. `/Yedek` is outside the persistent volume and is lost if the container is recreated. Copy the file to the host for retention:

```bash
docker cp novastore-sql:/Yedek/NovaStoreDB.bak ./NovaStoreDB.bak
```

Backup files are git-ignored. The specification documents `/var/opt/mssql/backup` as a persistent-volume alternative. Restore operations and scheduling are not implemented.

![Database backup and verification](screenshots/15-database-backup.png)

## Testing

The recorded final run on 2026-12-13 produced **48/48 PASS, 0 FAIL**. Coverage includes schema, sample data, constraint rejection and defaults, totals, mandatory query behavior and output columns, and the reporting view. See [Test Results](docs/TEST_RESULTS.md) for actual expected/actual values and server details.

Constraint tests roll back their changes. The checked demo row count remains 68 before and after those tests; rolled-back inserts still consume IDENTITY values. Scripts 01–03 and 05 were also verified by running each twice.

## Screenshots

All 15 files were captured from SQLPad, a web SQL client in a local Docker container connected to the same SQL Server, with the query and its real result in one view. SQLPad may omit trailing decimal zeros. The relationships capture shows foreign-key metadata.

1. [01-database-created.png](screenshots/01-database-created.png)
2. [02-categories-table.png](screenshots/02-categories-table.png)
3. [03-products-table.png](screenshots/03-products-table.png)
4. [04-customers-table.png](screenshots/04-customers-table.png)
5. [05-orders-table.png](screenshots/05-orders-table.png)
6. [06-order-details-table.png](screenshots/06-order-details-table.png)
7. [07-low-stock-products.png](screenshots/07-low-stock-products.png)
8. [08-customer-order-report.png](screenshots/08-customer-order-report.png)
9. [09-customer-purchase-report.png](screenshots/09-customer-purchase-report.png)
10. [10-product-count-by-category.png](screenshots/10-product-count-by-category.png)
11. [11-customer-revenue-analysis.png](screenshots/11-customer-revenue-analysis.png)
12. [12-order-age-analysis.png](screenshots/12-order-age-analysis.png)
13. [13-order-summary-view.png](screenshots/13-order-summary-view.png)
14. [14-database-relationships.png](screenshots/14-database-relationships.png)
15. [15-database-backup.png](screenshots/15-database-backup.png)

## Project Structure

The delivery directory follows the artifact names specified in PROJECT_SPEC.md.

```text
NovaStore/
├── PROJECT_SPEC.md
├── PROGRESS.md
├── README.md
├── .gitignore
├── sql/
│   ├── 01_create_database.sql
│   ├── 02_create_tables.sql
│   ├── 03_insert_sample_data.sql
│   ├── 04_mandatory_queries.sql
│   ├── 05_create_view.sql
│   ├── 06_backup_database.sql
│   ├── 07_additional_analysis.sql
│   └── 08_validation_tests.sql
├── scripts/
│   ├── run_sql.sh
│   └── generate_erd.py
├── docs/
│   ├── DATABASE_DESIGN.md
│   └── TEST_RESULTS.md
├── diagrams/
│   └── OykunazBalseven_NovaStore_Proje.png
├── screenshots/                 # 15 SQLPad captures listed above
└── delivery/
    ├── OykunazBalseven_NovaStore_Proje.sql
    ├── OykunazBalseven_NovaStore_Proje.docx
    └── OykunazBalseven_NovaStore_Proje.png
```

## Project Limitations

- No historical UnitPrice is stored in OrderDetails; recalculated line revenue uses current prices.
- Stored TotalAmount can drift; the loader calculates it and tests verify it, without automatic ongoing enforcement.
- Order insertion does not decrement or reserve stock.
- Nullable columns permit missing values and relationships; UNIQUE Email permits only one NULL.
- VARCHAR is non-Unicode; sample text avoids Turkish characters. City is limited to 20 characters.
- Currency, order status, addresses, payments and soft deletion are not modeled.
- Apple Silicon execution relies on Rosetta emulation and is a development setup.
- Rolled-back tests leave expected IDENTITY gaps.
- `/Yedek` is not persistent across container recreation; backup re-runs append sets.

## Author

Öykü Naz Balseven
