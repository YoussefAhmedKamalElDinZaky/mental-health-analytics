/* =========================================================
   PROJECT: Workplace Mental Health Analytics
   PURPOSE: Data Profiling
   DATABASE: WorkplaceMentalHealthDW
   NOTE: All queries are read-only.
   ========================================================= */

USE WorkplaceMentalHealthDW;
GO

/* =========================================================
   1. SOURCE RECORD COUNTS
   ========================================================= */

SELECT
    SourceSystem,
    COUNT(*) AS TotalRows
FROM stg.Employee_Raw_Integrated
GROUP BY SourceSystem
ORDER BY SourceSystem;

SELECT COUNT(*) AS TotalRows
FROM stg.Employee_Raw_Integrated;
GO


/* =========================================================
   2. DUPLICATE EMPLOYEE ID ANALYSIS
   ========================================================= */

WITH EmployeeCounts AS
(
    SELECT
        Employee_ID,
        COUNT(*) AS RowsPerEmployee
    FROM stg.Employee_Raw_Integrated
    WHERE Employee_ID IS NOT NULL
      AND LTRIM(RTRIM(Employee_ID)) <> ''
    GROUP BY Employee_ID
)
SELECT
    COUNT(*) AS EmployeeIDsWithDuplicates,
    SUM(RowsPerEmployee - 1) AS ExtraRows,
    MAX(RowsPerEmployee) AS MaximumRowsForOneEmployee
FROM EmployeeCounts
WHERE RowsPerEmployee > 1;
GO


/* =========================================================
   3. EXACT DUPLICATE ANALYSIS
   ========================================================= */

WITH ExactDuplicates AS
(
    SELECT
        Employee_ID,
        Age,
        Gender,
        Job_Role,
        Industry,
        Years_of_Experience,
        Work_Location,
        Hours_Worked_Per_Week,
        Number_of_Virtual_Meetings,
        Work_Life_Balance_Rating,
        Stress_Level,
        Mental_Health_Condition,
        Access_to_Mental_Health_Resources,
        Productivity_Change,
        Social_Isolation_Rating,
        Satisfaction_with_Work,
        Physical_Activity,
        Sleep_Quality,
        Region,
        SourceSystem,
        COUNT(*) AS Copies
    FROM stg.Employee_Raw_Integrated
    GROUP BY
        Employee_ID, Age, Gender, Job_Role, Industry,
        Years_of_Experience, Work_Location,
        Hours_Worked_Per_Week, Number_of_Virtual_Meetings,
        Work_Life_Balance_Rating, Stress_Level,
        Mental_Health_Condition, Access_to_Mental_Health_Resources,
        Productivity_Change, Social_Isolation_Rating,
        Satisfaction_with_Work, Physical_Activity,
        Sleep_Quality, Region, SourceSystem
    HAVING COUNT(*) > 1
)
SELECT
    COUNT(*) AS ExactDuplicateGroups,
    SUM(Copies - 1) AS ExtraExactDuplicateRows
FROM ExactDuplicates;
GO


/* =========================================================
   4. IDENTIFY CONFLICTING EMPLOYEE IDs
   ========================================================= */

WITH DistinctVersions AS
(
    SELECT DISTINCT
        Employee_ID,
        Age,
        Gender,
        Job_Role,
        Industry,
        Years_of_Experience,
        Work_Location,
        Hours_Worked_Per_Week,
        Number_of_Virtual_Meetings,
        Work_Life_Balance_Rating,
        Stress_Level,
        Mental_Health_Condition,
        Access_to_Mental_Health_Resources,
        Productivity_Change,
        Social_Isolation_Rating,
        Satisfaction_with_Work,
        Physical_Activity,
        Sleep_Quality,
        Region,
        SourceSystem
    FROM stg.Employee_Raw_Integrated
    WHERE Employee_ID IS NOT NULL
      AND LTRIM(RTRIM(Employee_ID)) <> ''
),
ConflictingIDs AS
(
    SELECT
        Employee_ID,
        COUNT(*) AS DifferentVersions
    FROM DistinctVersions
    GROUP BY Employee_ID
    HAVING COUNT(*) > 1
)
SELECT
    r.RawRowID,
    r.Employee_ID,
    r.Age,
    r.Gender,
    r.Job_Role,
    r.Industry,
    r.Years_of_Experience,
    r.Work_Location,
    r.Hours_Worked_Per_Week,
    r.Number_of_Virtual_Meetings,
    r.Work_Life_Balance_Rating,
    r.Stress_Level,
    r.Mental_Health_Condition,
    r.Access_to_Mental_Health_Resources,
    r.Productivity_Change,
    r.Social_Isolation_Rating,
    r.Satisfaction_with_Work,
    r.Physical_Activity,
    r.Sleep_Quality,
    r.Region,
    r.SourceSystem,
    c.DifferentVersions
FROM stg.Employee_Raw_Integrated r
INNER JOIN ConflictingIDs c
    ON r.Employee_ID = c.Employee_ID
ORDER BY r.Employee_ID, r.RawRowID;
GO


/* =========================================================
   5. MISSING VALUE ANALYSIS
   All 19 source attributes, by source.
   ========================================================= */

SELECT
    r.SourceSystem,
    v.ColumnName,
    COUNT(*) AS TotalRows,

    SUM(
        CASE
            WHEN NULLIF(LTRIM(RTRIM(v.ColumnValue)), '') IS NULL
            THEN 1 ELSE 0
        END
    ) AS MissingRows,

    CAST(
        100.0 * SUM(
            CASE
                WHEN NULLIF(LTRIM(RTRIM(v.ColumnValue)), '') IS NULL
                THEN 1 ELSE 0
            END
        ) / COUNT(*) AS DECIMAL(6,2)
    ) AS MissingPercentage

FROM stg.Employee_Raw_Integrated r

CROSS APPLY
(
    VALUES
    ('Employee_ID', Employee_ID),
    ('Age', Age),
    ('Gender', Gender),
    ('Job_Role', Job_Role),
    ('Industry', Industry),
    ('Years_of_Experience', Years_of_Experience),
    ('Work_Location', Work_Location),
    ('Hours_Worked_Per_Week', Hours_Worked_Per_Week),
    ('Number_of_Virtual_Meetings', Number_of_Virtual_Meetings),
    ('Work_Life_Balance_Rating', Work_Life_Balance_Rating),
    ('Stress_Level', Stress_Level),
    ('Mental_Health_Condition', Mental_Health_Condition),
    ('Access_to_Mental_Health_Resources', Access_to_Mental_Health_Resources),
    ('Productivity_Change', Productivity_Change),
    ('Social_Isolation_Rating', Social_Isolation_Rating),
    ('Satisfaction_with_Work', Satisfaction_with_Work),
    ('Physical_Activity', Physical_Activity),
    ('Sleep_Quality', Sleep_Quality),
    ('Region', Region)
) v(ColumnName, ColumnValue)

GROUP BY r.SourceSystem, v.ColumnName
ORDER BY r.SourceSystem, v.ColumnName;
GO


/* =========================================================
   6. PHYSICAL ACTIVITY INVESTIGATION
   Distinguishes explicit None, blank and SQL NULL.
   ========================================================= */

SELECT
    SourceSystem,
    CASE
        WHEN Physical_Activity IS NULL
            THEN '[SQL NULL]'
        WHEN LTRIM(RTRIM(Physical_Activity)) = ''
            THEN '[BLANK]'
        ELSE LTRIM(RTRIM(Physical_Activity))
    END AS PhysicalActivityValue,
    COUNT(*) AS TotalRows
FROM stg.Employee_Raw_Integrated
GROUP BY
    SourceSystem,
    CASE
        WHEN Physical_Activity IS NULL
            THEN '[SQL NULL]'
        WHEN LTRIM(RTRIM(Physical_Activity)) = ''
            THEN '[BLANK]'
        ELSE LTRIM(RTRIM(Physical_Activity))
    END
ORDER BY SourceSystem, TotalRows DESC;
GO


/* =========================================================
   7. CATEGORICAL VALUE PROFILING
   Displays spelling, capitalization and whitespace variations.
   ========================================================= */

SELECT
    r.SourceSystem,
    v.ColumnName,

    CASE
        WHEN v.ColumnValue IS NULL THEN '[SQL NULL]'
        WHEN v.ColumnValue = '' THEN '[EMPTY STRING]'
        WHEN LTRIM(RTRIM(v.ColumnValue)) = '' THEN '[WHITESPACE ONLY]'
        ELSE CONCAT('[', v.ColumnValue, ']')
    END AS RawValue,

    COUNT(*) AS TotalRows

FROM stg.Employee_Raw_Integrated r

CROSS APPLY
(
    VALUES
    ('Gender', Gender),
    ('Job_Role', Job_Role),
    ('Industry', Industry),
    ('Work_Location', Work_Location),
    ('Stress_Level', Stress_Level),
    ('Mental_Health_Condition', Mental_Health_Condition),
    ('Access_to_Mental_Health_Resources', Access_to_Mental_Health_Resources),
    ('Productivity_Change', Productivity_Change),
    ('Satisfaction_with_Work', Satisfaction_with_Work),
    ('Physical_Activity', Physical_Activity),
    ('Sleep_Quality', Sleep_Quality),
    ('Region', Region)
) v(ColumnName, ColumnValue)

GROUP BY
    r.SourceSystem,
    v.ColumnName,
    CASE
        WHEN v.ColumnValue IS NULL THEN '[SQL NULL]'
        WHEN v.ColumnValue = '' THEN '[EMPTY STRING]'
        WHEN LTRIM(RTRIM(v.ColumnValue)) = '' THEN '[WHITESPACE ONLY]'
        ELSE CONCAT('[', v.ColumnValue, ']')
    END

ORDER BY
    r.SourceSystem,
    v.ColumnName,
    TotalRows DESC;
GO


/* =========================================================
   8. NUMERIC VALUE PROFILING
   Checks missing, non-numeric and out-of-range values.
   ========================================================= */

WITH NumericData AS
(
    SELECT
        SourceSystem,

        Age,
        TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(Age)), '')) AS AgeValue,

        Years_of_Experience,
        TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(Years_of_Experience)), '')) AS ExperienceValue,

        Hours_Worked_Per_Week,
        TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(Hours_Worked_Per_Week)), '')) AS HoursValue,

        Number_of_Virtual_Meetings,
        TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(Number_of_Virtual_Meetings)), '')) AS MeetingsValue,

        Work_Life_Balance_Rating,
        TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(Work_Life_Balance_Rating)), '')) AS BalanceValue,

        Social_Isolation_Rating,
        TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(Social_Isolation_Rating)), '')) AS IsolationValue

    FROM stg.Employee_Raw_Integrated
),
NumericValues AS
(
    SELECT
        SourceSystem,
        v.ColumnName,
        v.RawValue,
        v.NumericValue,
        v.OutOfRange
    FROM NumericData

    CROSS APPLY
    (
        VALUES
        (
            'Age',
            Age,
            AgeValue,
            CASE WHEN AgeValue IS NOT NULL
                 AND (AgeValue < 22 OR AgeValue > 60)
                 THEN 1 ELSE 0 END
        ),
        (
            'Years_of_Experience',
            Years_of_Experience,
            ExperienceValue,
            CASE WHEN ExperienceValue IS NOT NULL
                 AND (
                     ExperienceValue < 1
                     OR (
                         AgeValue IS NOT NULL
                         AND ExperienceValue > AgeValue - 18
                     )
                 )
                 THEN 1 ELSE 0 END
        ),
        (
            'Hours_Worked_Per_Week',
            Hours_Worked_Per_Week,
            HoursValue,
            CASE WHEN HoursValue IS NOT NULL
                 AND (HoursValue < 5 OR HoursValue > 70)
                 THEN 1 ELSE 0 END
        ),
        (
            'Number_of_Virtual_Meetings',
            Number_of_Virtual_Meetings,
            MeetingsValue,
            CASE WHEN MeetingsValue IS NOT NULL
                 AND (MeetingsValue < 0 OR MeetingsValue > 25)
                 THEN 1 ELSE 0 END
        ),
        (
            'Work_Life_Balance_Rating',
            Work_Life_Balance_Rating,
            BalanceValue,
            CASE WHEN BalanceValue IS NOT NULL
                 AND (BalanceValue < 1 OR BalanceValue > 5)
                 THEN 1 ELSE 0 END
        ),
        (
            'Social_Isolation_Rating',
            Social_Isolation_Rating,
            IsolationValue,
            CASE WHEN IsolationValue IS NOT NULL
                 AND (IsolationValue < 1 OR IsolationValue > 5)
                 THEN 1 ELSE 0 END
        )
    ) v(ColumnName, RawValue, NumericValue, OutOfRange)
)
SELECT
    SourceSystem,
    ColumnName,
    COUNT(*) AS TotalRows,

    SUM(CASE
        WHEN NULLIF(LTRIM(RTRIM(RawValue)), '') IS NULL
        THEN 1 ELSE 0
    END) AS MissingRows,

    SUM(CASE
        WHEN NULLIF(LTRIM(RTRIM(RawValue)), '') IS NOT NULL
         AND NumericValue IS NULL
        THEN 1 ELSE 0
    END) AS NonNumericRows,

    MIN(NumericValue) AS MinimumValue,
    MAX(NumericValue) AS MaximumValue,
    SUM(OutOfRange) AS OutOfRangeRows

FROM NumericValues
GROUP BY SourceSystem, ColumnName
ORDER BY SourceSystem, ColumnName;
GO


/* =========================================================
   9. EXPERIENCE-AGE RELATIONSHIP INVESTIGATION
   Separates different types of violations.
   ========================================================= */

WITH P AS
(
    SELECT
        SourceSystem,
        TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(Age)), '')) AS AgeValue,
        TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(Years_of_Experience)), '')) AS ExperienceValue
    FROM stg.Employee_Raw_Integrated
)
SELECT
    SourceSystem,
    COUNT(*) AS TotalRows,

    SUM(CASE
        WHEN ExperienceValue IS NULL THEN 1 ELSE 0
    END) AS MissingExperience,

    SUM(CASE
        WHEN ExperienceValue < 1 THEN 1 ELSE 0
    END) AS ExperienceBelowOne,

    SUM(CASE
        WHEN AgeValue BETWEEN 22 AND 60
         AND ExperienceValue > AgeValue - 18
        THEN 1 ELSE 0
    END) AS ExperienceExceedsLimitWithValidAge,

    SUM(CASE
        WHEN AgeValue IS NULL
         AND ExperienceValue IS NOT NULL
        THEN 1 ELSE 0
    END) AS ExperiencePresentButAgeMissing,

    SUM(CASE
        WHEN AgeValue IS NOT NULL
         AND (AgeValue < 22 OR AgeValue > 60)
        THEN 1 ELSE 0
    END) AS InvalidAgeRecords

FROM P
GROUP BY SourceSystem
ORDER BY SourceSystem;
GO


/* =========================================================
   10. TARGET VARIABLE DISTRIBUTION
   ========================================================= */

SELECT
    SourceSystem,
    Mental_Health_Condition,
    COUNT(*) AS TotalRows,

    CAST(
        100.0 * COUNT(*) /
        SUM(COUNT(*)) OVER (PARTITION BY SourceSystem)
        AS DECIMAL(6,2)
    ) AS Percentage

FROM stg.Employee_Raw_Integrated

GROUP BY
    SourceSystem,
    Mental_Health_Condition

ORDER BY
    SourceSystem,
    Mental_Health_Condition;
GO