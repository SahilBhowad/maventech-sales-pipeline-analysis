-- =========================================================================
-- MavenTech Sales Pipeline Analytics: SQL
-- =========================================================================
-- Author : Sahil Bhowad
-- Tool : SQL Server (SSMS)
-- Script : 07_validation.sql
-- Purpose :
--	Prove that no data was lost or changed wrongly between the CSV files,
--	stg, clean and the dw star schema. Each check compares an expected value
--	with an actual value and shows PASS or FAIL.
-- =========================================================================

USE maventech_crm ;
GO

-- Questions:-

-- -------------------------------------------------------------------------
-- Q1. Do all validation checks pass?
-- -------------------------------------------------------------------------

WITH checks AS (
	-- 1-4: raw tables match the CSV files
	SELECT 1 AS check_no, 'stg.accounts rows = CSV rows' AS check_name,
		CAST(85 AS DECIMAL(18,2)) AS expected, CAST((SELECT COUNT(*) FROM stg.accounts) AS DECIMAL(18,2)) AS actual
	UNION ALL
	SELECT 2, 'stg.products rows = CSV rows', 7, (SELECT COUNT(*) FROM stg.products)
	UNION ALL
	SELECT 3, 'stg.sales_teams rows = CSV rows', 35, (SELECT COUNT(*) FROM stg.sales_teams)
	UNION ALL
	SELECT 4, 'stg.sales_pipeline rows = CSV rows', 8800, (SELECT COUNT(*) FROM stg.sales_pipeline)

	-- 5-8: clean tables lost no rows
	UNION ALL
	SELECT 5, 'clean.accounts rows = stg rows',
		(SELECT COUNT(*) FROM stg.accounts), (SELECT COUNT(*) FROM clean.accounts)
	UNION ALL
	SELECT 6, 'clean.products rows = stg rows',
		(SELECT COUNT(*) FROM stg.products), (SELECT COUNT(*) FROM clean.products)
	UNION ALL
	SELECT 7, 'clean.sales_teams rows = stg rows',
		(SELECT COUNT(*) FROM stg.sales_teams), (SELECT COUNT(*) FROM clean.sales_teams)
	UNION ALL
	SELECT 8, 'clean.sales_pipeline rows = stg rows',
		(SELECT COUNT(*) FROM stg.sales_pipeline), (SELECT COUNT(*) FROM clean.sales_pipeline)

	-- 9-12: dw tables lost no rows
	UNION ALL
	SELECT 9, 'dim_products rows = clean.products rows',
		(SELECT COUNT(*) FROM clean.products), (SELECT COUNT(*) FROM dw.dim_products)
	UNION ALL
	SELECT 10, 'dim_accounts rows = clean.accounts rows',
		(SELECT COUNT(*) FROM clean.accounts), (SELECT COUNT(*) FROM dw.dim_accounts)
	UNION ALL
	SELECT 11, 'dim_agents rows = clean.sales_teams rows',
		(SELECT COUNT(*) FROM clean.sales_teams), (SELECT COUNT(*) FROM dw.dim_agents)
	UNION ALL
	SELECT 12, 'fact rows = clean.sales_pipeline rows',
		(SELECT COUNT(*) FROM clean.sales_pipeline), (SELECT COUNT(*) FROM dw.fact_opportunity)

	-- 13-18: keys in the fact table
	UNION ALL
	SELECT 13, 'Duplicate opportunity_id in fact',
		0, (SELECT COUNT(*) - COUNT(DISTINCT opportunity_id) FROM dw.fact_opportunity)
	UNION ALL
	SELECT 14, 'Fact rows with NULL product_key',
		0, (SELECT COUNT(*) FROM dw.fact_opportunity WHERE product_key IS NULL)
	UNION ALL
	SELECT 15, 'Fact rows with NULL agent_key',
		0, (SELECT COUNT(*) FROM dw.fact_opportunity WHERE agent_key IS NULL)
	UNION ALL
	SELECT 16, 'NULL account_key = missing accounts in clean',
		(SELECT COUNT(*) FROM clean.sales_pipeline WHERE account IS NULL),
		(SELECT COUNT(*) FROM dw.fact_opportunity WHERE account_key IS NULL)
	UNION ALL
	SELECT 17, 'NULL engage_date_key = missing engage dates in clean',
		(SELECT COUNT(*) FROM clean.sales_pipeline WHERE engage_date IS NULL),
		(SELECT COUNT(*) FROM dw.fact_opportunity WHERE engage_date_key IS NULL)
	UNION ALL
	SELECT 18, 'NULL close_date_key = missing close dates in clean',
		(SELECT COUNT(*) FROM clean.sales_pipeline WHERE close_date IS NULL),
		(SELECT COUNT(*) FROM dw.fact_opportunity WHERE close_date_key IS NULL)

	-- 19-21: money and deal counts reconcile
	UNION ALL
	SELECT 19, 'Total close_value: stg (typed) = fact',
		(SELECT SUM(TRY_CONVERT(DECIMAL(18,2), NULLIF(LTRIM(RTRIM(close_value)), ''))) FROM stg.sales_pipeline),
		(SELECT SUM(close_value) FROM dw.fact_opportunity)
	UNION ALL
	SELECT 20, 'Won revenue: clean = fact',
		(SELECT SUM(close_value) FROM clean.sales_pipeline WHERE deal_stage = 'Won'),
		(SELECT SUM(close_value) FROM dw.fact_opportunity WHERE is_won = 1)
	UNION ALL
	SELECT 21, 'Won + Lost + Open deals = all deals',
		(SELECT COUNT(*) FROM dw.fact_opportunity),
		(SELECT SUM(is_won) + SUM(is_lost) + SUM(is_open) FROM dw.fact_opportunity)

	-- 22-25: cleaning and business rules
	UNION ALL
	SELECT 22, 'Rows still spelled GTXPro in clean',
		0, (SELECT COUNT(*) FROM clean.sales_pipeline WHERE product = 'GTXPro')
	UNION ALL
	SELECT 23, 'Negative sales_cycle_days in fact',
		0, (SELECT COUNT(*) FROM dw.fact_opportunity WHERE sales_cycle_days < 0)
	UNION ALL
	SELECT 24, 'Won deals without close_value',
		0, (SELECT COUNT(*) FROM dw.fact_opportunity WHERE is_won = 1 AND close_value IS NULL)
	UNION ALL
	SELECT 25, 'Won or Lost deals without a close date',
		0, (SELECT COUNT(*) FROM dw.fact_opportunity WHERE (is_won = 1 OR is_lost = 1) AND close_date_key IS NULL)
)
SELECT
	check_no,
	check_name,
	expected,
	actual,
	CASE WHEN expected = actual THEN 'PASS' ELSE 'FAIL' END AS status
FROM checks
ORDER BY check_no
;

-- Insight: All 25 data validation checks PASS-confirming zero data loss across staging, clean, and star schema layers.