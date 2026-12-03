/* ================================================================
   PROJECT: Workplace Mental Health Analytics
   FILE: SQL_06_Create_Dedup_Procedure.sql
   PURPOSE:
     1. Create stg.Employee_Rejected (audit of rows removed as duplicates).
     2. Create stg.usp_Deduplicate_Clean_Stage, called by the SSIS package
        Clean_Employee_Data.dtsx (task SQL_Deduplicate_Employees) after the
        data flow has loaded stg.Employee_Clean_Stage.

   DEDUPLICATION RULE (agreed by the team):
     For every Employee_ID keep exactly ONE row:
       1. the most complete version (fewest NULL attributes after cleaning);
       2. on a tie, the version loaded first (lowest RawRowID).
     Every other row is moved to stg.Employee_Rejected with a reason.

   SAFE TO RE-EXECUTE:
     - Table is created only if missing; procedure uses CREATE OR ALTER.
     - Running the procedure twice removes nothing the second time.
   ================================================================ */

USE WorkplaceMentalHealthDW;
GO

IF OBJECT_ID(N'stg.Employee_Clean_Stage', N'U') IS NULL
    THROW 50020, 'stg.Employee_Clean_Stage does not exist. Run SQL_5_Create_Clean_Stage.sql first.', 1;
GO

/* ---------------------------------------------------------------
   1. Rejected-rows audit table
   --------------------------------------------------------------- */
IF OBJECT_ID(N'stg.Employee_Rejected', N'U') IS NULL
BEGIN
    CREATE TABLE stg.Employee_Rejected
    (
        RejectedRowID     BIGINT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Employee_Rejected PRIMARY KEY,
        RawRowID          BIGINT        NOT NULL,   -- join to stg.Employee_Raw_Integrated for the full row
        Employee_ID       NVARCHAR(20)  NOT NULL,
        SourceSystem      NVARCHAR(10)  NOT NULL,
        MissingFieldCount INT           NOT NULL,
        KeptRawRowID      BIGINT        NOT NULL,   -- the version that was kept instead
        RejectReason      NVARCHAR(100) NOT NULL,
        RejectedAtUtc     DATETIME2(0)  NOT NULL
            CONSTRAINT DF_Employee_Rejected_RejectedAtUtc DEFAULT SYSUTCDATETIME()
    );
    PRINT 'stg.Employee_Rejected created.';
END;
GO

/* ---------------------------------------------------------------
   2. Deduplication procedure
   --------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE stg.usp_Deduplicate_Clean_Stage
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF OBJECT_ID(N'tempdb..#Ranked') IS NOT NULL DROP TABLE #Ranked;

    -- Score every row by how many of its 18 attributes are NULL,
    -- then rank the versions of each Employee_ID.
    SELECT
        c.*,
        m.MissingFieldCount,
        ROW_NUMBER() OVER (
            PARTITION BY c.Employee_ID
            ORDER BY m.MissingFieldCount ASC, c.RawRowID ASC
        ) AS VersionRank
    INTO #Ranked
    FROM stg.Employee_Clean_Stage AS c
    CROSS APPLY
    (
        SELECT MissingFieldCount =
              IIF(c.Age                               IS NULL, 1, 0)
            + IIF(c.Gender                            IS NULL, 1, 0)
            + IIF(c.Job_Role                          IS NULL, 1, 0)
            + IIF(c.Industry                          IS NULL, 1, 0)
            + IIF(c.Years_of_Experience               IS NULL, 1, 0)
            + IIF(c.Work_Location                     IS NULL, 1, 0)
            + IIF(c.Hours_Worked_Per_Week             IS NULL, 1, 0)
            + IIF(c.Number_of_Virtual_Meetings        IS NULL, 1, 0)
            + IIF(c.Work_Life_Balance_Rating          IS NULL, 1, 0)
            + IIF(c.Stress_Level                      IS NULL, 1, 0)
            + IIF(c.Mental_Health_Condition           IS NULL, 1, 0)
            + IIF(c.Access_to_Mental_Health_Resources IS NULL, 1, 0)
            + IIF(c.Productivity_Change               IS NULL, 1, 0)
            + IIF(c.Social_Isolation_Rating           IS NULL, 1, 0)
            + IIF(c.Satisfaction_with_Work            IS NULL, 1, 0)
            + IIF(c.Physical_Activity                 IS NULL, 1, 0)
            + IIF(c.Sleep_Quality                     IS NULL, 1, 0)
            + IIF(c.Region                            IS NULL, 1, 0)
    ) AS m;

    BEGIN TRANSACTION;

        INSERT INTO stg.Employee_Rejected
            (RawRowID, Employee_ID, SourceSystem, MissingFieldCount, KeptRawRowID, RejectReason)
        SELECT
            r.RawRowID,
            r.Employee_ID,
            r.SourceSystem,
            r.MissingFieldCount,
            k.RawRowID,
            CASE
                -- INTERSECT treats NULL = NULL as equal, so this is a true "identical" test
                WHEN EXISTS (
                    SELECT r.Age, r.Gender, r.Job_Role, r.Industry, r.Years_of_Experience,
                           r.Work_Location, r.Hours_Worked_Per_Week, r.Number_of_Virtual_Meetings,
                           r.Work_Life_Balance_Rating, r.Stress_Level, r.Mental_Health_Condition,
                           r.Access_to_Mental_Health_Resources, r.Productivity_Change,
                           r.Social_Isolation_Rating, r.Satisfaction_with_Work,
                           r.Physical_Activity, r.Sleep_Quality, r.Region
                    INTERSECT
                    SELECT k.Age, k.Gender, k.Job_Role, k.Industry, k.Years_of_Experience,
                           k.Work_Location, k.Hours_Worked_Per_Week, k.Number_of_Virtual_Meetings,
                           k.Work_Life_Balance_Rating, k.Stress_Level, k.Mental_Health_Condition,
                           k.Access_to_Mental_Health_Resources, k.Productivity_Change,
                           k.Social_Isolation_Rating, k.Satisfaction_with_Work,
                           k.Physical_Activity, k.Sleep_Quality, k.Region
                )
                THEN N'Duplicate - identical to kept row after cleaning'
                ELSE N'Duplicate - conflicting values; kept the more complete version'
            END
        FROM #Ranked AS r
        INNER JOIN #Ranked AS k
            ON  k.Employee_ID = r.Employee_ID
            AND k.VersionRank = 1
        WHERE r.VersionRank > 1;

        DELETE c
        FROM stg.Employee_Clean_Stage AS c
        INNER JOIN #Ranked AS r
            ON r.CleanRowID = c.CleanRowID
        WHERE r.VersionRank > 1;

    COMMIT TRANSACTION;

    -- Summary (visible when run from SSMS)
    SELECT RejectReason, COUNT(*) AS RowsRemoved
    FROM stg.Employee_Rejected
    GROUP BY RejectReason;

    SELECT COUNT(*) AS RemainingCleanRows
    FROM stg.Employee_Clean_Stage;
END;
GO

PRINT 'stg.usp_Deduplicate_Clean_Stage created/updated.';
GO
