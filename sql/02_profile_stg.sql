-- =========================================================================
-- MavenTech Sales Pipeline Analytics: SQL
-- =========================================================================
-- Author : Sahil Bhowad
-- Tool : SQL Server (SSMS)
-- Script : 02_profile_stg.sql
-- Purpose :
--	Look at the raw data BEFORE cleaning. Every query here is read-only.
--	The results tell us what 03_clean.sql has to fix.
-- Note : stg columns are text, so TRY_CONVERT is used to test the data types.
-- =========================================================================

USE maventech_crm ;
GO


-- =========================================================================
-- 1. sales_pipeline (column by column)
-- =========================================================================

-- -------------------------------------------------------------------------
-- 1.1 opportunity_id: rows, duplicates, missing values, length, extra spaces
-- -------------------------------------------------------------------------

SELECT
	COUNT(*) AS total_rows,
	COUNT(DISTINCT opportunity_id) AS distinct_ids,
	COUNT(*) - COUNT(DISTINCT opportunity_id) AS duplicates,
	SUM(CASE WHEN NULLIF(LTRIM(RTRIM(opportunity_id)),'') IS NULL THEN 1 ELSE 0 END) AS missing_values,
	MIN(LEN(opportunity_id)) AS min_length,
	MAX(LEN(opportunity_id)) AS max_length,
	SUM(CASE WHEN DATALENGTH(opportunity_id) <> DATALENGTH(LTRIM(RTRIM(opportunity_id))) THEN 1 ELSE  0 END) AS rows_with_extra_spaces
FROM stg.sales_pipeline
;

-- Insight: opportunity_id has 8,800 rows with 8,800 distinct values, 0 duplicates, 0 missing values, fixed length 8, and 0 extra spaces.
-- Action: None.


-- -------------------------------------------------------------------------
-- 1.2 sales_agent: extra spaces and match against sales_teams
-- -------------------------------------------------------------------------

-- Check Extra spaces
SELECT
	SUM(CASE WHEN DATALENGTH(sales_agent) <> DATALENGTH(LTRIM(RTRIM(sales_agent))) THEN 1 ELSE 0 END) AS extra_spaces
FROM stg.sales_pipeline
;

-- Check Match against sales_teams
SELECT
	sp.sales_agent,
	COUNT(*) AS total_deals,
	CASE WHEN st.sales_agent IS NULL THEN 'Not Matched' ELSE 'Matched' END AS match_status
FROM stg.sales_pipeline AS sp
LEFT JOIN stg.sales_teamS AS st
	ON LTRIM(RTRIM(sp.sales_agent)) = LTRIM(RTRIM(st.sales_agent))
GROUP BY sp.sales_agent , st.sales_agent
ORDER BY match_status DESC, sales_agent
;

-- Insight: sales_agent has 0 extra spaces, no missing values, and all 30 agents match stg.sales_teams.
-- Action: None.


-- -------------------------------------------------------------------------
-- 1.3 product: extra spaces and match against products
-- -------------------------------------------------------------------------

-- Check Extra spaces
SELECT
	SUM(CASE WHEN DATALENGTH(product) <> DATALENGTH(LTRIM(RTRIM(product))) THEN 1 ELSE 0 END) AS extra_spaces
FROM stg.sales_pipeline
;

-- Check Match against products
SELECT
	sp.product,
	COUNT(*) AS total_deals,
	CASE WHEN p.product IS NULL THEN 'Not Matched' ELSE 'Matched' END AS match_status
FROM stg.sales_pipeline AS sp
LEFT JOIN stg.products AS p
	ON LTRIM(RTRIM(sp.product)) = LTRIM(RTRIM(p.product))
GROUP BY sp.product, p.product
ORDER BY match_status DESC, sp.product
;

-- Insight: product has 0 extra spaces, and 6 of 7 pipeline products match stg.products while 'GTXPro' (1,480 deals) is 'Not Matched' (missing space).
-- Action: Standardize 'GTXPro' -> 'GTX Pro'.


-- -------------------------------------------------------------------------
-- 1.4 account: extra spaces and match against accounts (missing accounts skipped)
-- -------------------------------------------------------------------------

-- Check Extra spaces
SELECT
	SUM(CASE WHEN DATALENGTH(account) <> DATALENGTH(LTRIM(RTRIM(account))) THEN 1 ELSE 0 END) AS extra_spaces
FROM stg.sales_pipeline
;	

-- Check Match against accounts
SELECT
	sp.account,
	COUNT(*) AS total_deals,
	CASE WHEN a.account IS NULL THEN 'Not Matched' ELSE 'Matched' END AS match_status
FROM stg.sales_pipeline AS sp
LEFT JOIN stg.accounts AS a
	ON LTRIM(RTRIM(sp.account)) = LTRIM(RTRIM(a.account))
WHERE NULLIF(LTRIM(RTRIM(sp.account)),'') IS NOT NULL
GROUP BY sp.account,a.account
ORDER BY match_status DESC, sp.account
;

-- Insight: account has 0 extra spaces, and when missing/blank accounts are skipped, all non-blank account names match stg.accounts.
-- Action: None for matching; keep missing accounts as NULL in 03_clean.


-- -------------------------------------------------------------------------
-- 1.5 deal_stage: distinct values, and spacing or letter-case variants
-- -------------------------------------------------------------------------

-- Check Extra spaces and letter-case variants
SELECT
	SUM(CASE WHEN DATALENGTH(deal_stage) <> DATALENGTH(LTRIM(RTRIM(deal_stage))) THEN 1 ELSE 0 END) AS extra_spaces,
	COUNT(DISTINCT  deal_stage COLLATE Latin1_General_CS_AS) AS exact_distict_count,
	COUNT(DISTINCT LOWER(LTRIM(RTRIM(deal_stage)))) AS normalize_distict_count
FROM stg.sales_pipeline
;	

-- Check Distinct values and deal distribution
SELECT
    deal_stage,
    COUNT(*) AS total_deals
FROM stg.sales_pipeline
GROUP BY deal_stage
ORDER BY total_deals DESC
;

-- Insight: deal_stage has 0 extra spaces, no missing values, and 4 clean distinct stages with consistent casing (Won: 4,238, Lost: 2,473, Engaging: 1,589, Prospecting: 500).
-- Action: None.


-- -------------------------------------------------------------------------
-- 1.6 engage_date and close_date: missing values, bad formats, range, order
-- -------------------------------------------------------------------------

SELECT
	SUM(CASE WHEN NULLIF(LTRIM(RTRIM(engage_date)),'') IS NULL THEN 1 ELSE 0 END) AS missing_engage_dates,
	SUM(CASE WHEN NULLIF(LTRIM(RTRIM(engage_date)),'') IS NOT NULL
	AND TRY_CONVERT(DATE, engage_date) IS NULL THEN 1 ELSE 0 END) AS bad_engage_dates,
	MIN(TRY_CONVERT(DATE, engage_date)) AS min_engage_date,
	MAX(TRY_CONVERT(DATE, engage_date)) AS max_engage_date,
	SUM(CASE WHEN NULLIF(LTRIM(RTRIM(close_date)),'') IS NULL THEN 1 ELSE 0 END) AS missing_close_dates,
	SUM(CASE WHEN NULLIF(LTRIM(RTRIM(close_date)),'') IS NOT NULL
	AND TRY_CONVERT(DATE, close_date) IS NULL THEN 1 ELSE 0 END) AS bad_close_dates,
	MIN(TRY_CONVERT(DATE, close_date)) AS min_close_date,
	MAX(TRY_CONVERT(DATE, close_date)) AS max_close_date,
	SUM(CASE WHEN TRY_CONVERT(DATE, close_date) < TRY_CONVERT(DATE, engage_date) THEN 1 ELSE 0 END) AS close_before_engage
FROM stg.sales_pipeline
;	

-- Insight: Both date columns have 0 bad formats and 0 order errors (close_before_engage = 0). 
-- engage_date ranges from 2016-10-20 to 2017-12-27 with 500 missing rows, and 
-- close_date ranges from 2017-03-01 to 2017-12-31 with 2,089 missing rows.
-- Action: Convert engage_date and close_date to datatype DATE in 03_clean.


-- -------------------------------------------------------------------------
-- 1.7 close_value: missing values, range
-- -------------------------------------------------------------------------

SELECT
	SUM(CASE WHEN NULLIF(close_value, '') IS NULL THEN 1 ELSE 0 END) AS missing_values,
	MIN(TRY_CONVERT(DECIMAL(10,2), close_value)) AS min_close_value,
	MAX(TRY_CONVERT(DECIMAL(10,2), close_value)) AS max_close_value
FROM stg.sales_pipeline
;

-- Insight: close_value has 2,089 missing values. and ranges from 0 to 30,288 with no negative value.
-- Action: Convert close_value to DECIMAL(10,2) in 03_clean.


-- -------------------------------------------------------------------------
-- 1.8 Which missing values belong to which deal stage? (the business rule behind the missing values)
-- -------------------------------------------------------------------------

SELECT
	deal_stage,
	COUNT(*) AS total_deals,
	SUM(CASE WHEN NULLIF(LTRIM(RTRIM(account)),'') IS NULL THEN 1 ELSE 0 END) AS missing_acccount_values,
	SUM(CASE WHEN NULLIF(LTRIM(RTRIM(engage_date)),'') IS NULL THEN 1 ELSE 0 END) AS missing_engage_dates,
	SUM(CASE WHEN NULLIF(LTRIM(RTRIM(close_date)),'') IS NULL THEN 1 ELSE 0 END) AS missing_close_dates,
	SUM(CASE WHEN NULLIF(close_value, '') IS NULL THEN 1 ELSE 0 END) AS missing_values
FROM stg.sales_pipeline
GROUP BY deal_stage
ORDER BY total_deals DESC
;

-- Insight: Closed deals (Won: 4,238; Lost: 2,473) have 0 missing values. 
-- Missing close_date and close_value happen only in Engaging (1,589) and Prospecting (500), 
-- missing engage_date only in Prospecting (500), and missing account only in Engaging (1,088) and Prospecting (337).
-- Action: Keep expected NULLs for open deals in 03_clean.


-- =========================================================================
--  2. accounts (column by column)
-- =========================================================================

-- -------------------------------------------------------------------------
-- 2.1 account: duplicates, missing values, extra spaces
-- -------------------------------------------------------------------------

SELECT
	COUNT(*) as total_accounts,
	COUNT(DISTINCT account) AS distinct_accounts,
	COUNT(*) - COUNT(DISTINCT account) AS duplicates,
	SUM(CASE WHEN NULLIF(LTRIM(RTRIM(account)),'') IS NULL THEN 1 ELSE 0 END) AS missing_accounts,
	SUM(CASE WHEN DATALENGTH(account) <> DATALENGTH(LTRIM(RTRIM(account))) THEN 1 ELSE 0 END) AS extra_spaces_rows
FROM stg.accounts
;

-- Insight: All 85 rows in stg.accounts have unique account names with 0 duplicates, 0 missing values, and 0 leading/trailing spaces.
-- Action: None.


-- -------------------------------------------------------------------------
-- 2.2 sector: distinct values (typos, different spellings)
-- -------------------------------------------------------------------------

SELECT
	sector, COUNT(*) AS total_accounts
FROM stg.accounts
GROUP BY sector
ORDER BY sector
;

-- Insight: 10 distinct sectors covering all 85 accounts; 'technolgy' (12 rows) is a typo for 'technology'.
-- Action: Standardize 'technolgy' to 'technology' in 03_clean.


-- -------------------------------------------------------------------------
-- 2.3 year_established, revenue, employees: Missing values and ranges
-- -------------------------------------------------------------------------

SELECT
	SUM(CASE WHEN TRY_CONVERT(INT, year_established) IS NULL THEN 1 ELSE 0 END) AS missing_year,
	MIN(TRY_CONVERT(INT, year_established)) AS min_year,
	MAX(TRY_CONVERT(INT, year_established)) AS max_year,
	SUM(CASE WHEN TRY_CONVERT(DECIMAL(10,2), revenue) IS NULL THEN 1 ELSE 0 END) AS missing_revenue,
	MIN(TRY_CONVERT(DECIMAL(10,2), revenue)) AS min_revenue,
	MAX(TRY_CONVERT(DECIMAL(10,2), revenue)) AS max_revenue,
	SUM(CASE WHEN TRY_CONVERT(INT, employees) IS NULL THEN 1 ELSE 0 END) AS missing_employees,
	MIN(TRY_CONVERT(INT, employees)) AS min_employees,
	MAX(TRY_CONVERT(INT, employees)) AS max_employees
FROM stg.accounts
;

-- Insight: Zero missing or unconverted values across year_established, revenue, and employees.
-- Action: Cast year_established and employees to INT and revenue to DECIMAL(10,2) in 03_clean.


-- -------------------------------------------------------------------------
-- 2.4 office_location: distinct values
-- -------------------------------------------------------------------------

SELECT
	DISTINCT office_location
FROM stg.accounts
ORDER BY office_location
;

-- Insight: 15 distinct office_location country values in consistent Title Case with no obvious typos or missing values visible.
-- Action: None.


-- -------------------------------------------------------------------------
-- 2.5 subsidiary_of: does every parent exist in accounts?
-- -------------------------------------------------------------------------

SELECT DISTINCT
	LTRIM(RTRIM(subsidiary_of)) AS subsidiary_of
FROM stg.accounts
WHERE NULLIF(LTRIM(RTRIM(subsidiary_of)),'') IS NOT NULL
		AND LTRIM(RTRIM(subsidiary_of)) 
		NOT IN (SELECT DISTINCT LTRIM(RTRIM(account))
				FROM stg.accounts)
;

-- Insight: Yes — 0 rows returned, which means every parent company in subsidiary_of exists in the account column.
-- Action: None.


-- =========================================================================
-- 3. products (column by column)
-- =========================================================================

-- -------------------------------------------------------------------------
-- 3.1 product and series: duplicates, extra spaces, distinct series
-- -------------------------------------------------------------------------

SELECT
	COUNT(*) AS total_rows,
	COUNT(DISTINCT product) AS distinct_products,
	COUNT(*) - COUNT(DISTINCT product) AS duplicates,
	SUM(CASE WHEN DATALENGTH(product) <> DATALENGTH(LTRIM(RTRIM(product))) THEN 1 ELSE 0 END) AS extra_spaces,
	COUNT(DISTINCT series) AS distinct_series
FROM stg.products
;

--product count by series
SELECT
	series,
	COUNT(*) as total_products
FROM stg.products
GROUP BY series
ORDER BY series
;

-- Insight: All 7 products are unique with 0 duplicates and 0 extra spaces, grouped cleanly into 3 series (GTX: 4, MG: 2, GTK: 1).
-- Action: None.


-- -------------------------------------------------------------------------
-- 3.2 sales_price: missing price and range
-- -------------------------------------------------------------------------

SELECT
	SUM(CASE WHEN NULLIF(LTRIM(RTRIM(sales_price)),'') IS NULL THEN 1 ELSE 0 END) AS missing_price,
	MIN(TRY_CONVERT(DECIMAL(10,2),sales_price)) AS min_price,
	MAX(TRY_CONVERT(DECIMAL(10,2),sales_price)) AS max_price
FROM stg.products
;

-- Insight: 0 missing sales_price values; prices range cleanly from 55.00 to 26768.
-- Action: Cast sales_price to DECIMAL(10,2) in 03_clean).


-- =========================================================================
-- SECTION 4: sales_teams (column by column)
-- =========================================================================

-- -------------------------------------------------------------------------
-- 4.1 sales_agent: duplicates, missing values, extra spaces
-- -------------------------------------------------------------------------

SELECT
	COUNT(*) - COUNT(DISTINCT sales_agent) AS duplicates,
	SUM(CASE WHEN NULLIF(LTRIM(RTRIM(sales_agent)),'') IS NULL THEN 1 ELSE 0 END) AS missing_agents,
	SUM(CASE WHEN DATALENGTH(sales_agent) <> DATALENGTH(LTRIM(RTRIM(sales_agent))) THEN 1 ELSE 0 END) AS extra_spaces
FROM stg.sales_teams
;

-- Insight: sales_teams have 0 missing with no duplicates and no extra spaces.
-- Action: None.


-- -------------------------------------------------------------------------
-- 4.2 manager and regional_office: distinct values, and does each manager sit in one region?
-- -------------------------------------------------------------------------

--Regional Office
SELECT
	regional_office,
	COUNT(*) AS total_agents
FROM stg.sales_teams
GROUP BY regional_office
ORDER BY total_agents DESC
;

--Manager
SELECT
	manager,
	COUNT(*) AS total_agents,
	COUNT(DISTINCT regional_office) AS regions_covered
FROM stg.sales_teams
GROUP BY manager
ORDER BY manager
;

-- Insight: 3 regional offices (East: 12, West: 12, Central: 11) and 6 managers
-- Every manager sits in only 1 region.
-- Action: None.


-- =========================================================================
-- 5. cross-table business checks
-- =========================================================================

-- -------------------------------------------------------------------------
-- For Won deals, is close_value below, equal to, or above the list price?
-- -------------------------------------------------------------------------


WITH won AS(
	SELECT
		TRY_CONVERT(DECIMAL(10,2), sp.close_value) AS close_value,
		TRY_CONVERT(DECIMAL(10,2), p.sales_price) AS sales_price
	FROM stg.sales_pipeline AS sp
	LEFT JOIN stg.products AS p
	ON CASE WHEN LTRIM(RTRIM(sp.product)) = 'GTXPro' THEN 'GTX Pro' ELSE  LTRIM(RTRIM(sp.product)) END 
	= LTRIM(RTRIM(p.product))
	WHERE deal_stage = 'Won' 
)
SELECT
	COUNT(*) AS total_won_deals,
	SUM(CASE WHEN close_value < sales_price THEN 1 ELSE 0 END) AS below_list_price,
	SUM(CASE WHEN close_value = sales_price THEN 1 ELSE 0 END) AS at_list_price,
	SUM(CASE WHEN close_value > sales_price THEN 1 ELSE 0 END) AS above_list_price
FROM won
;

-- Insight: Out of 4,238 Won deals, 2,133 closed below list price, 2,040 above, and only 65 at list price.