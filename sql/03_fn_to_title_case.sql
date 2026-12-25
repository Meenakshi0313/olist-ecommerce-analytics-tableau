/*
===============================================================================
Function: gold.fn_to_title_case
Purpose:  Normalizes whitespace and converts text to Title Case (capitalizing
          after spaces, hyphens, apostrophes, and slashes) for Gold views.
===============================================================================
*/
USE olist_analytics;
GO

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'gold')
    EXEC('CREATE SCHEMA gold');
GO

CREATE OR ALTER FUNCTION gold.fn_to_title_case (@input NVARCHAR(255))
RETURNS NVARCHAR(255)
AS
BEGIN
    IF @input IS NULL RETURN NULL;

    DECLARE @result NVARCHAR(255) = LTRIM(RTRIM(LOWER(@input)));
    WHILE CHARINDEX(N'  ', @result) > 0
        SET @result = REPLACE(@result, N'  ', N' ');

    DECLARE @i INT = 1;
    DECLARE @len INT = LEN(@result);
    DECLARE @char NCHAR(1);
    DECLARE @prev NCHAR(1) = N' ';

    WHILE @i <= @len
    BEGIN
        SET @char = SUBSTRING(@result, @i, 1);
        IF @prev IN (N' ', N'-', N'''', N'/')
            SET @result = STUFF(@result, @i, 1, UPPER(@char));
        SET @prev = @char;
        SET @i += 1;
    END

    RETURN @result;
END;
GO
