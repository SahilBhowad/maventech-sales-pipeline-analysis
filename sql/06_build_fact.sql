-- =========================================================================
-- MavenTech Sales Pipeline Analytics: SQL
-- =========================================================================
-- Author : Sahil Bhowad
-- Tool : SQL Server (SSMS)
-- Script : 06_build_fact.sql
-- Purpose :
--	Create dw.fact_opportunity, the main table at the center of our star schema.
--	Grain : ONE ROW = ONE SALES OPPORTUNITY (8,800 rows total).
--	This table holds numeric IDs (keys) from dimension tables.
--	Foreign keys block any row that links to a missing product, agent, account, or date.
-- =========================================================================

USE maventech_crm ;
GO

DROP TABLE IF EXISTS dw.fact_opportunity 

CREATE TABLE dw.fact_opportunity (
	opportunity_id VARCHAR(20) PRIMARY KEY,
	product_key INT NOT NULL,
	agent_key INT NOT NULL,
	account_key INT,
	deal_stage VARCHAR(50),
	engage_date_key INT,
	close_date_key INT,
	close_value DECIMAL(12,2),
	is_won SMALLINT,
	is_lost SMALLINT,
	is_open SMALLINT,
	sales_cycle_days INT,
	discount_pct DECIMAL(5,1),
	CONSTRAINT fk_fact_product FOREIGN KEY (product_key) REFERENCES dw.dim_products (product_key),
	CONSTRAINT fk_fact_account FOREIGN KEY (account_key) REFERENCES dw.dim_accounts (account_key),
	CONSTRAINT fk_fact_agent FOREIGN KEY (agent_key) REFERENCES dw.dim_agents (agent_key),
	CONSTRAINT fk_fact_engage_date FOREIGN KEY (engage_date_key) REFERENCES dw.dim_date (date_key),
	CONSTRAINT fk_fact_close_date FOREIGN KEY (close_date_key) REFERENCES dw.dim_date (date_key)
);


INSERT INTO dw.fact_opportunity (opportunity_id, product_key, agent_key, account_key, deal_stage, 
	engage_date_key, close_date_key, close_value, is_won, is_lost, is_open, sales_cycle_days, discount_pct)
SELECT 
	SP.opportunity_id,
	p.product_key,
	ag.agent_key,
	a.account_key,
	sp.deal_stage,
	de.date_key,
	dc.date_key,
	SP.close_value,
	SP.is_won,
	SP.is_lost,
	SP.is_open,
	SP.sales_cycle_days,
	SP.discount_pct
FROM clean.sales_pipeline AS sp
LEFT JOIN dw.dim_products AS p ON sp.product = p.product_name
LEFT JOIN dw.dim_agents AS ag ON sp.sales_agent = ag.agent_name
LEFT JOIN dw.dim_accounts AS a ON sp.account = a.account_name
LEFT JOIN dw.dim_date AS de ON sp.engage_date = de.full_date
LEFT JOIN dw.dim_date AS dc ON sp.close_date = dc.full_date
;


-- Questions:-

-- -------------------------------------------------------------------------
-- Does the fact table hold every opportunity?
-- -------------------------------------------------------------------------

SELECT
	(SELECT COUNT(*) FROM clean.sales_pipeline) AS clean_rows,
	(SELECT COUNT(*) FROM dw.fact_opportunity) AS fact_rows
;

-- Insight: Yes, all 8,800 rows loaded.


-- -------------------------------------------------------------------------
-- Does a joined row read like a real sales record?
-- -------------------------------------------------------------------------

SELECT TOP 10
	f.opportunity_id,
	p.product_name,
	ag.agent_name,
	ag.manager,
	a.account_name,
	a.sector,
	f.deal_stage,
	f.close_value
FROM dw.fact_opportunity AS f
LEFT JOIN dw.dim_products AS p ON f.product_key = p.product_key
LEFT JOIN dw.dim_agents AS ag ON f.agent_key = ag.agent_key
LEFT JOIN dw.dim_accounts AS a ON f.account_key = a.account_key
;

-- Insight: Yes, all joins work cleanly.