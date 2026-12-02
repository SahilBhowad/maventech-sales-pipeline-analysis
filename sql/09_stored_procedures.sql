-- =========================================================================
-- MavenTech Sales Pipeline Analytics: SQL
-- =========================================================================
-- Author : Sahil Bhowad
-- Tool : SQL Server (SSMS)
-- Script : 09_stored_procedures.sql
-- Purpose :
--	Create 4 stored procedures with parameters in the rpt schema.
--	A stored procedure is a saved query you run with EXEC and can give inputs.
--	  1. usp_agent_performance     agent results, optional agent and date range
--	  2. usp_account_deal_history  every deal for one account
--	  3. usp_manager_scorecard     team results, optional manager and year
--	  4. usp_sector_performance       open deals by stage and age, as of a date
-- =========================================================================

USE maventech_crm ;
GO

-- -------------------------------------------------------------------------
-- Procedure 1: agent performance
-- -------------------------------------------------------------------------

CREATE OR ALTER PROCEDURE rpt.usp_agent_performance
	@agent_name VARCHAR(100) = NULL,
	@start_date DATE = NULL,
	@end_date DATE = NULL
AS
BEGIN
	SET NOCOUNT ON

	IF @start_date IS NOT NULL AND @end_date IS NOT NULL AND @start_date > @end_date
		THROW 50002, 'Start date must be before end date', 1;

	IF @agent_name IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dw.dim_agents WHERE agent_name = @agent_name)
		THROW 50001, 'Agent not found in dw.dim_agents. Check the spelling.', 1;

	SELECT
		ag.agent_name,
		ag.manager,
		ag.regional_office,
		SUM(f.is_won) AS deals_won,
		SUM(f.is_lost) AS deal_lost,
		CAST(SUM(f.is_won) * 100.0 / NULLIF(SUM(f.is_won) + SUM(f.is_lost), 0) AS DECIMAL(5,1)) AS win_rate_pct,
		COALESCE(SUM(CASE WHEN f.is_won =  1 THEN f.close_value END), 0) AS revenue,
		CAST(AVG(CAST(f.sales_cycle_days AS DECIMAL(10,2))) AS DECIMAL(5,0)) AS avg_sales_cycle_days,
		CAST(AVG(CASE WHEN f.is_won = 1 THEN f.discount_pct END) AS DECIMAL(5,1)) AS avg_discount_pct
	FROM dw.fact_opportunity AS f
	LEFT JOIN dw.dim_agents AS ag
		ON f.agent_key = ag.agent_key
	LEFT JOIN dw.dim_date AS d
		ON f.close_date_key = d.date_key
	WHERE (f.is_won = 1 OR f.is_lost =1)
		AND (@agent_name IS NULL OR ag.agent_name = @agent_name)
		AND (@start_date IS NULL OR d.full_date >= @start_date)
		AND (@end_date IS NULL OR d.full_date <= @end_date)
	GROUP BY ag.agent_name, ag.manager, ag.regional_office 
	ORDER BY revenue DESC;
END;
GO


-- -------------------------------------------------------------------------
-- Q1. How did every agent perform over the whole period?
-- -------------------------------------------------------------------------

EXEC rpt.usp_agent_performance ;

-- Insight: Darcel Schlecht leads revenue ($1,153,214; 349 deals won), while Violet Mclelland is lowest ($123,431).
-- Hayden Neloms (70.4%) and Maureen Marcano (70.0%) post the highest win rates without heavy discounting, whereas Lajuana Vencill gives the steepest discount (2.5%) yet has the lowest win rate (55.0%).


-- -------------------------------------------------------------------------
-- Q2. How did one agent perform in a date range?
-- -------------------------------------------------------------------------

EXEC rpt.usp_agent_performance
	@agent_name = 'Darcel Schlecht',
	@start_date = '2017-01-01',
	@end_date = '2017-06-30' ;

-- Insight: In H1 2017, Darcel Schlecht won 140 deals (65.7% win rate) for $422,330.00about 37% of full-year revenue.
-- H1 had a higher win rate (65.7% vs. 63.1%) with minimal discounting (0.2%), while H2 drove the bulk of volume at a faster 45-day cycle.

-- -------------------------------------------------------------------------
-- Procedure 2: deal history of one account
-- -------------------------------------------------------------------------

CREATE OR ALTER PROCEDURE rpt.usp_account_deal_history 
	@account_name VARCHAR(100)
AS
BEGIN
	SET NOCOUNT ON ;

	IF NOT EXISTS (SELECT 1 FROM dw.dim_accounts WHERE account_name = @account_name)
		THROW 50003,'Account not found in dw.dim_accounts, check the spelling', 1 ;

	-- Result 1: who the account is
	SELECT
		a.account_name,
		a.sector,
		a.year_established,
		a.revenue,
		a.employees,
		a.office_location,
		a.subsidiary_of,
		a.employee_size_bucket
	FROM dw.dim_accounts AS a
	WHERE a.account_name = @account_name

	-- Result 2: every deal with this account, newest first
	SELECT
		f.opportunity_id,
		p.product_name,
		ag.agent_name,
		a.account_name,
		f.deal_stage,
		de.full_date AS engage_date,
		dc.full_date AS close_date,
		f.close_value,
		f.sales_cycle_days,
		f.discount_pct
	FROM dw.fact_opportunity AS f
	LEFT JOIN dw.dim_products AS p
		ON f.product_key = p.product_key
	LEFT JOIN dw.dim_agents AS ag
		ON f.agent_key = ag.agent_key
	LEFT JOIN dw.dim_accounts AS a
		ON f.account_key = a.account_key
	LEFT JOIN dw.dim_date AS de
		ON f.engage_date_key = de.date_key
	LEFT JOIN dw.dim_date AS dc
		ON f.close_date_key = dc.date_key
	WHERE a.account_name = @account_name
	ORDER BY COALESCE(dc.full_date, de.full_date) DESC ;
END;
GO

-- -------------------------------------------------------------------------
-- Q3. What has one customer bought, and from whom?
-- -------------------------------------------------------------------------

EXEC rpt.usp_account_deal_history 
	@account_name = 'Isdom' ;

-- Insight: Isdom is a medium-sized medical sector company (est. 2002, US) with $3,178.24 in revenue, 4,540 employees, and 119 total deals recorded.


-- -------------------------------------------------------------------------
-- Procedure 3: manager scorecard
-- -------------------------------------------------------------------------

CREATE OR ALTER PROCEDURE rpt.usp_manager_scorecard
	@manager_name VARCHAR(100) = NULL,
	@close_year SMALLINT = NULL,
	@close_month_num INT = NULL
AS
BEGIN
	SET NOCOUNT ON ;

	IF @manager_name IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dw.dim_agents WHERE manager = @manager_name)
		THROW 50004, 'Manager not found in dw.dim_agents, check the spelling', 1 ;

	IF @close_month_num IS NOT NULL AND (@close_month_num < 1 OR @close_month_num > 12)
		THROW 50005, 'Close month number must between 1 to 12', 1 ;

	-- Result 1: all managers ranked by revenue (so the rank is always fair)
	SELECT
		ag.manager,
		ag.regional_office,
		COUNT(DISTINCT ag.agent_key) AS agent_with_closed_deals,
		SUM(f.is_won) AS deals_won,
		SUM(f.is_lost) AS deals_lost,
		CAST(SUM(f.is_won) * 100.0 / NULLIF(SUM(f.is_won) + SUM(f.is_lost),0) AS DECIMAL(5,1)) AS win_rate_pct,
		SUM(COALESCE(CASE WHEN f.is_won = 1 THEN f.close_value END,0)) AS revenue,
		RANK() OVER (ORDER BY SUM(COALESCE(CASE WHEN f.is_won = 1 THEN f.close_value END,0)) DESC) AS revenue_rank
	FROM dw.fact_opportunity AS f
	LEFT JOIN dw.dim_agents AS ag
		ON f.agent_key = ag.agent_key
	LEFT JOIN dw.dim_date AS dc 
		ON f.close_date_key = dc.date_key
	WHERE (f.is_won = 1 OR is_lost =1 )
		AND (@close_year IS NULL OR dc.year_num = @close_year)
		AND (@close_month_num IS NULL OR dc.month_num = @close_month_num)
	GROUP BY ag.manager, ag.regional_office
	ORDER BY revenue_rank

	-- Result 2: the agents of the chosen manager (only if a manager was given)
	IF @manager_name IS NOT NULL
		SELECT
			ag.agent_name,
			SUM(f.is_won) AS deals_won,
			SUM(f.is_lost) AS deals_lost,
			CAST(SUM(f.is_won) * 100.0 / NULLIF(SUM(f.is_won) + SUM(f.is_lost),0) AS DECIMAL(5,1)) AS win_rate_pct,
			SUM(COALESCE(CASE WHEN f.is_won = 1 THEN f.close_value END,0)) AS revenue,
			RANK() OVER (ORDER BY SUM(COALESCE(CASE WHEN f.is_won = 1 THEN f.close_value END,0)) DESC) AS rank_in_team
		FROM dw.fact_opportunity AS f
		LEFT JOIN dw.dim_agents AS ag
			ON f.agent_key = ag.agent_key
		LEFT JOIN dw.dim_date AS dc 
			ON f.close_date_key = dc.date_key
		WHERE (f.is_won =1 OR f.is_lost = 1)
			AND ag.manager = @manager_name
			AND (@close_year IS NULL OR dc.year_num = @close_year)
			AND (@close_month_num IS NULL OR dc.month_num = @close_month_num)
		GROUP BY ag.agent_name
		ORDER BY rank_in_team
END ;
GO


-- -------------------------------------------------------------------------
-- Q4. Which manager's team leads, and how do one team's agents compare?
-- -------------------------------------------------------------------------

EXEC rpt.usp_manager_scorecard 
	@manager_name = 'Cara Losch', 
	@close_year = 2017,
	@close_month_num = 6 ;  -- Don't provide month to see the whole year performance

-- Insight: In June 2017, Rocco Neubert's team leads in revenue ($302,664.00 across 93 wins), 
-- and within Cara Losch's team, Corliss Cosme ranks #1 in revenue ($50,154.00) while Wilburn Farren ranks last (7,669.00).


-- -------------------------------------------------------------------------
-- Procedure 4: Sector Performance (open deals)
-- -------------------------------------------------------------------------

CREATE OR ALTER PROCEDURE rpt.usp_sector_performance
	@sector_name VARCHAR(50) = NULL,
	@close_year SMALLINT = NULL,
	@close_month_num SMALLINT = NULL
AS
BEGIN
	SET NOCOUNT ON ;

	IF @sector_name IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dw.dim_accounts WHERE sector = @sector_name)
		THROW 50006, 'Sector not exists in dw.dim_accounts', 1 ;

	IF @close_month_num IS NOT NULL AND (@close_month_num < 1 OR @close_month_num > 12)
		THROW 50007, 'Month number should between 1 to 12', 1 ;

	-- Result 1 : all Sectors ranked by revenue (so the rank is always fair)
	SELECT
		a.sector,
		SUM(f.is_won) AS deals_won,
		SUM(f.is_lost) AS deals_lost,
		CAST(SUM(f.is_won) * 100.0 / NULLIF(SUM(f.is_won) + SUM(f.is_lost),0) AS DECIMAL(5,1)) AS win_rate_pct,
		SUM(COALESCE(CASE WHEN f.is_won = 1 THEN f.close_value END,0)) AS revenue,
		CAST(AVG(CASE WHEN f.is_won = 1 THEN f.discount_pct END) AS DECIMAL(5,1)) AS avg_discount_pct,
		RANK() OVER (ORDER BY SUM(COALESCE(CASE WHEN f.is_won = 1 THEN f.close_value END,0)) DESC) AS rank_by_revenue
	FROM dw.fact_opportunity AS f
	LEFT JOIN dw.dim_accounts AS a
		ON f.account_key = a.account_key
	LEFT JOIN dw.dim_date AS dc
		ON f.close_date_key = dc.date_key
	WHERE (f.is_won = 1 OR f.is_lost= 1)
		AND (@close_year IS NULL OR dc.year_num = @close_year)
		AND (@close_month_num IS NULL OR dc.month_num = @close_month_num)
	GROUP BY a.sector
	ORDER BY rank_by_revenue ;

	-- Result 2 : the products within chosen sector (only if a sector was given)
	IF @sector_name IS NOT NULL
		SELECT
			p.product_name,
			SUM(f.is_won) AS deals_won,
			SUM(f.is_lost) AS deals_lost,
			CAST(SUM(f.is_won) * 100.0 / NULLIF(SUM(f.is_won) + SUM(f.is_lost),0) AS DECIMAL(5,1)) AS win_rate_pct,
			SUM(COALESCE(CASE WHEN f.is_won = 1 THEN f.close_value END, 0)) AS revenue,
			CAST(AVG(CASE WHEN f.is_won = 1 THEN f.discount_pct END) AS DECIMAL(5,1)) AS avg_discount_pct,
			RANK() OVER (ORDER BY SUM(COALESCE(CASE WHEN f.is_won = 1 THEN f.close_value END, 0)) DESC) AS rank_by_revenue_within_sector
		FROM dw.fact_opportunity AS f
		LEFT JOIN dw.dim_products AS p
			ON f.product_key = p.product_key
		LEFT JOIN dw.dim_date AS dc
			ON f.close_date_key = dc.date_key
		LEFT JOIN dw.dim_accounts AS a
			ON f.account_key = a.account_key
		WHERE (f.is_won = 1 or f.is_lost = 1)
			AND (@sector_name IS NULL OR a.sector = @sector_name)
			AND (@close_year IS NULL OR dc.year_num = @close_year)
			AND (@close_month_num IS NULL OR dc.month_num = @close_month_num)
		GROUP BY p.product_name
		ORDER BY rank_by_revenue_within_sector;
END;
GO

-- -------------------------------------------------------------------------
-- Q5. Which industry sector leads in revenue, and how do products perform within a chosen sector?
-- -------------------------------------------------------------------------

EXEC rpt.usp_sector_performance
	@sector_name = 'technology',
	@close_year = 2017,
	@close_month_num = NULL ;  -- Leave NULL / omit to view full-year performance

-- Insight: In 2017, Retail leads all sectors in revenue ($1,867,528.00 across 799 wins), 
-- and within the Technology sector, GTX Pro ranks #1 in revenue ($582,026.00) while GTK 500 ranks last (0.00 across 0 wins).