-- =========================================================================
-- MavenTech Sales Pipeline Analytics: SQL
-- =========================================================================
-- Author : Sahil Bhowad
-- Tool : SQL Server (SSMS)
-- Script : 01_load_stg.sql
-- Purpose :
--	1. Create the raw (staging) tables in the stg schema.
--	2. Load the 4 CSV files exactly as they are, with every column as text.
--	3. Check that the row counts match the files.
-- stg is the untouched raw copy. We NEVER run UPDATE or DELETE on it.
-- =========================================================================

USE maventech_crm ;
GO

DROP TABLE IF EXISTS stg.accounts ;
DROP TABLE IF EXISTS stg.products ;
DROP TABLE IF EXISTS stg.sales_teams ;
DROP TABLE IF EXISTS stg.sales_pipeline ;
GO

CREATE TABLE stg.accounts(
	account VARCHAR(200),
	sector VARCHAR(200),
	year_established VARCHAR(200),
	revenue VARCHAR(200),
	employees VARCHAR(200),
	office_location VARCHAR(200),
	subsidiary_of  VARCHAR(200)
);

CREATE TABLE stg.products(
	product VARCHAR(200),
	series VARCHAR(200),
	sales_price VARCHAR(200)
);

CREATE TABLE stg.sales_teams(
	sales_agent VARCHAR(200),
	manager VARCHAR(200),
	regional_office VARCHAR(200)
);

CREATE TABLE stg.sales_pipeline(
	opportunity_id VARCHAR(200),
	sales_agent VARCHAR(200),
	product VARCHAR(200),
	account VARCHAR(200),
	deal_stage VARCHAR(200),
	engage_date VARCHAR(200),
	close_date VARCHAR(200),
	close_value VARCHAR(200)
);


-- Load the CSV files, (CHANGE THE PATH to your folder)

BULK INSERT stg.accounts
FROM 'C:\maventech-sales-pipeline-sql\data\raw\accounts.csv'
WITH (FORMAT = 'csv', FIRSTROW = 2, FIELDQUOTE = '"', CODEPAGE= '65001', TABLOCK) ;

BULK INSERT stg.products
FROM 'C:\maventech-sales-pipeline-sql\data\raw\products.csv'
WITH (FORMAT = 'csv', FIRSTROW = 2, FIELDQUOTE = '"', CODEPAGE= '65001', TABLOCK) ;

BULK INSERT stg.sales_teams
FROM 'C:\maventech-sales-pipeline-sql\data\raw\sales_teams.csv'
WITH (FORMAT = 'csv', FIRSTROW = 2, FIELDQUOTE = '"', CODEPAGE= '65001', TABLOCK) ;

BULK INSERT stg.sales_pipeline
FROM 'C:\maventech-sales-pipeline-sql\data\raw\sales_pipeline.csv'
WITH (FORMAT = 'csv', FIRSTROW = 2, FIELDQUOTE = '"', CODEPAGE= '65001', TABLOCK) ;
GO


-- Verify do row counts match the CSV files?

SELECT 'accounts' AS table_name, COUNT(*) AS row_count ,85 AS expected_rows FROM stg.accounts
UNION ALL
SELECT 'products', COUNT(*), 7 FROM stg.products
UNION ALL
SELECT 'sales_teams', COUNT(*), 35 FROM stg.sales_teams
UNION ALL
SELECT 'sales_pipeline' , COUNT(*), 8800 FROM stg.sales_pipeline
;