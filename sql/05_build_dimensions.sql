-- =========================================================================
-- MavenTech Sales Pipeline Analytics: SQL
-- =========================================================================
-- Author : Sahil Bhowad
-- Tool : SQL Server (SSMS)
-- Script : 05_build_dimensions.sql
-- Purpose :
--	Build the 4 dimension tables of the star schema in the dw schema.
--	Each dimension gets a numeric surrogate key (product_key, agent_key,
--	account_key, date_key). The fact table (script 06) stores these numbers
--	instead of text names, so a spelling difference can never break a join.
--	  dw.dim_products, dw.dim_agents, dw.dim_accounts, dw.dim_date
-- =========================================================================

USE maventech_crm ;
GO

DROP TABLE IF EXISTS dw.fact_opportunity
DROP TABLE IF EXISTS dw.dim_products
DROP TABLE IF EXISTS dw.dim_accounts
DROP TABLE IF EXISTS dw.dim_agents
DROP TABLE IF EXISTS dw.dim_date
GO

-- -------------------------------------------------------------------------
-- dim_products
-- -------------------------------------------------------------------------

CREATE TABLE dw.dim_products (
	product_key INT IDENTITY(1,1) PRIMARY KEY,
	product_name VARCHAR(100),
	series VARCHAR(50),
	list_price DECIMAL(10,2)
);

INSERT INTO dw.dim_products(product_name, series, list_price)
SELECT product, series, sales_price
FROM clean.products
;


-- -------------------------------------------------------------------------
-- dim_accounts
-- -------------------------------------------------------------------------

CREATE TABLE dw.dim_accounts(
	account_key INT IDENTITY(1,1) PRIMARY KEY,
	account_name VARCHAR(100),
	sector VARCHAR(50),
	year_established INT,
	revenue DECIMAL(12,2),
	employees INT,
	office_location VARCHAR(50),
	subsidiary_of  VARCHAR(100),
	is_subsidiary SMALLINT,
	employee_size_bucket VARCHAR(100)
);

INSERT INTO dw.dim_accounts(account_name, sector, year_established, revenue, employees, 
	office_location, subsidiary_of, is_subsidiary, employee_size_bucket)
SELECT account, sector, year_established, revenue, employees, 
	office_location, subsidiary_of, is_subsidiary, employee_size_bucket
FROM clean.accounts
;


-- -------------------------------------------------------------------------
-- dim_agent(agent + manger + regional_office)
-- -------------------------------------------------------------------------

CREATE TABLE dw.dim_agents (
	agent_key INT IDENTITY(1,1) PRIMARY KEY,
	agent_name VARCHAR(50),
	manager VARCHAR(50),
	regional_office VARCHAR(20)
);

INSERT INTO dw.dim_agents(agent_name, manager, regional_office)
SELECT sales_agent, manager, regional_office
FROM clean.sales_teams
;


-- -------------------------------------------------------------------------
-- dim_date
-- -------------------------------------------------------------------------

CREATE TABLE dw.dim_date(
	date_key INT NOT NULL PRIMARY KEY,
	full_date DATE NOT NULL UNIQUE,
	year_num SMALLINT,
	month_num TINYINT,
	month_name VARCHAR(10),
	day_num TINYINT,
	weekday_name VARCHAR(10)
);

DECLARE @start DATE ;
DECLARE @end DATE ;

SELECT
	@start = DATEFROMPARTS(YEAR(MIN(d)), 1, 1),
	@end = DATEFROMPARTS(YEAR(MAX(d)), 12, 31)
FROM (
	SELECT engage_date AS d FROM clean.sales_pipeline
	UNION ALL
	SELECT close_date FROM clean.sales_pipeline
) AS all_dates
;

WITH dates AS (
	SELECT @start as full_date
	UNION ALL
	SELECT DATEADD(DAY, 1, full_date)
	FROM dates
	WHERE full_date < @end
)
INSERT INTO dw.dim_date (date_key, full_date, year_num, month_num, month_name, day_num, weekday_name)
SELECT
	YEAR(full_date) * 10000 + MONTH(full_date) * 100 + DAY(full_date),
	full_date,
	YEAR(full_date),
	MONTH(full_date),
	DATENAME(MONTH,full_date),
	DAY(full_date),
	DATENAME(WEEKDAY, full_date)
FROM dates
OPTION(MAXRECURSION 0)
;

-- -------------------------------------------------------------------------
-- How many rows does each dimension have?
-- -------------------------------------------------------------------------

SELECT 'dim_products' AS table_name, COUNT(*) AS total_rows FROM dw.dim_products
UNION ALL
SELECT 'dim_accounts', COUNT(*) FROM dw.dim_accounts
UNION ALL
SELECT 'dim_agents', COUNT(*) FROM dw.dim_agents
UNION ALL
SELECT 'dim_date', COUNT(*) FROM dw.dim_date
;


-- -------------------------------------------------------------------------
-- Does the date table cover every date used in the pipeline?
-- -------------------------------------------------------------------------

SELECT
	MIN(full_date) AS first_date,
	MAX(full_date) AS last_date,
	COUNT(*) AS days
FROM dw.dim_date
;