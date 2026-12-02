-- =========================================================================
-- MavenTech Sales Pipeline Analytics: SQL
-- =========================================================================
-- Author : Sahil Bhowad
-- Tool : SQL Server (SSMS)
-- Script : 08_views.sql
-- Purpose :
--	Create 8 reporting views in the rpt schema. Each view answers one
--	business question for the sales manager.
--	  1. vw_win_rate_by_product      Which products win and lose?
--	  2. vw_pipeline_by_stage        Where are the deals right now?
--	  3. vw_revenue_by_sector_region Which sectors and regions bring revenue?
--	  4. vw_sales_cycle              How long do deals take to close?
--	  5. vw_discount_analysis        How far below list price do we sell?
--	  6. vw_agent_team_ranking       Which agents and teams are leading or lagging?
--	  7. vw_monthly_revenue          What is monthly revenue?
--    8. vw_open_pipeline_by_agent   Which agents own the open pipeline?
-- =========================================================================

USE maventech_crm ;
GO

-- -------------------------------------------------------------------------
-- View 1: win rate by product
-- -------------------------------------------------------------------------

CREATE OR ALTER VIEW rpt.vw_win_rate_by_product
AS
SELECT
	p.product_name,
	p.series,
	SUM(f.is_won) AS deals_won,
	SUM(f.is_lost) AS deals_lost,
	CAST(SUM(f.is_won) * 100.0 / NULLIF(SUM(f.is_won) + SUM(f.is_lost),0) AS DECIMAL(5,1)) AS win_rate_pct,
	CAST(COALESCE(SUM(CASE WHEN f.is_won = 1 THEN f.close_value END), 0) AS DECIMAL(10,2)) AS revenue,
	CAST(AVG(CASE WHEN f.is_won = 1 THEN f.close_value END) AS DECIMAL(10,2)) AS avg_deal_value
FROM dw.fact_opportunity AS f
LEFT JOIN dw.dim_products AS p
ON f.product_key = p.product_key
GROUP BY p.product_name, p.series
;
GO
-- -------------------------------------------------------------------------
-- Q1. Which product win the most & earns the most
-- -------------------------------------------------------------------------

SELECT * FROM rpt.vw_win_rate_by_product
ORDER BY win_rate_pct DESC ;

-- Insight: MG Special has the highest win rate at 64.8%, but generates the lowest revenue ($43.8K) due to its low avg deal value($55.19)
-- Whereas GTX Pro is the top earner ($3510.6K) with avg deal value($4815.61)


-- -------------------------------------------------------------------------
-- View 2: pipeline by stage
-- -------------------------------------------------------------------------

CREATE OR ALTER VIEW rpt.vw_pipeline_by_stage
AS
SELECT
	deal_stage,
	COUNT(*) AS total_deals,
	CAST(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER () AS DECIMAL(5,1)) AS pct_of_deals,
	CAST(SUM(close_value) AS DECIMAL(12,1)) AS revenue
FROM dw.fact_opportunity
GROUP BY deal_stage
;
GO

-- -------------------------------------------------------------------------
-- Q2. How is the pipeline split across stages?
-- -------------------------------------------------------------------------

SELECT * FROM rpt.vw_pipeline_by_stage ;

-- Insight: Won deals lead at 48.2% (4,238 deals, $10,005.5k revenue), 
-- followed by Lost at 28.1% (2,473), Engaging at 18.1% (1,589), and Prospecting at 5.7% (500).


-- -------------------------------------------------------------------------
-- View 3: Revenue by sector & office region
-- -------------------------------------------------------------------------

CREATE OR ALTER VIEW rpt.vw_revenue_by_sector_region
AS
SELECT
	ag.regional_office,
	a.sector,
	CAST(SUM(f.close_value)AS DECIMAL(12,2)) AS revenue,
	CAST(AVG(f.close_value) AS DECIMAL(12,2)) AS avg_deal_value,
	CAST(SUM(f.close_value) * 100.0 /
	NULLIF(SUM(SUM(f.close_value)) OVER (PARTITION BY ag.regional_office),0) AS DECIMAL(5,2)) AS revenue_pct_by_region
FROM dw.fact_opportunity AS f
LEFT JOIN dw.dim_accounts a
	ON f.account_key =  a.account_key
LEFT JOIN dw.dim_agents AS ag
	ON f.agent_key = ag.agent_key
WHERE f.is_won = 1
GROUP BY  ag.regional_office, a.sector
;
GO

-- -------------------------------------------------------------------------
-- Q3. Which sectors bring the most revenue in each region?
-- -------------------------------------------------------------------------

SELECT * FROM rpt.vw_revenue_by_sector_region 
ORDER BY regional_office, revenue DESC ;

-- Insight: Medical leads Central (19.04%), while retail is #1 in both East (22.63%) and West (20.50%). 
-- with the top two sectors in each region driving roughly 37% to 43% of regional won revenue.


-- -------------------------------------------------------------------------
-- View 4: Sales Cycle of products (Closed deals only)
-- -------------------------------------------------------------------------

CREATE OR ALTER VIEW rpt.vw_sales_cycle
AS
SELECT
	p.product_name,
	f.deal_stage,
	COUNT(*) AS total_deals,
	CAST(AVG(CAST(sales_cycle_days AS DECIMAL(5,1))) AS DECIMAL(5,0)) AS avg_sales_cycle_days,
	MIN(sales_cycle_days) AS min_sales_cycle_days,
	MAX(sales_cycle_days) AS max_sales_cycle_days
FROM dw.fact_opportunity AS f
LEFT JOIN dw.dim_products AS p
	ON f.product_key = p.product_key
WHERE f.deal_stage IN ('Won', 'Lost')
GROUP BY p.product_name, f.deal_stage
;
GO

-- -------------------------------------------------------------------------
-- Q4. Do won deals close faster or slower than lost deals?
-- -------------------------------------------------------------------------

SELECT * FROM  rpt.vw_sales_cycle 
ORDER BY product_name, deal_stage ;

-- Insight: Won deals take longer to close than lost deals across every product (avg 48-64 days for Won vs. 35-46 days for Lost).


-- -------------------------------------------------------------------------
-- View 5: Price to list price (discount analysis)
-- -------------------------------------------------------------------------

CREATE OR ALTER VIEW rpt.vw_discount_analysis
AS 
SELECT
	p.product_name,
	p.list_price,
	COUNT(*) deals_won,
	CAST(AVG(f.close_value) AS DECIMAL(12,2)) AS avg_close_value,
	CAST(AVG(f.discount_pct) AS DECIMAL(5,1)) AS avg_discount_pct,
	SUM(CASE WHEN f.close_value < p.list_price THEN 1 ELSE 0 END) AS below_list_price,
	SUM(CASE WHEN f.close_value = p.list_price THEN 1 ELSE 0 END) AS at_list_price,
	SUM(CASE WHEN f.close_value > p.list_price THEN 1 ELSE 0 END) AS above_list_price,
	CAST(SUM(CASE WHEN f.close_value < p.list_price THEN 1 ELSE 0 END) * 100.0 /
	NULLIF(SUM(f.is_won),0) AS DECIMAL(5,1)) AS pct_below_list,
	CAST(SUM(CASE WHEN f.close_value > p.list_price THEN 1 ELSE 0 END) * 100.0 /
	NULLIF(SUM(f.is_won),0) AS DECIMAL(5,1)) AS pct_above_list
FROM dw.fact_opportunity AS f
LEFT JOIN dw.dim_products AS p
ON f.product_key = p.product_key
WHERE f.is_won = 1
GROUP BY p.product_name, p.list_price
;
GO

-- -------------------------------------------------------------------------
-- Q5. Which products sell furthest below list price?
-- -------------------------------------------------------------------------

SELECT * FROM rpt.vw_discount_analysis 
ORDER BY avg_discount_pct DESC ;

-- Insight: GTX Plus Basic leads discounts (1.5% avg), while all products sell right near list price.


-- -------------------------------------------------------------------------
-- View 6: agent and team ranking (window functions)
-- -------------------------------------------------------------------------

CREATE OR ALTER VIEW rpt.vw_agent_team_ranking 
AS
WITH agent_stats AS (
	SELECT
		ag.agent_name,
		ag.manager,
		ag.regional_office,
		SUM(f.is_won) AS deals_won,
		SUM(f.is_lost) AS deals_lost,
		COALESCE(SUM(CASE WHEN f.is_won = 1 THEN f.close_value  END),0) AS revenue,
		CAST(AVG(CASE WHEN f.is_won = 1 THEN f.discount_pct END) AS DECIMAL(5,1)) AS avg_discount_pct
	FROM dw.fact_opportunity AS f
	LEFT JOIN dw.dim_agents AS ag
	ON f.agent_key = ag.agent_key
	GROUP BY ag.agent_name, ag.manager, ag.regional_office
)
SELECT
	agent_name,
	manager,
	regional_office,
	deals_won,
	deals_lost,
	CAST(deals_won * 100.0 / NULLIF(deals_won + deals_lost,0) AS DECIMAL(5,1)) AS win_rate_pct,
	revenue,
	avg_discount_pct,
	RANK() OVER (ORDER BY revenue DESC ) AS overall_rank,
	RANK() OVER (PARTITION BY manager ORDER BY revenue DESC) AS	rank_in_team,
	revenue - AVG(revenue) OVER (PARTITION BY manager) AS revenue_vs_team_avg
FROM agent_stats
;
GO

-- -------------------------------------------------------------------------
-- Q6. Who are the top and bottom agents, and who lags behind their own team?
-- -------------------------------------------------------------------------

SELECT * FROM rpt.vw_agent_team_ranking 
ORDER BY overall_rank ;

-- Insight: Darcel Schlecht is #1 ($1,153,214), Violet Mclelland is #30 ($123,431), 
-- and biggest team laggards are Niesha Huffines, Boris Faz, Violet Mclelland, Rosalina Dieter, Kami Bicknell, and Versie Hillebrand.


-- -------------------------------------------------------------------------
-- View 7: Monthly revenue
-- -------------------------------------------------------------------------

CREATE OR ALTER VIEW rpt.vw_monthly_revenue
AS 
SELECT
	d.month_num,
	d.month_name,
	SUM(f.is_won) AS deals_won,
	SUM(f.is_lost) AS deals_lost,
	SUM(CASE WHEN f.is_won = 1 THEN f.close_value END) AS revenue
FROM dw.fact_opportunity AS f
LEFT JOIN dw.dim_date AS d
ON f.close_date_key = d.date_key
WHERE d.month_name IS NOT NULL
GROUP BY d.month_num, d.month_name, d.year_num
;
GO

-- -------------------------------------------------------------------------
-- Q7. Which months generate the highest and lowest revenue across the year?
-- -------------------------------------------------------------------------

SELECT * FROM rpt.vw_monthly_revenue 
ORDER BY month_num ;

-- Insight: Closed deals span March to December 2017. June earns the most ($1,338,466; 531 deals won) and July the least ($696,932; 308 won).
-- Quarter-end months (Mar, Jun, Sep, Dec) are the strongest, with the most wins and the fewest losses, while the first month of each quarter is weakest.


-- -------------------------------------------------------------------------
-- View 8: Open pipeline by agent
-- -------------------------------------------------------------------------

CREATE OR ALTER VIEW rpt.vw_open_pipeline_by_agent
AS
SELECT
	ag.agent_name,
	ag.manager,
	SUM(f.is_open) AS open_deals,
	SUM(CASE WHEN f.is_open = 1 THEN p.list_price END) AS open_pipeline_list_value,
	CAST(SUM(CASE WHEN f.deal_stage = 'Engaging' THEN 1 ELSE 0 END) * 100.0
		/ NULLIF(SUM(f.is_open), 0) AS DECIMAL(5,1)) AS engaging_share_pct
FROM dw.fact_opportunity AS f
LEFT JOIN dw.dim_agents AS ag ON f.agent_key = ag.agent_key
LEFT JOIN dw.dim_products AS p ON f.product_key = p.product_key
GROUP BY ag.agent_name, ag.manager
;
GO

-- -------------------------------------------------------------------------
-- Q8. Which agents own the most open pipeline, and how much of it is already Engaging?
-- -------------------------------------------------------------------------

SELECT * FROM rpt.vw_open_pipeline_by_agent
ORDER BY open_deals DESC ;

-- Insight: Darcel Schlecht holds the largest open pipeline (194 open deals, $656,040 at list price).
-- Agents at 100% Engaging have no Prospecting deals, so their pipeline has no early-stage deals behind it.