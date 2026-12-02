-- =========================================================================
-- MavenTech Sales Pipeline Analytics: SQL
-- =========================================================================
-- Author : Sahil Bhowad
-- Tool : SQL Server (SSMS)
-- Script : 03_clean.sql
-- Purpose :
--	1. Build the clean schema tables FROM the raw stg tables (stg is not changed).
--	2. Fixing data types of the columns 
-- Missing values mean 'not given' so they become NULL and are never set to 0.
-- =========================================================================

USE maventech_crm ;
GO

DROP TABLE IF EXISTS clean.sales_pipeline
DROP TABLE IF EXISTS clean.accounts
DROP TABLE IF EXISTS clean.products
DROP TABLE IF EXISTS clean.sales_teams
GO


-- -------------------------------------------------------------------------
-- clean.products
-- -------------------------------------------------------------------------

CREATE TABLE clean.products (
	product VARCHAR(200) PRIMARY KEY,
	series VARCHAR(50),
	sales_price DECIMAL(10,2)
);

INSERT INTO clean.products (product, series, sales_price)
SELECT
	LTRIM(RTRIM(product)),
	LTRIM(RTRIM(series)),
	TRY_CONVERT(DECIMAL(10,2), NULLIF(LTRIM(RTRIM(sales_price)),''))
FROM stg.products
;

-- -------------------------------------------------------------------------
-- clean.sales_teams
-- -------------------------------------------------------------------------
CREATE TABLE clean.sales_teams (
	sales_agent VARCHAR(100) PRIMARY KEY,
	manager VARCHAR(100),
	regional_office VARCHAR(50)
);

INSERT INTO clean.sales_teams (sales_agent, manager, regional_office)
SELECT
	NULLIF(LTRIM(RTRIM(sales_agent)),''),
	NULLIF(LTRIM(RTRIM(manager)),''),
	NULLIF(LTRIM(RTRIM(regional_office)),'')
FROM stg.sales_teams
;

-- -------------------------------------------------------------------------
-- clean.accounts
-- -------------------------------------------------------------------------
CREATE TABLE clean.accounts (
	account VARCHAR(100) PRIMARY KEY,
	sector VARCHAR(50),
	year_established INT,
	revenue DECIMAL(10,2),
	employees INT,
	office_location VARCHAR(50),
	subsidiary_of  VARCHAR(100)
);

INSERT INTO clean.accounts (account, sector, year_established, revenue, employees, office_location, subsidiary_of)
SELECT
	NULLIF(LTRIM(RTRIM(account)),''),
	CASE LOWER(LTRIM(RTRIM(sector)))
		WHEN 'technolgy' THEN 'technology'
		ELSE NULLIF(LOWER(LTRIM(RTRIM(sector))),'')
		END,
	TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(year_established)),'')),
	TRY_CONVERT(DECIMAL(10,2), NULLIF(LTRIM(RTRIM(revenue)),'')),
	TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(employees)),'')),
	NULLIF(LTRIM(RTRIM(office_location)),''),
	NULLIF(LTRIM(RTRIM(subsidiary_of)),'')
FROM stg.accounts
;


-- -------------------------------------------------------------------------
-- clean.sales_pipeline  (the future fact table)
-- -------------------------------------------------------------------------

CREATE TABLE clean.sales_pipeline (
	opportunity_id VARCHAR(50) PRIMARY KEY,
	sales_agent VARCHAR(100),
	product VARCHAR(100),
	account VARCHAR(100),
	deal_stage VARCHAR(50),
	engage_date DATE,
	close_date DATE,
	close_value DECIMAL(10,2)
);

INSERT INTO clean.sales_pipeline (opportunity_id, sales_agent, product, account, deal_stage, engage_date, close_date, close_value)
SELECT 
	NULLIF(LTRIM(RTRIM(opportunity_id)),''),
	NULLIF(LTRIM(RTRIM(sales_agent)),''),
	CASE WHEN LTRIM(RTRIM(product)) = 'GTXPro' THEN 'GTX Pro' ELSE NULLIF(LTRIM(RTRIM(product)),'') END,
	NULLIF(LTRIM(RTRIM(account)),''),
	NULLIF(LTRIM(RTRIM(deal_stage)),''),
	TRY_CONVERT(DATE, NULLIF(LTRIM(RTRIM(engage_date)),'')),
	TRY_CONVERT(DATE, NULLIF(LTRIM(RTRIM(close_date)),'')),
	TRY_CONVERT(DECIMAL(10,2), NULLIF(LTRIM(RTRIM(close_value)),''))
FROM stg.sales_pipeline
;


-- Questions:

-- -------------------------------------------------------------------------
-- Did any rows get lost during cleaning?
-- -------------------------------------------------------------------------

SELECT 
	'accounts' AS table_name,
	(SELECT COUNT(*) FROM stg.accounts) AS stg_rows,
	(SELECT COUNT(*) FROM clean.accounts) AS clean_rows
UNION ALL
SELECT 'products', (SELECT COUNT(*) FROM stg.products) AS stg_rows, (SELECT COUNT(*) FROM clean.products) AS clean_rows
UNION ALL
SELECT 'sales_teams', (SELECT COUNT(*) FROM stg.sales_teams) AS stg_rows, (SELECT COUNT(*) FROM clean.sales_teams) AS clean_rows
UNION ALL
SELECT 'sales_pipeline', (SELECT COUNT(*) FROM stg.sales_pipeline) AS stg_rows, (SELECT COUNT(*) FROM clean.sales_pipeline) AS clean_rows
;


-- -------------------------------------------------------------------------
-- Is the 'GTXPro' spelling gone?
-- -------------------------------------------------------------------------

SELECT 
	COUNT(*) rows_with_gtxpro
FROM clean.sales_pipeline
WHERE product = 'GTXPro'
;