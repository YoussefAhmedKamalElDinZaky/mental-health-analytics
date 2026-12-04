/* ================================================================
   PROJECT: Workplace Mental Health Analytics
   FILE: SQL_11_Create_ML_Dataset_View.sql
   PURPOSE:
     One flat, model-ready view for the Machine Learning notebook:
     dw.vw_ML_Dataset (7,000 rows, one per employee).
       - Missing values are real NULLs (not 'Unknown'), so the notebook
         can decide how to impute them.
       - Ordinal categories also come as numbers (1-3) next to the text.
       - TARGET: Target_IsBad (1 = Bad mental health, 0 = Good).
         Target_MentalHealthCondition is the same target as text.
         Never use either one as an input feature.
     Read it from Python with pandas + pyodbc, or export it to CSV from
     SSMS (right-click the results grid -> Save Results As...).
   RUN ORDER: after SQL_08. Safe to re-run (CREATE OR ALTER).
   ================================================================ */

USE WorkplaceMentalHealthDW;
GO

CREATE OR ALTER VIEW dw.vw_ML_Dataset
AS
SELECT
    f.Employee_ID,

    -- Numeric features
    f.Age,
    f.YearsOfExperience,
    f.HoursWorkedPerWeek,
    f.VirtualMeetings,
    f.WorkLifeBalanceRating,
    f.SocialIsolationRating,

    -- Nominal features (text; NULL = missing)
    NULLIF(g.Gender, N'Unknown')            AS Gender,
    NULLIF(j.JobRole, N'Unknown')           AS JobRole,
    NULLIF(j.JobFamily, N'Unknown')         AS JobFamily,
    NULLIF(wl.WorkLocation, N'Unknown')     AS WorkLocation,
    NULLIF(r.Region, N'Unknown')            AS Region,

    -- Ordinal features (text + 1..3 code; NULL = missing)
    NULLIF(s.StressLevel, N'Unknown')       AS StressLevel,
    CASE WHEN s.SortOrder BETWEEN 1 AND 10 THEN s.SortOrder END    AS StressLevel_Code,          -- Low 1, Medium 2, High 3
    NULLIF(sq.SleepQuality, N'Unknown')     AS SleepQuality,
    CASE WHEN sq.SortOrder BETWEEN 1 AND 10 THEN sq.SortOrder END  AS SleepQuality_Code,         -- Poor 1, Average 2, Good 3
    NULLIF(pa.PhysicalActivity, N'Unknown') AS PhysicalActivity,
    CASE WHEN pa.SortOrder BETWEEN 1 AND 10 THEN pa.SortOrder END  AS PhysicalActivity_Code,     -- None 1, Weekly 2, Daily 3
    NULLIF(sat.Satisfaction, N'Unknown')    AS SatisfactionWithWork,
    CASE WHEN sat.SortOrder BETWEEN 1 AND 10 THEN sat.SortOrder END AS SatisfactionWithWork_Code, -- Unsatisfied 1, Neutral 2, Satisfied 3
    NULLIF(pc.ProductivityChange, N'Unknown') AS ProductivityChange,
    CASE WHEN pc.SortOrder BETWEEN 1 AND 10 THEN pc.SortOrder END  AS ProductivityChange_Code,   -- Decrease 1, No Change 2, Increase 3

    -- Binary feature (1 = Yes, 0 = No, NULL = missing)
    CASE ra.ResourceAccess WHEN N'Yes' THEN 1 WHEN N'No' THEN 0 END AS HasResourceAccess,

    -- TARGET
    f.MentalHealthCondition AS Target_MentalHealthCondition,
    f.IsMentalHealthBad     AS Target_IsBad
FROM dw.FactEmployeeWellbeing      AS f
JOIN dw.DimGender                  AS g   ON g.GenderKey              = f.GenderKey
JOIN dw.DimJobRole                 AS j   ON j.JobRoleKey             = f.JobRoleKey
JOIN dw.DimWorkLocation            AS wl  ON wl.WorkLocationKey       = f.WorkLocationKey
JOIN dw.DimRegion                  AS r   ON r.RegionKey              = f.RegionKey
JOIN dw.DimStressLevel             AS s   ON s.StressLevelKey         = f.StressLevelKey
JOIN dw.DimSleepQuality            AS sq  ON sq.SleepQualityKey       = f.SleepQualityKey
JOIN dw.DimPhysicalActivity        AS pa  ON pa.PhysicalActivityKey   = f.PhysicalActivityKey
JOIN dw.DimSatisfaction            AS sat ON sat.SatisfactionKey      = f.SatisfactionKey
JOIN dw.DimProductivityChange      AS pc  ON pc.ProductivityChangeKey = f.ProductivityChangeKey
JOIN dw.DimResourceAccess          AS ra  ON ra.ResourceAccessKey     = f.ResourceAccessKey;
GO

PRINT 'dw.vw_ML_Dataset created/updated.';
GO
