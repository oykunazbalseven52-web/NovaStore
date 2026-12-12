-- ============================================
-- 06: Database Backup
-- Full backup of NovaStoreDB to C:\Yedek\NovaStoreDB.bak
-- The path is on the machine running SQL Server, and the folder must
-- already exist with write permission for the SQL Server service account.
-- ============================================
USE master;
GO

BACKUP DATABASE NovaStoreDB
TO DISK = 'C:\Yedek\NovaStoreDB.bak';
GO

-- --------------------------------------------
-- Backup verification: checks the backup file is complete and readable
-- (does not restore anything)
-- --------------------------------------------
RESTORE VERIFYONLY
FROM DISK = 'C:\Yedek\NovaStoreDB.bak';
GO

-- --------------------------------------------
-- Backup history recorded by SQL Server
-- --------------------------------------------
SELECT TOP 1 bs.database_name, bs.backup_start_date, bs.backup_finish_date,
       CAST(bs.backup_size / 1024.0 / 1024.0 AS DECIMAL(10,2)) AS BackupSizeMB,
       bmf.physical_device_name
FROM msdb.dbo.backupset AS bs
INNER JOIN msdb.dbo.backupmediafamily AS bmf ON bmf.media_set_id = bs.media_set_id
WHERE bs.database_name = 'NovaStoreDB'
ORDER BY bs.backup_finish_date DESC;
GO
