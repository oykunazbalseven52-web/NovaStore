-- ============================================
-- 01: Database Creation
-- Creates NovaStoreDB only if it does not exist.
-- Never drops an existing database (safe to re-run).
-- ============================================
IF DB_ID(N'NovaStoreDB') IS NULL
BEGIN
    CREATE DATABASE NovaStoreDB;
    PRINT 'NovaStoreDB created.';
END
ELSE
    PRINT 'NovaStoreDB already exists. Skipped.';
GO
