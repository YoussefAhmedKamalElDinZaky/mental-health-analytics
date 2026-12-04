/* ================================================================
   PROJECT: Workplace Mental Health Analytics
   FILE: SQL_08_Create_Star_Schema.sql
   PURPOSE:
     Create the data-warehouse layer (schema dw) as a STAR SCHEMA:
       - 1 fact table : dw.FactEmployeeWellbeing (one row per employee)
       - 11 dimensions: Gender, AgeGroup, JobRole, WorkLocation, Region,
                        StressLevel, SleepQuality, PhysicalActivity,
                        Satisfaction, ProductivityChange, ResourceAccess
   DESIGN NOTES:
     - Every dimension has a surrogate key (INT) and a SortOrder so that
       ordinal values (Low/Medium/High ...) sort correctly in Power BI.
     - Key 0 = 'Unknown' member in every dimension. Missing values in the
       clean data are linked to it, so no fact row is lost in a join.
     - No date dimension: the source data has no date column.
     - Industry is kept on the fact (it has a single value, 'IT').
   RUN ORDER: after SQL_06. Safe to re-run (creates only what is missing).
   ================================================================ */

USE WorkplaceMentalHealthDW;
GO

IF SCHEMA_ID(N'dw') IS NULL
    EXEC(N'CREATE SCHEMA dw AUTHORIZATION dbo;');
GO

/* ---------------------------------------------------------------
   DIMENSIONS
   --------------------------------------------------------------- */
IF OBJECT_ID(N'dw.DimGender', N'U') IS NULL
CREATE TABLE dw.DimGender
(
    GenderKey   INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DimGender PRIMARY KEY,
    Gender      NVARCHAR(30)      NOT NULL CONSTRAINT UQ_DimGender UNIQUE,
    SortOrder   TINYINT           NOT NULL
);

IF OBJECT_ID(N'dw.DimAgeGroup', N'U') IS NULL
CREATE TABLE dw.DimAgeGroup
(
    AgeGroupKey INT          NOT NULL CONSTRAINT PK_DimAgeGroup PRIMARY KEY,  -- fixed keys, no IDENTITY
    AgeGroup    NVARCHAR(20) NOT NULL CONSTRAINT UQ_DimAgeGroup UNIQUE,
    MinAge      INT          NULL,
    MaxAge      INT          NULL,
    SortOrder   TINYINT      NOT NULL
);

IF OBJECT_ID(N'dw.DimJobRole', N'U') IS NULL
CREATE TABLE dw.DimJobRole
(
    JobRoleKey  INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DimJobRole PRIMARY KEY,
    JobRole     NVARCHAR(100)     NOT NULL CONSTRAINT UQ_DimJobRole UNIQUE,
    JobFamily   NVARCHAR(30)      NOT NULL,
    SortOrder   TINYINT           NOT NULL
);

IF OBJECT_ID(N'dw.DimWorkLocation', N'U') IS NULL
CREATE TABLE dw.DimWorkLocation
(
    WorkLocationKey INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DimWorkLocation PRIMARY KEY,
    WorkLocation    NVARCHAR(20)      NOT NULL CONSTRAINT UQ_DimWorkLocation UNIQUE,
    SortOrder       TINYINT           NOT NULL
);

IF OBJECT_ID(N'dw.DimRegion', N'U') IS NULL
CREATE TABLE dw.DimRegion
(
    RegionKey   INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DimRegion PRIMARY KEY,
    Region      NVARCHAR(50)      NOT NULL CONSTRAINT UQ_DimRegion UNIQUE,
    SortOrder   TINYINT           NOT NULL
);

IF OBJECT_ID(N'dw.DimStressLevel', N'U') IS NULL
CREATE TABLE dw.DimStressLevel
(
    StressLevelKey INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DimStressLevel PRIMARY KEY,
    StressLevel    NVARCHAR(10)      NOT NULL CONSTRAINT UQ_DimStressLevel UNIQUE,
    SortOrder      TINYINT           NOT NULL
);

IF OBJECT_ID(N'dw.DimSleepQuality', N'U') IS NULL
CREATE TABLE dw.DimSleepQuality
(
    SleepQualityKey INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DimSleepQuality PRIMARY KEY,
    SleepQuality    NVARCHAR(20)      NOT NULL CONSTRAINT UQ_DimSleepQuality UNIQUE,
    SortOrder       TINYINT           NOT NULL
);

IF OBJECT_ID(N'dw.DimPhysicalActivity', N'U') IS NULL
CREATE TABLE dw.DimPhysicalActivity
(
    PhysicalActivityKey INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DimPhysicalActivity PRIMARY KEY,
    PhysicalActivity    NVARCHAR(20)      NOT NULL CONSTRAINT UQ_DimPhysicalActivity UNIQUE,
    SortOrder           TINYINT           NOT NULL
);

IF OBJECT_ID(N'dw.DimSatisfaction', N'U') IS NULL
CREATE TABLE dw.DimSatisfaction
(
    SatisfactionKey INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DimSatisfaction PRIMARY KEY,
    Satisfaction    NVARCHAR(20)      NOT NULL CONSTRAINT UQ_DimSatisfaction UNIQUE,
    SortOrder       TINYINT           NOT NULL
);

IF OBJECT_ID(N'dw.DimProductivityChange', N'U') IS NULL
CREATE TABLE dw.DimProductivityChange
(
    ProductivityChangeKey INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DimProductivityChange PRIMARY KEY,
    ProductivityChange    NVARCHAR(20)      NOT NULL CONSTRAINT UQ_DimProductivityChange UNIQUE,
    SortOrder             TINYINT           NOT NULL
);

IF OBJECT_ID(N'dw.DimResourceAccess', N'U') IS NULL
CREATE TABLE dw.DimResourceAccess
(
    ResourceAccessKey INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DimResourceAccess PRIMARY KEY,
    ResourceAccess    NVARCHAR(10)      NOT NULL CONSTRAINT UQ_DimResourceAccess UNIQUE,
    SortOrder         TINYINT           NOT NULL
);
GO

/* ---------------------------------------------------------------
   FACT
   --------------------------------------------------------------- */
IF OBJECT_ID(N'dw.FactEmployeeWellbeing', N'U') IS NULL
CREATE TABLE dw.FactEmployeeWellbeing
(
    EmployeeWellbeingKey   INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_FactEmployeeWellbeing PRIMARY KEY,
    Employee_ID            NVARCHAR(20) NOT NULL CONSTRAINT UQ_Fact_EmployeeID UNIQUE,

    -- Foreign keys (0 = Unknown)
    GenderKey              INT NOT NULL CONSTRAINT FK_Fact_Gender             FOREIGN KEY REFERENCES dw.DimGender (GenderKey),
    AgeGroupKey            INT NOT NULL CONSTRAINT FK_Fact_AgeGroup           FOREIGN KEY REFERENCES dw.DimAgeGroup (AgeGroupKey),
    JobRoleKey             INT NOT NULL CONSTRAINT FK_Fact_JobRole            FOREIGN KEY REFERENCES dw.DimJobRole (JobRoleKey),
    WorkLocationKey        INT NOT NULL CONSTRAINT FK_Fact_WorkLocation       FOREIGN KEY REFERENCES dw.DimWorkLocation (WorkLocationKey),
    RegionKey              INT NOT NULL CONSTRAINT FK_Fact_Region             FOREIGN KEY REFERENCES dw.DimRegion (RegionKey),
    StressLevelKey         INT NOT NULL CONSTRAINT FK_Fact_StressLevel        FOREIGN KEY REFERENCES dw.DimStressLevel (StressLevelKey),
    SleepQualityKey        INT NOT NULL CONSTRAINT FK_Fact_SleepQuality       FOREIGN KEY REFERENCES dw.DimSleepQuality (SleepQualityKey),
    PhysicalActivityKey    INT NOT NULL CONSTRAINT FK_Fact_PhysicalActivity   FOREIGN KEY REFERENCES dw.DimPhysicalActivity (PhysicalActivityKey),
    SatisfactionKey        INT NOT NULL CONSTRAINT FK_Fact_Satisfaction       FOREIGN KEY REFERENCES dw.DimSatisfaction (SatisfactionKey),
    ProductivityChangeKey  INT NOT NULL CONSTRAINT FK_Fact_ProductivityChange FOREIGN KEY REFERENCES dw.DimProductivityChange (ProductivityChangeKey),
    ResourceAccessKey      INT NOT NULL CONSTRAINT FK_Fact_ResourceAccess     FOREIGN KEY REFERENCES dw.DimResourceAccess (ResourceAccessKey),

    -- Measures (NULL = missing / invalid in the source)
    Age                    INT     NULL,
    YearsOfExperience      INT     NULL,
    HoursWorkedPerWeek     INT     NULL,
    VirtualMeetings        INT     NULL,
    WorkLifeBalanceRating  TINYINT NULL,
    SocialIsolationRating  TINYINT NULL,

    -- Descriptive attribute kept on the fact
    Industry               NVARCHAR(50) NULL,

    -- Target variable (for Power BI and Machine Learning)
    MentalHealthCondition  NVARCHAR(10) NOT NULL,   -- 'Good' / 'Bad'
    IsMentalHealthBad      TINYINT      NOT NULL,   -- 1 = Bad, 0 = Good (easy to SUM / AVERAGE in DAX)

    -- Lineage
    SourceSystem           NVARCHAR(10) NOT NULL,
    RawRowID               BIGINT       NOT NULL,
    LoadedAtUtc            DATETIME2(0) NOT NULL CONSTRAINT DF_Fact_LoadedAtUtc DEFAULT SYSUTCDATETIME()
);
GO

/* ---------------------------------------------------------------
   VERIFY: expected 12 rows (11 dimensions + 1 fact)
   --------------------------------------------------------------- */
SELECT TABLE_SCHEMA, TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'dw' AND TABLE_TYPE = 'BASE TABLE'
ORDER BY CASE WHEN TABLE_NAME LIKE 'Fact%' THEN 0 ELSE 1 END, TABLE_NAME;

-- Expected: 11 foreign keys on the fact
SELECT COUNT(*) AS FactForeignKeys
FROM sys.foreign_keys
WHERE parent_object_id = OBJECT_ID(N'dw.FactEmployeeWellbeing');
GO
