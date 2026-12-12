# NovaStore – Test Results

| Item | Value |
|---|---|
| Run date | 2026-12-13 01:30 (EET) |
| Server | Microsoft SQL Server 2022 (RTM-CU28-GDR) 16.0.4335.5, Developer Edition (64-bit) on Linux, Docker container on macOS (Apple M2, Rosetta) |
| Script | `sql/08_validation_tests.sql` |
| Command | `scripts/run_sql.sh sql/08_validation_tests.sql` |
| Result | **48 tests, 48 PASS, 0 FAIL** |

All results below are copied from the actual script output. Constraint tests run inside transactions that are rolled back; test 31 confirms the demo data row count (68) is the same before and after. Rolled-back inserts still consume IDENTITY values, so later real inserts may skip ID numbers; this is expected SQL Server behaviour and does not change any data.

Note: the first run reported test 9 as FAIL (expected 19, actual 20). The cause was a duplicated row in the test's own column list, not a schema problem. The test list was corrected and the script re-run (40/40 PASS). After a code review, TRY/CATCH rollback guards, a Q1 sort-order check, a fixed Q3 row expectation and output-column checks for Q1–Q6 were added; the output below is from that final run (2026-12-13).

## Results

| ID | Category | Test | Expected | Actual | Result |
|---|---|---|---|---|---|
| 1 | Schema | Five tables exist | 5 | 5 | PASS |
| 2 | Schema | Primary keys | 5 | 5 | PASS |
| 3 | Schema | Foreign keys | 4 | 4 | PASS |
| 4 | Schema | FK targets correct | 4 | 4 | PASS |
| 5 | Schema | IDENTITY(1,1) columns | 5 | 5 | PASS |
| 6 | Schema | UNIQUE constraint on Customers.Email | 1 | 1 | PASS |
| 7 | Schema | DEFAULT constraints (Stock, OrderDate) | 2 | 2 | PASS |
| 8 | Schema | CHECK constraints | 3 | 3 | PASS |
| 9 | Schema | Column data types match spec | 19 | 19 | PASS |
| 10 | Data | Category count | 5 | 5 | PASS |
| 11 | Data | Product count | 20 | 20 | PASS |
| 12 | Data | Customer count | 6 | 6 | PASS |
| 13 | Data | Order count | 15 | 15 | PASS |
| 14 | Data | Order line count | 27 | 27 | PASS |
| 15 | Data | Order lines with invalid order or product | 0 | 0 | PASS |
| 16 | Data | Orders with invalid customer | 0 | 0 | PASS |
| 17 | Data | Orders without any order line | 0 | 0 | PASS |
| 18 | Data | TotalAmount <> SUM(Price x Quantity) | 0 | 0 | PASS |
| 19 | Data | Products with negative stock | 0 | 0 | PASS |
| 20 | Data | Products with negative price | 0 | 0 | PASS |
| 21 | Constraint | Duplicate email rejected | Error 2627 | Error 2627 | PASS |
| 22 | Constraint | Product with unknown category rejected | Error 547 | Error 547 | PASS |
| 23 | Constraint | Order with unknown customer rejected | Error 547 | Error 547 | PASS |
| 24 | Constraint | Order line with unknown product rejected | Error 547 | Error 547 | PASS |
| 25 | Constraint | Negative stock rejected | Error 547 | Error 547 | PASS |
| 26 | Constraint | Negative price rejected | Error 547 | Error 547 | PASS |
| 27 | Constraint | Zero quantity rejected | Error 547 | Error 547 | PASS |
| 28 | Constraint | Negative quantity rejected | Error 547 | Error 547 | PASS |
| 29 | Constraint | DEFAULT Stock = 0 | 0 | 0 | PASS |
| 30 | Constraint | DEFAULT OrderDate = GETDATE() | 1 | 1 | PASS |
| 31 | Constraint | Row counts unchanged after tests | 68 | 68 | PASS |
| 32 | Query | Q1 low stock rows (Stock < 20) | 10 | 10 | PASS |
| 33 | Query | Q1 sorted by Stock DESC (out-of-order rows) | 0 | 0 | PASS |
| 34 | Query | Q2 rows = order count | 15 | 15 | PASS |
| 35 | Query | Q3 returns rows for Ahmet Yilmaz | 8 | 8 | PASS |
| 36 | Query | Q3 rows for Ahmet Yilmaz = his order lines | 8 | 8 | PASS |
| 37 | Query | Q4 empty category shows ProductCount 0 | 0 | 0 | PASS |
| 38 | Query | Q5 revenue total = SUM(Orders.TotalAmount) | 26904.08 | 26904.08 | PASS |
| 39 | Query | Q5 one row per customer | 6 | 6 | PASS |
| 40 | Query | Q6 negative DaysSinceOrder | 0 | 0 | PASS |
| 41 | Query | View rows = OrderDetails rows | 27 | 27 | PASS |
| 42 | Query | View has required columns | 4 | 4 | PASS |
| 43 | Columns | Q1 output columns | ProductName,Stock | ProductName,Stock | PASS |
| 44 | Columns | Q2 output columns | FullName,City,OrderDate,TotalAmount | FullName,City,OrderDate,TotalAmount | PASS |
| 45 | Columns | Q3 output columns | ProductName,Price,CategoryName | ProductName,Price,CategoryName | PASS |
| 46 | Columns | Q4 output columns | CategoryName,ProductCount | CategoryName,ProductCount | PASS |
| 47 | Columns | Q5 output columns | CustomerID,FullName,TotalRevenue | CustomerID,FullName,TotalRevenue | PASS |
| 48 | Columns | Q6 output columns | OrderID,OrderDate,DaysSinceOrder | OrderID,OrderDate,DaysSinceOrder | PASS |

## Coverage

| Area | Tests | What is checked |
|---|---|---|
| Schema | 1–9 | 5 tables, 5 PKs, 4 FKs with correct parent/child, 5 IDENTITY(1,1), UNIQUE email, 2 DEFAULTs, 3 CHECKs, 19 column data types |
| Data | 10–20 | Row counts, orphan lines/orders, orders without lines, TotalAmount = SUM(Price × Quantity), no negative stock/price |
| Constraint | 21–31 | Duplicate email (2627), unknown category/customer/product (547), negative stock/price (547), zero/negative quantity (547), DEFAULT values, data unchanged |
| Query | 32–42 | Q1 rows and DESC order, Q2 no join duplication, Q3 returns 8 rows, Q4 empty category shows 0, Q5 totals and one row per customer, Q6 no negative ages, view rows and columns |
| Columns | 43–48 | Output column names and order of Q1–Q6 via `sp_describe_first_result_set` |

## Other verified items (outside the test script)

| Item | Evidence | Result |
|---|---|---|
| Scripts 01–03, 05 re-run safely | Each run twice; second run created/inserted nothing | PASS |
| Backup | `BACKUP DATABASE NovaStoreDB TO DISK = 'C:\Yedek\NovaStoreDB.bak'` – 618 pages, 4.90 MB | PASS |
| Backup verification | `RESTORE VERIFYONLY` – "The backup set on file 1 is valid." | PASS |
| Cross-check | Customer revenue total = category revenue total = 26904.08 | PASS |
