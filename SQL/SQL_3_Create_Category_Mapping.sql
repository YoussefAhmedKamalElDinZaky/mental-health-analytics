/* =========================================================
   PURPOSE: Create category normalization reference table
   ========================================================= */

USE WorkplaceMentalHealthDW;
GO

-- Create reference schema
IF SCHEMA_ID(N'ref') IS NULL
BEGIN
    EXEC(N'CREATE SCHEMA ref AUTHORIZATION dbo;');
END;
GO

-- Create category mapping table
IF OBJECT_ID(N'ref.CategoryMapping', 'U') IS NULL
BEGIN
    CREATE TABLE ref.CategoryMapping
    (
        MappingID INT IDENTITY(1,1) PRIMARY KEY,

        ColumnName NVARCHAR(128) NOT NULL,

        -- Stored as lowercase and trimmed text
        NormalizedValue NVARCHAR(100) NOT NULL,

        -- Approved final category
        CanonicalValue NVARCHAR(100) NOT NULL,

        MappingType NVARCHAR(20) NOT NULL,

        MappingNotes NVARCHAR(250) NULL,

        CreatedAtUtc DATETIME2(0) NOT NULL
            CONSTRAINT DF_CategoryMapping_CreatedAt
            DEFAULT SYSUTCDATETIME(),

        CONSTRAINT UQ_CategoryMapping
            UNIQUE (ColumnName, NormalizedValue),

        CONSTRAINT CK_CategoryMapping_Type
            CHECK (
                MappingType IN
                ('Canonical', 'Spelling', 'Alias')
            )
    );
END;
GO

-- Verify creation
SELECT *
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'ref'
  AND TABLE_NAME = 'CategoryMapping';
GO