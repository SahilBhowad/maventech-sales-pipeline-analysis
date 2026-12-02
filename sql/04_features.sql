-- =========================================================================
-- MavenTech Sales Pipeline Analytics: SQL
-- =========================================================================
-- Author : Sahil Bhowad
-- Tool : SQL Server (SSMS)
-- Script : 04_features.sql
-- Purpose :
--	Feature engineering: add new calculated columns to the CLEAN tables
--	using ALTER TABLE and UPDATE.
--	Features:
--	  accounts       : is_subsidiary, employee_size_bucket (Small/Medium/Large)
--	  sales_pipeline : is_won, is_lost, is_open, sales_cycle_days, discount_pct
-- =========================================================================

USE maventech_crm ;
GO

-- -------------------------------------------------------------------------
-- accounts: is_subsidiary and employee_size_bucket
-- -------------------------------------------------------------------------

-- Subsidiary flag
	ALTER TABLE clean.accounts ADD is_subsidiary TINYINT, employee_size_bucket VARCHAR(20) ;
GO

UPDATE clean.accounts
	SET is_subsidiary = CASE WHEN subsidiary_of IS NOT NULL THEN 1 ELSE 0 END
;

-- Employee size bucket
WITH tiles AS(
	SELECT
		account,
		NTILE(3) OVER (ORDER BY employees, account) AS size_group
	FROM clean.accounts
	WHERE employees IS NOT NULL
)
UPDATE a
	SET employee_size_bucket = CASE 
		WHEN t.size_group = 1 THEN 'Small'
		WHEN t.size_group = 2 THEN 'Medium'
		ELSE 'Large'
	END
FROM clean.accounts AS a
JOIN tiles AS t 
ON a.account = t.account
;


-- -------------------------------------------------------------------------
-- sales_pipeline: deal-level features
-- -------------------------------------------------------------------------

--	  sales_pipeline : is_won, is_lost, is_open, sales_cycle_days, discount_pct

ALTER TABLE clean.sales_pipeline 
	ADD 
	is_won TINYINT,
	is_lost TINYINT,
	is_open TINYINT,
	sales_cycle_days INT,
	discount_pct DECIMAL(5,1)
;
GO

UPDATE sp
	SET 
	is_won = CASE WHEN sp.deal_stage = 'Won' THEN 1 ELSE 0 END,
	is_lost = CASE WHEN sp.deal_stage = 'Lost' THEN 1 ELSE 0 END,
	is_open = CASE WHEN sp.deal_stage IN ('Prospecting', 'Engaging') THEN 1 ELSE 0 END,
	sales_cycle_days = DATEDIFF(DAY, sp.engage_date, sp.close_date),
	discount_pct = CASE 
                           WHEN sp.deal_stage = 'Won'
                           THEN CAST(100.0 * (p.sales_price - sp.close_value) / NULLIF(p.sales_price, 0) AS DECIMAL(5,1))
                           ELSE NULL 
                       END
FROM clean.sales_pipeline AS sp
LEFT JOIN clean.products AS p
ON sp.product = p.product
;


-- Overview:

-- -------------------------------------------------------------------------
-- 1. How are accounts spread across the size buckets?
-- -------------------------------------------------------------------------

SELECT
	employee_size_bucket,
	COUNT(*) total_accounts
FROM clean.accounts
GROUP BY employee_size_bucket
;

-- Insight: -- Accounts are split evenly across Small (29), Medium (28), and Large (28) with zero NULLs.


-- -------------------------------------------------------------------------
-- 2. Do the deal features make sense?
-- -------------------------------------------------------------------------

SELECT
	SUM(is_won) AS won_deals,
	SUM(is_lost) AS lost_deals,
	SUM(is_open) AS open_deals,
	CAST(AVG(CAST(sales_cycle_days AS DECIMAL(10,2))) AS DECIMAL(10,1)) AS avg_cycle_days,
	CAST(AVG(discount_pct) AS DECIMAL(10,1)) AS avg_discount_pct 
FROM clean.sales_pipeline
;

-- Insight: Flags cover all 8,800 deals (4,238 won, 2,473 lost, 2,089 open) with a 47.0-day avg cycle and 0.4% avg discount.


-- -------------------------------------------------------------------------
-- 3. Are there any impossible values?
-- -------------------------------------------------------------------------

SELECT
	SUM(CASE WHEN sales_cycle_days < 0 THEN 1 ELSE 0 END) AS negative_cycle_days,
	SUM(CASE WHEN is_won = 1 AND close_value IS NULL THEN 1 ELSE 0 END) AS won_without_value
FROM clean.sales_pipeline
;

-- Insight: Zero negative cycle days and zero won deals missing close_value.