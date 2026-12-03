
USE WorkplaceMentalHealthDW;
GO

IF OBJECT_ID(N'stg.Employee_Clean_Stage', N'U') IS NULL
BEGIN
    CREATE TABLE stg.Employee_Clean_Stage
    (
        CleanRowID BIGINT IDENTITY(1,1) NOT NULL,
        RawRowID BIGINT NOT NULL,

        Employee_ID NVARCHAR(20) NOT NULL,
        Age INT NULL,
        Gender NVARCHAR(30) NULL,
        Job_Role NVARCHAR(100) NULL,
        Industry NVARCHAR(50) NULL,
        Years_of_Experience INT NULL,
        Work_Location NVARCHAR(20) NULL,
        Hours_Worked_Per_Week INT NULL,
        Number_of_Virtual_Meetings INT NULL,
        Work_Life_Balance_Rating TINYINT NULL,
        Stress_Level NVARCHAR(10) NULL,
        Mental_Health_Condition NVARCHAR(10) NULL,
        Access_to_Mental_Health_Resources NVARCHAR(10) NULL,
        Productivity_Change NVARCHAR(20) NULL,
        Social_Isolation_Rating TINYINT NULL,
        Satisfaction_with_Work NVARCHAR(20) NULL,
        Physical_Activity NVARCHAR(20) NULL,
        Sleep_Quality NVARCHAR(20) NULL,
        Region NVARCHAR(50) NULL,

        SourceSystem NVARCHAR(10) NOT NULL,

        CleanedAtUtc DATETIME2(0) NOT NULL
            CONSTRAINT DF_Employee_Clean_Stage_CleanedAtUtc
            DEFAULT SYSUTCDATETIME(),

        CONSTRAINT PK_Employee_Clean_Stage
            PRIMARY KEY (CleanRowID),

        CONSTRAINT UQ_Employee_Clean_Stage_RawRowID
            UNIQUE (RawRowID)
    );

    PRINT 'Clean staging table created successfully.';
END
ELSE
BEGIN
    PRINT 'Clean staging table already exists. No changes made.';
END;
GO

SELECT
    COUNT(*) AS CurrentCleanStageRows
FROM stg.Employee_Clean_Stage;
GO
