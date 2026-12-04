/* ================================================================
   PROJECT: Workplace Mental Health Analytics
   FILE: SQL_07_Validate_Clean_Stage.sql
   PURPOSE:
     Read-only checks to run in SSMS AFTER Clean_Employee_Data.dtsx
     has run successfully. The "EXPECTED" values come from a dry run
     of the same cleaning rules on the original CSV/TXT/XML files.
     Use the results in the "ETL process" section of the report.
   ================================================================ */

USE WorkplaceMentalHealthDW;
GO

/* ---------------------------------------------------------------
   1. ROW RECONCILIATION
   EXPECTED: raw 7,300 (CSV 5,300 / TXT 1,000 / XML 1,000)
             clean 7,000 (CSV 5,000 / TXT 1,000 / XML 1,000)
             rejected 300 (all CSV)
             raw = clean + rejected
   --------------------------------------------------------------- */
SELECT s.SourceSystem,
       (SELECT COUNT(*) FROM stg.Employee_Raw_Integrated r WHERE r.SourceSystem = s.SourceSystem) AS RawRows,
       (SELECT COUNT(*) FROM stg.Employee_Clean_Stage   c WHERE c.SourceSystem = s.SourceSystem) AS CleanRows,
       (SELECT COUNT(*) FROM stg.Employee_Rejected      x WHERE x.SourceSystem = s.SourceSystem) AS RejectedRows
FROM (VALUES (N'CSV'), (N'TXT'), (N'XML')) AS s(SourceSystem);

SELECT
    (SELECT COUNT(*) FROM stg.Employee_Raw_Integrated) AS RawTotal,
    (SELECT COUNT(*) FROM stg.Employee_Clean_Stage)    AS CleanTotal,
    (SELECT COUNT(*) FROM stg.Employee_Rejected)       AS RejectedTotal,
    CASE WHEN (SELECT COUNT(*) FROM stg.Employee_Raw_Integrated)
            = (SELECT COUNT(*) FROM stg.Employee_Clean_Stage)
            + (SELECT COUNT(*) FROM stg.Employee_Rejected)
         THEN 'PASS' ELSE 'FAIL' END AS RowsReconcile;
GO

/* ---------------------------------------------------------------
   2. UNIQUENESS - EXPECTED: 0 rows
   --------------------------------------------------------------- */
SELECT Employee_ID, COUNT(*) AS Copies
FROM stg.Employee_Clean_Stage
GROUP BY Employee_ID
HAVING COUNT(*) > 1;

SELECT RejectReason, COUNT(*) AS RowsRemoved   -- EXPECTED: 300, all "identical after cleaning"
FROM stg.Employee_Rejected
GROUP BY RejectReason;
GO

/* ---------------------------------------------------------------
   3. UNMAPPED CATEGORY VALUES - EXPECTED: 0 rows
      (Raw Region values may end in a hidden CR; it is stripped here.)
      Raw had a value, but the clean column is NULL => the Lookup
      found no match. Add the value to ref.CategoryMapping and re-run.
   --------------------------------------------------------------- */
SELECT v.ColumnName, v.RawValue, COUNT(*) AS RowsAffected
FROM stg.Employee_Clean_Stage c
JOIN stg.Employee_Raw_Integrated r ON r.RawRowID = c.RawRowID
CROSS APPLY (VALUES
    (N'Gender', r.Gender, c.Gender),
    (N'Job_Role', r.Job_Role, c.Job_Role),
    (N'Industry', r.Industry, c.Industry),
    (N'Work_Location', r.Work_Location, c.Work_Location),
    (N'Stress_Level', r.Stress_Level, c.Stress_Level),
    (N'Mental_Health_Condition', r.Mental_Health_Condition, c.Mental_Health_Condition),
    (N'Access_to_Mental_Health_Resources', r.Access_to_Mental_Health_Resources, c.Access_to_Mental_Health_Resources),
    (N'Productivity_Change', r.Productivity_Change, c.Productivity_Change),
    (N'Satisfaction_with_Work', r.Satisfaction_with_Work, c.Satisfaction_with_Work),
    (N'Physical_Activity', r.Physical_Activity, c.Physical_Activity),
    (N'Sleep_Quality', r.Sleep_Quality, c.Sleep_Quality),
    (N'Region', REPLACE(r.Region, NCHAR(13), N''), c.Region)   -- strip hidden CR left by Windows line endings
) v(ColumnName, RawValue, CleanValue)
WHERE NULLIF(LTRIM(RTRIM(v.RawValue)), N'') IS NOT NULL
  AND v.CleanValue IS NULL
GROUP BY v.ColumnName, v.RawValue
ORDER BY v.ColumnName, RowsAffected DESC;
GO

/* ---------------------------------------------------------------
   4. SPELLING / CASE CORRECTIONS APPLIED (for the report)
      Counted on rows that survived deduplication.
   --------------------------------------------------------------- */
SELECT v.ColumnName, COUNT(*) AS ValuesCorrected
FROM stg.Employee_Clean_Stage c
JOIN stg.Employee_Raw_Integrated r ON r.RawRowID = c.RawRowID
CROSS APPLY (VALUES
    (N'Gender', r.Gender, c.Gender),
    (N'Job_Role', r.Job_Role, c.Job_Role),
    (N'Industry', r.Industry, c.Industry),
    (N'Work_Location', r.Work_Location, c.Work_Location),
    (N'Stress_Level', r.Stress_Level, c.Stress_Level),
    (N'Mental_Health_Condition', r.Mental_Health_Condition, c.Mental_Health_Condition),
    (N'Access_to_Mental_Health_Resources', r.Access_to_Mental_Health_Resources, c.Access_to_Mental_Health_Resources),
    (N'Productivity_Change', r.Productivity_Change, c.Productivity_Change),
    (N'Satisfaction_with_Work', r.Satisfaction_with_Work, c.Satisfaction_with_Work),
    (N'Physical_Activity', r.Physical_Activity, c.Physical_Activity),
    (N'Sleep_Quality', r.Sleep_Quality, c.Sleep_Quality),
    (N'Region', REPLACE(r.Region, NCHAR(13), N''), c.Region)   -- strip hidden CR left by Windows line endings
) v(ColumnName, RawValue, CleanValue)
WHERE NULLIF(LTRIM(RTRIM(v.RawValue)), N'') IS NOT NULL
  AND v.CleanValue IS NOT NULL
  AND LTRIM(RTRIM(v.RawValue)) COLLATE Latin1_General_CS_AS <> v.CleanValue COLLATE Latin1_General_CS_AS
GROUP BY v.ColumnName
ORDER BY ValuesCorrected DESC;

-- Physical_Activity blanks recoded to 'None' (agreed rule)
SELECT COUNT(*) AS PhysicalActivityBlanksSetToNone
FROM stg.Employee_Clean_Stage c
JOIN stg.Employee_Raw_Integrated r ON r.RawRowID = c.RawRowID
WHERE NULLIF(LTRIM(RTRIM(r.Physical_Activity)), N'') IS NULL
  AND c.Physical_Activity = N'None';
GO

/* ---------------------------------------------------------------
   5. INVALID NUMBERS SET TO NULL (for the report)
      Raw had a number, clean is NULL => it was out of range.
      Valid ranges = the solid ranges observed in the source data:
        Age 22-60, Years_of_Experience 1-35, Hours 20-60,
        Virtual meetings 0-15, both ratings 1-5.
   --------------------------------------------------------------- */
SELECT v.ColumnName, COUNT(*) AS OutOfRangeSetToNull
FROM stg.Employee_Clean_Stage c
JOIN stg.Employee_Raw_Integrated r ON r.RawRowID = c.RawRowID
CROSS APPLY (VALUES
    (N'Age', r.Age, c.Age),
    (N'Years_of_Experience', r.Years_of_Experience, c.Years_of_Experience),
    (N'Hours_Worked_Per_Week', r.Hours_Worked_Per_Week, c.Hours_Worked_Per_Week),
    (N'Number_of_Virtual_Meetings', r.Number_of_Virtual_Meetings, c.Number_of_Virtual_Meetings),
    (N'Work_Life_Balance_Rating', r.Work_Life_Balance_Rating, CAST(c.Work_Life_Balance_Rating AS INT)),
    (N'Social_Isolation_Rating', r.Social_Isolation_Rating, CAST(c.Social_Isolation_Rating AS INT))
) v(ColumnName, RawValue, CleanValue)
WHERE NULLIF(LTRIM(RTRIM(v.RawValue)), N'') IS NOT NULL
  AND v.CleanValue IS NULL
GROUP BY v.ColumnName
ORDER BY OutOfRangeSetToNull DESC;
GO

/* ---------------------------------------------------------------
   6. RANGE CHECK ON CLEAN DATA - EXPECTED: every count = 0
   --------------------------------------------------------------- */
SELECT
    SUM(IIF(Age NOT BETWEEN 22 AND 60, 1, 0))                       AS BadAge,
    SUM(IIF(Years_of_Experience NOT BETWEEN 1 AND 35, 1, 0))        AS BadExperience,
    SUM(IIF(Hours_Worked_Per_Week NOT BETWEEN 20 AND 60, 1, 0))     AS BadHours,
    SUM(IIF(Number_of_Virtual_Meetings NOT BETWEEN 0 AND 15, 1, 0)) AS BadMeetings,
    SUM(IIF(Work_Life_Balance_Rating NOT BETWEEN 1 AND 5, 1, 0))    AS BadBalance,
    SUM(IIF(Social_Isolation_Rating NOT BETWEEN 1 AND 5, 1, 0))     AS BadIsolation
FROM stg.Employee_Clean_Stage;
GO

/* ---------------------------------------------------------------
   7. REMAINING MISSING VALUES PER COLUMN (left as NULL on purpose;
      the ML notebook decides how to impute them)
      EXPECTED (approx.): Mental_Health_Condition 0, Physical_Activity 0,
      Virtual meetings ~421, Hours ~349, others ~180-260
   --------------------------------------------------------------- */
SELECT v.ColumnName,
       SUM(IIF(v.IsMissing = 1, 1, 0)) AS MissingRows,
       CAST(100.0 * SUM(IIF(v.IsMissing = 1, 1, 0)) / COUNT(*) AS DECIMAL(5,2)) AS MissingPct
FROM stg.Employee_Clean_Stage c
CROSS APPLY (VALUES
    (N'Age', IIF(c.Age IS NULL, 1, 0)),
    (N'Gender', IIF(c.Gender IS NULL, 1, 0)),
    (N'Job_Role', IIF(c.Job_Role IS NULL, 1, 0)),
    (N'Industry', IIF(c.Industry IS NULL, 1, 0)),
    (N'Years_of_Experience', IIF(c.Years_of_Experience IS NULL, 1, 0)),
    (N'Work_Location', IIF(c.Work_Location IS NULL, 1, 0)),
    (N'Hours_Worked_Per_Week', IIF(c.Hours_Worked_Per_Week IS NULL, 1, 0)),
    (N'Number_of_Virtual_Meetings', IIF(c.Number_of_Virtual_Meetings IS NULL, 1, 0)),
    (N'Work_Life_Balance_Rating', IIF(c.Work_Life_Balance_Rating IS NULL, 1, 0)),
    (N'Stress_Level', IIF(c.Stress_Level IS NULL, 1, 0)),
    (N'Mental_Health_Condition', IIF(c.Mental_Health_Condition IS NULL, 1, 0)),
    (N'Access_to_Mental_Health_Resources', IIF(c.Access_to_Mental_Health_Resources IS NULL, 1, 0)),
    (N'Productivity_Change', IIF(c.Productivity_Change IS NULL, 1, 0)),
    (N'Social_Isolation_Rating', IIF(c.Social_Isolation_Rating IS NULL, 1, 0)),
    (N'Satisfaction_with_Work', IIF(c.Satisfaction_with_Work IS NULL, 1, 0)),
    (N'Physical_Activity', IIF(c.Physical_Activity IS NULL, 1, 0)),
    (N'Sleep_Quality', IIF(c.Sleep_Quality IS NULL, 1, 0)),
    (N'Region', IIF(c.Region IS NULL, 1, 0))
) v(ColumnName, IsMissing)
GROUP BY v.ColumnName
ORDER BY MissingRows DESC;
GO

/* ---------------------------------------------------------------
   8. TARGET AND KEY DISTRIBUTIONS
      EXPECTED: Mental_Health_Condition Good 4,490 / Bad 2,510
                Physical_Activity Weekly 2,650 / None 2,301 / Daily 2,049
   --------------------------------------------------------------- */
SELECT Mental_Health_Condition, COUNT(*) AS Rows,
       CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5,2)) AS Pct
FROM stg.Employee_Clean_Stage
GROUP BY Mental_Health_Condition;

SELECT Physical_Activity, COUNT(*) AS Rows
FROM stg.Employee_Clean_Stage
GROUP BY Physical_Activity
ORDER BY Rows DESC;
GO
