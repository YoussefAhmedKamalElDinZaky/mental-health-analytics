/* ================================================================
   PROJECT: Workplace Mental Health Analytics
   FILE: SQL_09_Load_Star_Schema_Procs.sql
   PURPOSE:
     Stored procedures that load the star schema. They are run by the
     SSIS package Load_Star_Schema.dtsx (Execute SQL Tasks):
       1. dw.usp_Load_Dimensions  - adds Unknown + approved values, and any
                                    new value found in the clean data.
                                    Never deletes, so keys stay stable.
       2. dw.usp_Load_Fact        - full reload of the fact from
                                    stg.Employee_Clean_Stage, swapping each
                                    text value for its dimension key.
       3. dw.usp_Validate_Load    - fails the package (THROW) if the load
                                    is incomplete or a key lookup failed.
   RUN ORDER: after SQL_08. Safe to re-run (CREATE OR ALTER).
   ================================================================ */

USE WorkplaceMentalHealthDW;
GO

/* ===============================================================
   1. LOAD DIMENSIONS
   =============================================================== */
CREATE OR ALTER PROCEDURE dw.usp_Load_Dimensions
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRANSACTION;

    /* ---- DimAgeGroup (fixed bands, no IDENTITY) ---- */
    INSERT INTO dw.DimAgeGroup (AgeGroupKey, AgeGroup, MinAge, MaxAge, SortOrder)
    SELECT v.AgeGroupKey, v.AgeGroup, v.MinAge, v.MaxAge, v.SortOrder
    FROM (VALUES
        (0, N'Unknown', NULL, NULL, 99),
        (1, N'22-29', 22, 29, 1),
        (2, N'30-39', 30, 39, 2),
        (3, N'40-49', 40, 49, 3),
        (4, N'50-60', 50, 60, 4)
    ) AS v (AgeGroupKey, AgeGroup, MinAge, MaxAge, SortOrder)
    WHERE NOT EXISTS (SELECT 1 FROM dw.DimAgeGroup d WHERE d.AgeGroupKey = v.AgeGroupKey);

    /* ---- DimJobRole (with Job Family) ---- */
    IF NOT EXISTS (SELECT 1 FROM dw.DimJobRole WHERE JobRoleKey = 0)
    BEGIN
        SET IDENTITY_INSERT dw.DimJobRole ON;
        INSERT INTO dw.DimJobRole (JobRoleKey, JobRole, JobFamily, SortOrder) VALUES (0, N'Unknown', N'Unknown', 99);
        SET IDENTITY_INSERT dw.DimJobRole OFF;
    END;

    INSERT INTO dw.DimJobRole (JobRole, JobFamily, SortOrder)
    SELECT v.JobRole, v.JobFamily, v.SortOrder
    FROM (VALUES
        (N'Backend Developer', N'Engineering', 1),
        (N'Frontend Developer', N'Engineering', 2),
        (N'Full Stack Developer', N'Engineering', 3),
        (N'Software Engineer', N'Engineering', 4),
        (N'Cloud Engineer', N'Engineering', 5),
        (N'DevOps Engineer', N'Engineering', 6),
        (N'QA Engineer', N'Engineering', 7),
        (N'Data Scientist', N'Data', 8),
        (N'Data Analyst', N'Data', 9),
        (N'Cybersecurity Specialist', N'Security', 10),
        (N'UI/UX Designer', N'Design', 11),
        (N'IT Support Specialist', N'Support', 12)
    ) AS v (JobRole, JobFamily, SortOrder)
    WHERE NOT EXISTS (SELECT 1 FROM dw.DimJobRole d WHERE d.JobRole = v.JobRole);

    INSERT INTO dw.DimJobRole (JobRole, JobFamily, SortOrder)
    SELECT DISTINCT c.Job_Role, N'Other', 50
    FROM stg.Employee_Clean_Stage c
    WHERE c.Job_Role IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dw.DimJobRole d WHERE d.JobRole = c.Job_Role);

    /* ---- DimGender ---- */
    IF NOT EXISTS (SELECT 1 FROM dw.DimGender WHERE GenderKey = 0)
    BEGIN
        SET IDENTITY_INSERT dw.DimGender ON;
        INSERT INTO dw.DimGender (GenderKey, Gender, SortOrder) VALUES (0, N'Unknown', 99);
        SET IDENTITY_INSERT dw.DimGender OFF;
    END;

    INSERT INTO dw.DimGender (Gender, SortOrder)
    SELECT v.Val, v.SortOrder
    FROM (VALUES
        (N'Male', 1),
        (N'Female', 2),
        (N'Non-binary', 3),
        (N'Prefer not to say', 4)
    ) AS v (Val, SortOrder)
    WHERE NOT EXISTS (SELECT 1 FROM dw.DimGender d WHERE d.Gender = v.Val);

    INSERT INTO dw.DimGender (Gender, SortOrder)
    SELECT DISTINCT c.Gender, 50
    FROM stg.Employee_Clean_Stage c
    WHERE c.Gender IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dw.DimGender d WHERE d.Gender = c.Gender);

    /* ---- DimWorkLocation ---- */
    IF NOT EXISTS (SELECT 1 FROM dw.DimWorkLocation WHERE WorkLocationKey = 0)
    BEGIN
        SET IDENTITY_INSERT dw.DimWorkLocation ON;
        INSERT INTO dw.DimWorkLocation (WorkLocationKey, WorkLocation, SortOrder) VALUES (0, N'Unknown', 99);
        SET IDENTITY_INSERT dw.DimWorkLocation OFF;
    END;

    INSERT INTO dw.DimWorkLocation (WorkLocation, SortOrder)
    SELECT v.Val, v.SortOrder
    FROM (VALUES
        (N'Onsite', 1),
        (N'Hybrid', 2),
        (N'Remote', 3)
    ) AS v (Val, SortOrder)
    WHERE NOT EXISTS (SELECT 1 FROM dw.DimWorkLocation d WHERE d.WorkLocation = v.Val);

    INSERT INTO dw.DimWorkLocation (WorkLocation, SortOrder)
    SELECT DISTINCT c.Work_Location, 50
    FROM stg.Employee_Clean_Stage c
    WHERE c.Work_Location IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dw.DimWorkLocation d WHERE d.WorkLocation = c.Work_Location);

    /* ---- DimRegion ---- */
    IF NOT EXISTS (SELECT 1 FROM dw.DimRegion WHERE RegionKey = 0)
    BEGIN
        SET IDENTITY_INSERT dw.DimRegion ON;
        INSERT INTO dw.DimRegion (RegionKey, Region, SortOrder) VALUES (0, N'Unknown', 99);
        SET IDENTITY_INSERT dw.DimRegion OFF;
    END;

    INSERT INTO dw.DimRegion (Region, SortOrder)
    SELECT v.Val, v.SortOrder
    FROM (VALUES
        (N'Africa', 1),
        (N'Asia', 2),
        (N'Europe', 3),
        (N'North America', 4),
        (N'Oceania', 5),
        (N'South America', 6)
    ) AS v (Val, SortOrder)
    WHERE NOT EXISTS (SELECT 1 FROM dw.DimRegion d WHERE d.Region = v.Val);

    INSERT INTO dw.DimRegion (Region, SortOrder)
    SELECT DISTINCT c.Region, 50
    FROM stg.Employee_Clean_Stage c
    WHERE c.Region IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dw.DimRegion d WHERE d.Region = c.Region);

    /* ---- DimStressLevel ---- */
    IF NOT EXISTS (SELECT 1 FROM dw.DimStressLevel WHERE StressLevelKey = 0)
    BEGIN
        SET IDENTITY_INSERT dw.DimStressLevel ON;
        INSERT INTO dw.DimStressLevel (StressLevelKey, StressLevel, SortOrder) VALUES (0, N'Unknown', 99);
        SET IDENTITY_INSERT dw.DimStressLevel OFF;
    END;

    INSERT INTO dw.DimStressLevel (StressLevel, SortOrder)
    SELECT v.Val, v.SortOrder
    FROM (VALUES
        (N'Low', 1),
        (N'Medium', 2),
        (N'High', 3)
    ) AS v (Val, SortOrder)
    WHERE NOT EXISTS (SELECT 1 FROM dw.DimStressLevel d WHERE d.StressLevel = v.Val);

    INSERT INTO dw.DimStressLevel (StressLevel, SortOrder)
    SELECT DISTINCT c.Stress_Level, 50
    FROM stg.Employee_Clean_Stage c
    WHERE c.Stress_Level IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dw.DimStressLevel d WHERE d.StressLevel = c.Stress_Level);

    /* ---- DimSleepQuality ---- */
    IF NOT EXISTS (SELECT 1 FROM dw.DimSleepQuality WHERE SleepQualityKey = 0)
    BEGIN
        SET IDENTITY_INSERT dw.DimSleepQuality ON;
        INSERT INTO dw.DimSleepQuality (SleepQualityKey, SleepQuality, SortOrder) VALUES (0, N'Unknown', 99);
        SET IDENTITY_INSERT dw.DimSleepQuality OFF;
    END;

    INSERT INTO dw.DimSleepQuality (SleepQuality, SortOrder)
    SELECT v.Val, v.SortOrder
    FROM (VALUES
        (N'Poor', 1),
        (N'Average', 2),
        (N'Good', 3)
    ) AS v (Val, SortOrder)
    WHERE NOT EXISTS (SELECT 1 FROM dw.DimSleepQuality d WHERE d.SleepQuality = v.Val);

    INSERT INTO dw.DimSleepQuality (SleepQuality, SortOrder)
    SELECT DISTINCT c.Sleep_Quality, 50
    FROM stg.Employee_Clean_Stage c
    WHERE c.Sleep_Quality IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dw.DimSleepQuality d WHERE d.SleepQuality = c.Sleep_Quality);

    /* ---- DimPhysicalActivity ---- */
    IF NOT EXISTS (SELECT 1 FROM dw.DimPhysicalActivity WHERE PhysicalActivityKey = 0)
    BEGIN
        SET IDENTITY_INSERT dw.DimPhysicalActivity ON;
        INSERT INTO dw.DimPhysicalActivity (PhysicalActivityKey, PhysicalActivity, SortOrder) VALUES (0, N'Unknown', 99);
        SET IDENTITY_INSERT dw.DimPhysicalActivity OFF;
    END;

    INSERT INTO dw.DimPhysicalActivity (PhysicalActivity, SortOrder)
    SELECT v.Val, v.SortOrder
    FROM (VALUES
        (N'None', 1),
        (N'Weekly', 2),
        (N'Daily', 3)
    ) AS v (Val, SortOrder)
    WHERE NOT EXISTS (SELECT 1 FROM dw.DimPhysicalActivity d WHERE d.PhysicalActivity = v.Val);

    INSERT INTO dw.DimPhysicalActivity (PhysicalActivity, SortOrder)
    SELECT DISTINCT c.Physical_Activity, 50
    FROM stg.Employee_Clean_Stage c
    WHERE c.Physical_Activity IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dw.DimPhysicalActivity d WHERE d.PhysicalActivity = c.Physical_Activity);

    /* ---- DimSatisfaction ---- */
    IF NOT EXISTS (SELECT 1 FROM dw.DimSatisfaction WHERE SatisfactionKey = 0)
    BEGIN
        SET IDENTITY_INSERT dw.DimSatisfaction ON;
        INSERT INTO dw.DimSatisfaction (SatisfactionKey, Satisfaction, SortOrder) VALUES (0, N'Unknown', 99);
        SET IDENTITY_INSERT dw.DimSatisfaction OFF;
    END;

    INSERT INTO dw.DimSatisfaction (Satisfaction, SortOrder)
    SELECT v.Val, v.SortOrder
    FROM (VALUES
        (N'Unsatisfied', 1),
        (N'Neutral', 2),
        (N'Satisfied', 3)
    ) AS v (Val, SortOrder)
    WHERE NOT EXISTS (SELECT 1 FROM dw.DimSatisfaction d WHERE d.Satisfaction = v.Val);

    INSERT INTO dw.DimSatisfaction (Satisfaction, SortOrder)
    SELECT DISTINCT c.Satisfaction_with_Work, 50
    FROM stg.Employee_Clean_Stage c
    WHERE c.Satisfaction_with_Work IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dw.DimSatisfaction d WHERE d.Satisfaction = c.Satisfaction_with_Work);

    /* ---- DimProductivityChange ---- */
    IF NOT EXISTS (SELECT 1 FROM dw.DimProductivityChange WHERE ProductivityChangeKey = 0)
    BEGIN
        SET IDENTITY_INSERT dw.DimProductivityChange ON;
        INSERT INTO dw.DimProductivityChange (ProductivityChangeKey, ProductivityChange, SortOrder) VALUES (0, N'Unknown', 99);
        SET IDENTITY_INSERT dw.DimProductivityChange OFF;
    END;

    INSERT INTO dw.DimProductivityChange (ProductivityChange, SortOrder)
    SELECT v.Val, v.SortOrder
    FROM (VALUES
        (N'Decrease', 1),
        (N'No Change', 2),
        (N'Increase', 3)
    ) AS v (Val, SortOrder)
    WHERE NOT EXISTS (SELECT 1 FROM dw.DimProductivityChange d WHERE d.ProductivityChange = v.Val);

    INSERT INTO dw.DimProductivityChange (ProductivityChange, SortOrder)
    SELECT DISTINCT c.Productivity_Change, 50
    FROM stg.Employee_Clean_Stage c
    WHERE c.Productivity_Change IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dw.DimProductivityChange d WHERE d.ProductivityChange = c.Productivity_Change);

    /* ---- DimResourceAccess ---- */
    IF NOT EXISTS (SELECT 1 FROM dw.DimResourceAccess WHERE ResourceAccessKey = 0)
    BEGIN
        SET IDENTITY_INSERT dw.DimResourceAccess ON;
        INSERT INTO dw.DimResourceAccess (ResourceAccessKey, ResourceAccess, SortOrder) VALUES (0, N'Unknown', 99);
        SET IDENTITY_INSERT dw.DimResourceAccess OFF;
    END;

    INSERT INTO dw.DimResourceAccess (ResourceAccess, SortOrder)
    SELECT v.Val, v.SortOrder
    FROM (VALUES
        (N'Yes', 1),
        (N'No', 2)
    ) AS v (Val, SortOrder)
    WHERE NOT EXISTS (SELECT 1 FROM dw.DimResourceAccess d WHERE d.ResourceAccess = v.Val);

    INSERT INTO dw.DimResourceAccess (ResourceAccess, SortOrder)
    SELECT DISTINCT c.Access_to_Mental_Health_Resources, 50
    FROM stg.Employee_Clean_Stage c
    WHERE c.Access_to_Mental_Health_Resources IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dw.DimResourceAccess d WHERE d.ResourceAccess = c.Access_to_Mental_Health_Resources);

    COMMIT TRANSACTION;
END;
GO

/* ===============================================================
   2. LOAD FACT (full reload)
   =============================================================== */
CREATE OR ALTER PROCEDURE dw.usp_Load_Fact
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @RowsLoaded INT;

    BEGIN TRANSACTION;

    TRUNCATE TABLE dw.FactEmployeeWellbeing;

    INSERT INTO dw.FactEmployeeWellbeing
    (
        Employee_ID,
        GenderKey, AgeGroupKey, JobRoleKey, WorkLocationKey, RegionKey,
        StressLevelKey, SleepQualityKey, PhysicalActivityKey, SatisfactionKey,
        ProductivityChangeKey, ResourceAccessKey,
        Age, YearsOfExperience, HoursWorkedPerWeek, VirtualMeetings,
        WorkLifeBalanceRating, SocialIsolationRating,
        Industry,
        MentalHealthCondition, IsMentalHealthBad,
        SourceSystem, RawRowID
    )
    SELECT
        c.Employee_ID,
        ISNULL(g.GenderKey, 0),
        ISNULL(ag.AgeGroupKey, 0),
        ISNULL(j.JobRoleKey, 0),
        ISNULL(wl.WorkLocationKey, 0),
        ISNULL(r.RegionKey, 0),
        ISNULL(s.StressLevelKey, 0),
        ISNULL(sq.SleepQualityKey, 0),
        ISNULL(pa.PhysicalActivityKey, 0),
        ISNULL(sat.SatisfactionKey, 0),
        ISNULL(pc.ProductivityChangeKey, 0),
        ISNULL(ra.ResourceAccessKey, 0),
        c.Age,
        c.Years_of_Experience,
        c.Hours_Worked_Per_Week,
        c.Number_of_Virtual_Meetings,
        c.Work_Life_Balance_Rating,
        c.Social_Isolation_Rating,
        c.Industry,
        ISNULL(c.Mental_Health_Condition, N'Unknown'),
        CASE WHEN c.Mental_Health_Condition = N'Bad' THEN 1 ELSE 0 END,
        c.SourceSystem,
        c.RawRowID
    FROM stg.Employee_Clean_Stage AS c
    LEFT JOIN dw.DimGender             AS g   ON g.Gender               = c.Gender
    LEFT JOIN dw.DimAgeGroup           AS ag  ON c.Age BETWEEN ag.MinAge AND ag.MaxAge
    LEFT JOIN dw.DimJobRole            AS j   ON j.JobRole              = c.Job_Role
    LEFT JOIN dw.DimWorkLocation       AS wl  ON wl.WorkLocation        = c.Work_Location
    LEFT JOIN dw.DimRegion             AS r   ON r.Region               = c.Region
    LEFT JOIN dw.DimStressLevel        AS s   ON s.StressLevel          = c.Stress_Level
    LEFT JOIN dw.DimSleepQuality       AS sq  ON sq.SleepQuality        = c.Sleep_Quality
    LEFT JOIN dw.DimPhysicalActivity   AS pa  ON pa.PhysicalActivity    = c.Physical_Activity
    LEFT JOIN dw.DimSatisfaction       AS sat ON sat.Satisfaction       = c.Satisfaction_with_Work
    LEFT JOIN dw.DimProductivityChange AS pc  ON pc.ProductivityChange  = c.Productivity_Change
    LEFT JOIN dw.DimResourceAccess     AS ra  ON ra.ResourceAccess      = c.Access_to_Mental_Health_Resources;

    SET @RowsLoaded = @@ROWCOUNT;

    COMMIT TRANSACTION;

    SELECT @RowsLoaded AS FactRowsLoaded;
END;
GO

/* ===============================================================
   3. VALIDATE LOAD (fails the SSIS task if something is wrong)
   =============================================================== */
CREATE OR ALTER PROCEDURE dw.usp_Validate_Load
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @CleanRows INT = (SELECT COUNT(*) FROM stg.Employee_Clean_Stage);
    DECLARE @FactRows  INT = (SELECT COUNT(*) FROM dw.FactEmployeeWellbeing);

    IF @FactRows = 0
        THROW 50100, 'Validation failed: the fact table is empty.', 1;

    IF @FactRows <> @CleanRows
        THROW 50101, 'Validation failed: fact row count does not match stg.Employee_Clean_Stage.', 1;

    DECLARE @FactBad  INT = (SELECT SUM(CAST(IsMentalHealthBad AS INT)) FROM dw.FactEmployeeWellbeing);
    DECLARE @CleanBad INT = (SELECT COUNT(*) FROM stg.Employee_Clean_Stage WHERE Mental_Health_Condition = N'Bad');

    IF ISNULL(@FactBad, -1) <> @CleanBad
        THROW 50102, 'Validation failed: Bad mental-health count differs between fact and clean stage.', 1;

    -- A value that exists in the clean data but landed on the Unknown key = failed lookup
    IF EXISTS (
        SELECT 1
        FROM dw.FactEmployeeWellbeing f
        JOIN stg.Employee_Clean_Stage c ON c.RawRowID = f.RawRowID
        WHERE (f.GenderKey             = 0 AND c.Gender                            IS NOT NULL)
           OR (f.AgeGroupKey           = 0 AND c.Age                               IS NOT NULL)
           OR (f.JobRoleKey            = 0 AND c.Job_Role                          IS NOT NULL)
           OR (f.WorkLocationKey       = 0 AND c.Work_Location                     IS NOT NULL)
           OR (f.RegionKey             = 0 AND c.Region                            IS NOT NULL)
           OR (f.StressLevelKey        = 0 AND c.Stress_Level                      IS NOT NULL)
           OR (f.SleepQualityKey       = 0 AND c.Sleep_Quality                     IS NOT NULL)
           OR (f.PhysicalActivityKey   = 0 AND c.Physical_Activity                 IS NOT NULL)
           OR (f.SatisfactionKey       = 0 AND c.Satisfaction_with_Work            IS NOT NULL)
           OR (f.ProductivityChangeKey = 0 AND c.Productivity_Change               IS NOT NULL)
           OR (f.ResourceAccessKey     = 0 AND c.Access_to_Mental_Health_Resources IS NOT NULL)
    )
        THROW 50103, 'Validation failed: a known value was mapped to the Unknown key (dimension lookup failed).', 1;

    SELECT N'PASS' AS ValidationResult, @FactRows AS FactRows;
END;
GO

PRINT 'dw.usp_Load_Dimensions, dw.usp_Load_Fact and dw.usp_Validate_Load created/updated.';
GO
