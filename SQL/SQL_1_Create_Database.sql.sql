/* =========================================================
   PROJECT: Workplace Mental Health Analytics
   PURPOSE: Create database and raw staging table
   DATABASE: WorkplaceMentalHealthDW
   ========================================================= */

-- 1. Create database if it doesn't exist
IF DB_ID(N'WorkplaceMentalHealthDW') IS NULL
BEGIN
    CREATE DATABASE WorkplaceMentalHealthDW;
END;
GO

USE WorkplaceMentalHealthDW;
GO

-- 2. Create staging schema
IF SCHEMA_ID(N'stg') IS NULL
BEGIN
    EXEC(N'CREATE SCHEMA stg AUTHORIZATION dbo;');
END;
GO

-- 3. Create raw integrated staging table
IF OBJECT_ID(N'stg.Employee_Raw_Integrated', 'U') IS NULL
BEGIN
    CREATE TABLE stg.Employee_Raw_Integrated
    (
        RawRowID BIGINT IDENTITY(1,1) PRIMARY KEY,

        LoadDateUtc DATETIME2(0) NOT NULL
            CONSTRAINT DF_Employee_Raw_LoadDate
            DEFAULT SYSUTCDATETIME(),

        Employee_ID NVARCHAR(50) NULL,
        Age NVARCHAR(50) NULL,
        Gender NVARCHAR(50) NULL,
        Job_Role NVARCHAR(50) NULL,
        Industry NVARCHAR(50) NULL,
        Years_of_Experience NVARCHAR(50) NULL,
        Work_Location NVARCHAR(50) NULL,
        Hours_Worked_Per_Week NVARCHAR(50) NULL,
        Number_of_Virtual_Meetings NVARCHAR(50) NULL,
        Work_Life_Balance_Rating NVARCHAR(50) NULL,
        Stress_Level NVARCHAR(50) NULL,
        Mental_Health_Condition NVARCHAR(50) NULL,
        Access_to_Mental_Health_Resources NVARCHAR(50) NULL,
        Productivity_Change NVARCHAR(50) NULL,
        Social_Isolation_Rating NVARCHAR(50) NULL,
        Satisfaction_with_Work NVARCHAR(50) NULL,
        Physical_Activity NVARCHAR(50) NULL,
        Sleep_Quality NVARCHAR(50) NULL,
        Region NVARCHAR(50) NULL,

        SourceSystem NVARCHAR(10) NOT NULL
    );
END;
GO

-- 4. Verify database and table
SELECT DB_NAME() AS CurrentDatabase;

SELECT
    TABLE_SCHEMA,
    TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'stg'
  AND TABLE_NAME = 'Employee_Raw_Integrated';

-- 5. Verify imported records
SELECT
    SourceSystem,
    COUNT(*) AS TotalRows
FROM stg.Employee_Raw_Integrated
GROUP BY SourceSystem;

SELECT COUNT(*) AS TotalRecords
FROM stg.Employee_Raw_Integrated;
GO