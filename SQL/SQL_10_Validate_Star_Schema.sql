/* ================================================================
   PROJECT: Workplace Mental Health Analytics
   FILE: SQL_10_Validate_Star_Schema.sql
   PURPOSE:
     Read-only checks to run in SSMS after Master_ETL.dtsx (or
     Load_Star_Schema.dtsx) has run. EXPECTED values come from a dry run
     of the full pipeline on the original source files.
     Screenshot the results for the "Database design" part of the report.
   ================================================================ */

USE WorkplaceMentalHealthDW;
GO

/* ---------------------------------------------------------------
   1. ROW COUNTS PER TABLE
   EXPECTED (rows incl. the Unknown member):
     FactEmployeeWellbeing 7000
     DimAgeGroup 5 | DimGender 5 | DimJobRole 13 | DimPhysicalActivity 4
     DimProductivityChange 4 | DimRegion 7 | DimResourceAccess 3
     DimSatisfaction 4 | DimSleepQuality 4 | DimStressLevel 4 | DimWorkLocation 4
   --------------------------------------------------------------- */
SELECT t.name AS TableName, SUM(p.rows) AS Rows
FROM sys.tables t
JOIN sys.partitions p ON p.object_id = t.object_id AND p.index_id IN (0, 1)
WHERE SCHEMA_NAME(t.schema_id) = 'dw'
GROUP BY t.name
ORDER BY CASE WHEN t.name LIKE 'Fact%' THEN 0 ELSE 1 END, t.name;
GO

/* ---------------------------------------------------------------
   2. RECONCILIATION WITH CLEAN STAGE - EXPECTED: all PASS
   --------------------------------------------------------------- */
SELECT
    (SELECT COUNT(*) FROM stg.Employee_Clean_Stage)    AS CleanRows,
    (SELECT COUNT(*) FROM dw.FactEmployeeWellbeing)    AS FactRows,
    CASE WHEN (SELECT COUNT(*) FROM stg.Employee_Clean_Stage)
            = (SELECT COUNT(*) FROM dw.FactEmployeeWellbeing)
         THEN 'PASS' ELSE 'FAIL' END                   AS RowCountCheck,
    CASE WHEN (SELECT COUNT(DISTINCT Employee_ID) FROM dw.FactEmployeeWellbeing)
            = (SELECT COUNT(*) FROM dw.FactEmployeeWellbeing)
         THEN 'PASS' ELSE 'FAIL' END                   AS OneRowPerEmployee;

EXEC dw.usp_Validate_Load;   -- EXPECTED: ValidationResult = PASS, FactRows = 7000
GO

/* ---------------------------------------------------------------
   3. TARGET VARIABLE - EXPECTED: Good 4490 (64.14%), Bad 2510 (35.86%)
   --------------------------------------------------------------- */
SELECT MentalHealthCondition,
       COUNT(*) AS Employees,
       CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5,2)) AS Pct
FROM dw.FactEmployeeWellbeing
GROUP BY MentalHealthCondition;
GO

/* ---------------------------------------------------------------
   4. EMPLOYEES PER DIMENSION MEMBER (star joins work end-to-end)
   EXPECTED examples:
     AgeGroup  : 22-29 1390 | 30-39 1666 | 40-49 1765 | 50-60 1917 | Unknown 262
     Gender    : Female 1742 | Male 1753 | Non-binary 1670 | Prefer not to say 1655 | Unknown 180
     StressLvl : Low 2181 | Medium 2395 | High 2243 | Unknown 181
     WorkLoc   : Onsite 2154 | Hybrid 2251 | Remote 2380 | Unknown 215
     Activity  : None 2301 | Weekly 2650 | Daily 2049 (no Unknown)
   --------------------------------------------------------------- */
SELECT 'AgeGroup' AS Dimension, d.AgeGroup AS Member, d.SortOrder, COUNT(f.EmployeeWellbeingKey) AS Employees
FROM dw.DimAgeGroup d LEFT JOIN dw.FactEmployeeWellbeing f ON f.AgeGroupKey = d.AgeGroupKey GROUP BY d.AgeGroup, d.SortOrder
UNION ALL
SELECT 'Gender', d.Gender, d.SortOrder, COUNT(f.EmployeeWellbeingKey)
FROM dw.DimGender d LEFT JOIN dw.FactEmployeeWellbeing f ON f.GenderKey = d.GenderKey GROUP BY d.Gender, d.SortOrder
UNION ALL
SELECT 'StressLevel', d.StressLevel, d.SortOrder, COUNT(f.EmployeeWellbeingKey)
FROM dw.DimStressLevel d LEFT JOIN dw.FactEmployeeWellbeing f ON f.StressLevelKey = d.StressLevelKey GROUP BY d.StressLevel, d.SortOrder
UNION ALL
SELECT 'WorkLocation', d.WorkLocation, d.SortOrder, COUNT(f.EmployeeWellbeingKey)
FROM dw.DimWorkLocation d LEFT JOIN dw.FactEmployeeWellbeing f ON f.WorkLocationKey = d.WorkLocationKey GROUP BY d.WorkLocation, d.SortOrder
UNION ALL
SELECT 'PhysicalActivity', d.PhysicalActivity, d.SortOrder, COUNT(f.EmployeeWellbeingKey)
FROM dw.DimPhysicalActivity d LEFT JOIN dw.FactEmployeeWellbeing f ON f.PhysicalActivityKey = d.PhysicalActivityKey GROUP BY d.PhysicalActivity, d.SortOrder
ORDER BY Dimension, SortOrder;
GO

/* ---------------------------------------------------------------
   5. FIRST BUSINESS CHECK - % Bad mental health by stress level
   EXPECTED: Low ~9.5% | Medium ~33.2% | High ~63.8%
   --------------------------------------------------------------- */
SELECT s.StressLevel,
       COUNT(*) AS Employees,
       CAST(100.0 * SUM(CAST(f.IsMentalHealthBad AS INT)) / COUNT(*) AS DECIMAL(5,1)) AS PctBadMentalHealth
FROM dw.FactEmployeeWellbeing f
JOIN dw.DimStressLevel s ON s.StressLevelKey = f.StressLevelKey
GROUP BY s.StressLevel, s.SortOrder
ORDER BY s.SortOrder;
GO

/* ---------------------------------------------------------------
   6. ML VIEW - EXPECTED: 7000 rows, 2510 with Target_IsBad = 1
   (run SQL_11 first)
   --------------------------------------------------------------- */
SELECT COUNT(*) AS MLRows, SUM(CAST(Target_IsBad AS INT)) AS BadRows
FROM dw.vw_ML_Dataset;

SELECT TOP (10) * FROM dw.vw_ML_Dataset ORDER BY Employee_ID;
GO
