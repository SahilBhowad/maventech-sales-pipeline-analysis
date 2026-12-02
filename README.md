# 💼 MavenTech Sales Pipeline Analysis

### Where the revenue comes from, what sells, who delivers and where the open pipeline sits

**End-to-end analysis of 8,800 sales opportunities (2017) using SQL Server (star schema, views, stored procedures) and a 4-page Power BI dashboard, to find what drives $10M in revenue, which deals are won or lost, and where the open pipeline sits.**

📊 [View Dashboard ](https://github.com/SahilBhowad/maventech-sales-pipeline-analysis/blob/main/powerbi/MavenTech%20Sales%20Pipeline.pdf) | 📥 [Download Power BI File](https://github.com/SahilBhowad/maventech-sales-pipeline-analysis/blob/main/powerbi/MavenTech%20Sales%20Pipeline.pbix) | 🗄️ [View SQL Scripts](https://github.com/SahilBhowad/maventech-sales-pipeline-analysis/tree/main/sql) | 📦 8,800 Opportunities Analyzed

---

## 📌 The Business Problem

Imagine you are the sales analyst at MavenTech, a company that sells computer hardware to business customers. The sales director has a CRM export and wants answers before planning next year:

> **How healthy is the pipeline? What sells, to whom and at what price? Who is driving results and who is lagging? Where is the open pipeline sitting?**

**Data:** 4 CRM tables: `sales_pipeline` (8,800 opportunities), `accounts` (85 customers), `products` (7 products) and `sales_teams` (35 agents, 6 managers, 3 regional offices). Deals were engaged between Oct 2016 and Dec 2017, and closed between Mar and Dec 2017.

---

![Executive Overview](https://github.com/SahilBhowad/maventech-sales-pipeline-analysis/blob/main/images/01_executive_overview.jpg)

---

## 💡 The Story in One Minute

* **How healthy is the pipeline?** The team won **4,238 deals for $10.01M**, a **63.15%** win rate on closed deals. Another **2,089 deals ($4.97M at list price)** are still open.
* **When does revenue come in?** At quarter-end. June ($1.34M), September ($1.24M) and March/December ($1.13M each) are the peaks, and the month after each of March, June and September drops **36-48%**. Sales look deadline-driven, not steady.
* **Which product carries the business?** **GTX Pro** brings $3.51M (about 35%), and the top 3 products bring about 83%. MG Special has the best win rate but only about $44K in revenue, because it lists at $55.
* **Is price the problem?** No. Won deals close at **99.82% of list price**. 50.3% of won deals closed below list, 48.1% above and 1.5% at list. The average discount is about 0.4%.
* **Who delivers?** Revenue is concentrated. The top agent brings **$1.15M (11.5%)**, while the bottom five bring $0.12-0.19M each. Melvin Marxen's team leads with $2.25M (22.5%), and Dustin Brinkmann's team has $1.09M.
* **What about the open pipeline?** **76%** of open deals are Engaging and **24%** are still Prospecting. Won deals take longer to close than lost ones (**51.8 vs 41.5 days**), so a slow deal is not necessarily a dying deal.

These are patterns in one year of CRM data, not proof of why they happen.

---

## 🛠️ Tools & Approach

| Stage | What I did |
|---|---|
| Staging (`stg`) | Loaded the 4 CSV files exactly as they are, every column as text. Never modified |
| Profiling | Checked every column for duplicates, missing values, spaces, spelling and date logic before cleaning |
| Cleaning (`clean`) | Fixed data types, trimmed text, corrected 2 spelling problems, kept expected NULLs as NULL |
| Features | Built `is_won`, `is_lost`, `is_open`, `sales_cycle_days`, `discount_pct`, `is_subsidiary` and `employee_size_bucket` |
| Star schema (`dw`) | 1 fact table (one row per opportunity) and 4 dimensions (products, agents, accounts, date) with surrogate and foreign keys |
| Validation | 25 PASS/FAIL checks comparing CSV, stg, clean and dw (row counts, keys, revenue totals, business rules) |
| Reporting (`rpt`) | 8 views and 4 stored procedures with parameters, window functions and error handling |
| Dashboard | 4-page Power BI report with DAX measures, a custom dark theme, synced slicers and a page navigator |

<details>
<summary><b>📋 Full workflow: what I did, step by step (click to expand)</b></summary>

1. **Created the database** with 4 schemas: `stg` (raw), `clean`, `dw` (star schema) and `rpt` (views and procedures).
2. **Loaded the raw CSVs** with `BULK INSERT` and checked the row counts (85 / 7 / 35 / 8,800).
3. **Profiled the raw data** column by column. `GTXPro` is a spelling of `GTX Pro` (1,480 deals), `technolgy` is a typo for `technology` (12 accounts), and missing values only appear in open deals, which is expected.
4. **Cleaned** into typed tables. Missing values stay NULL and are never set to 0.
5. **Built features**: deal flags, sales cycle days, discount vs list price and account size buckets.
6. **Built the star schema** with surrogate keys, so a spelling difference can never break a join.
7. **Validated** with 27 checks. All pass, so no rows or revenue were lost between layers.
8. **Wrote 8 views and 4 stored procedures**, each answering one business question.
9. **Built the Power BI report** on the `dw` tables with DAX measures, and checked the KPIs against SQL.

</details>

<details>
<summary><b>📖 The metrics in simple words (click to expand)</b></summary>

* **Win rate:** won deals divided by closed deals (won + lost). Open deals are not counted.
* **Net price realization:** total won revenue divided by the total list price of those same deals. 100% means deals closed at list price.
* **Won deals above / below list:** share of won deals that closed above or below the product's list price.
* **Sales cycle days:** days between engage date and close date. Only closed deals have one.
* **Open pipeline (list value):** the list price of all open deals. It is a size estimate, not a forecast.
* **Engaging / Prospecting:** the two open stages. Engaging deals are in active talks with the customer, Prospecting deals are not yet.

</details>

---

## 🔎 Findings

| # | Finding | Evidence | Recommendation |
|---|---|---|---|
| 1 | Revenue is driven by quarter-ends | Peaks: Mar $1.13M, Jun $1.34M, Sep $1.24M, Dec $1.13M. The months after fall to $0.70-0.73M (-36% to -48%) | Plan pipeline and capacity around quarter-ends, and build early-stage deals in the slow months |
| 2 | Win rate is healthy and similar across sectors | 63.15% overall (4,238 won / 2,473 lost). By sector it only ranges from 61.2% to 64.9% | Sector does not decide a win, so look at product and agent instead |
| 3 | A few products carry the revenue | GTX Pro $3.51M, GTX Plus Pro $2.63M, MG Advanced $2.21M. MG Special wins most often (64.8%) but earns about $44K | Do not judge products by win rate alone |
| 4 | Pricing is not the lever | Net price realization 99.82%. 50.3% of won deals below list, 48.1% above, 1.5% at list. Average discount about 0.4% | Skip discount-control programs and focus on volume and timing |
| 5 | No single region is a risk | West $3.57M, Central $3.35M, East $3.09M. Top sectors: retail $1.87M, then medical $1.36M | Keep the regional mix and look at sector mix per region for upsell |
| 6 | Revenue depends on a few people | Top agent $1.15M (11.5% of revenue). Bottom 5 agents $0.12-0.19M each. Manager teams range from $1.09M to $2.25M | Coach the bottom agents with the practices of the top ones |
| 7 | The open pipeline is large and mostly Engaging | 2,089 open deals, $4.97M at list price, 76% Engaging, 24% Prospecting | Review the largest Engaging deals per agent first |
| 8 | Won deals take longer than lost ones | 51.8 days (won) vs 41.5 days (lost), and longer in every product | Do not drop a slow deal just because it is slow |

---

## 🗄️ SQL Highlight

All analysis sits on a star schema. Each reporting view answers one business question, and each query has a short insight line.

```sql
-- Who is leading, and who lags behind their own team?
SELECT
    agent_name, manager, revenue,
    RANK() OVER (ORDER BY revenue DESC)                      AS overall_rank,
    RANK() OVER (PARTITION BY manager ORDER BY revenue DESC) AS rank_in_team,
    revenue - AVG(revenue) OVER (PARTITION BY manager)       AS revenue_vs_team_avg
FROM agent_stats;
```
*Ranking inside each team shows who lags behind their own manager's average, which a single global ranking would hide.*

**What is in the SQL layer**

* **25 validation checks**, all PASS (row counts, keys, revenue totals, business rules)
* **8 views** in `rpt`: win rate by product, pipeline by stage, revenue by sector and region, sales cycle, discount analysis, agent and team ranking, monthly revenue, open pipeline by agent
* **4 stored procedures** with optional parameters and `THROW` error handling: agent performance, account deal history, manager scorecard, sector performance

Full files: [`sql/`](https://github.com/SahilBhowad/maventech-sales-pipeline-analysis/tree/main/sql)

---

## 📊 Dashboard Features

| Page | Business question | What you see |
|---|---|---|
| 1. Executive Overview | How healthy is the pipeline? | 6 KPIs, revenue and win rate by month, deals by stage, revenue by region, key takeaways |
| 2. Revenue Drivers | What sells, to whom, and at what price? | Top product, revenue vs win rate by product, sector × region heatmap, won deals vs list price, win rate by sector |
| 3. Sales Team | Who is driving results and who is lagging? | Top 5 and bottom 5 agents, win rate vs deals scatter with average lines, revenue by manager |
| 4. Pipeline Health | Where is the open pipeline sitting? | Open deals and pipeline value, stage split, deals by engage month, sales cycle by product, top 10 agents by open pipeline |

![Revenue Drivers](https://github.com/SahilBhowad/maventech-sales-pipeline-analysis/blob/main/images/02_revenue_drivers.jpg)
![Sales Team](https://github.com/SahilBhowad/maventech-sales-pipeline-analysis/blob/main/images/03_sales_team.jpg)
![Pipeline Health](https://github.com/SahilBhowad/maventech-sales-pipeline-analysis/blob/main/images/04_pipeline_health.jpg)

* **Slicers:** close month, regional office, product series, sector and manager
* **Navigation:** page navigator in every header
* **Colour code:** green means won or good, red means lost or worse, amber means engaging, grey means prospecting, blue is the main neutral colour
* **Theme:** custom dark theme with the same fonts, borders and card styles on all pages

Tip: pick a regional office or a manager in the slicers and watch every chart on the page change.

---

## 🧹 Data Quality Notes

* `GTXPro` (no space) appeared in 1,480 deals and was standardized to `GTX Pro`.
* `technolgy` appeared in 12 accounts and was standardized to `technology`.
* Open deals (2,089) have no close date or close value, and 500 Prospecting deals have no engage date. This is expected, so they stay NULL.
* About 1,400 open deals have no account assigned yet, which is also expected at that stage.
* Account `revenue` is stored in millions of dollars in the source.

---

## ⚠️ Limitations & Next Steps

**Limitations**

* The data shows **patterns, not causes**. It has no information about pricing rules, customer budgets or sales activity.
* It covers **one year (2017)**, so I cannot say if performance is improving.
* Open pipeline value uses **list price**. It is not a forecast, because deals close slightly above or below list.
* Quarter-end spikes are clear, but the data cannot say whether they come from deadlines, quotas or buyer budgets.
* Products with few deals (GTK 500 has 25) should not be compared by rate.
* Dashboard takeaways are written for the full year and all regions, and do not change with the slicers.

**Next Steps**

* Build a model that scores open deals by their likelihood to win.
* Add stage-change history to find truly stalled deals.
* Track the same metrics every quarter to see the trend.

---

## 🎓 What I Learned

* Building a staging → clean → star schema → reporting pipeline, and proving it loses no data with PASS/FAIL checks.
* Why `AVG` on an integer column truncates in SQL Server, and why I cast first.
* How to use window functions to compare agents with their own team, not only with the company.
* The difference between a ratio of sums (net price realization) and an average of ratios (average discount), and why the two can differ.
* Checking a dashboard number against the database before publishing it.
* Choosing colors that carry meaning and keeping them consistent across pages.

---

## 📁 Repo Structure

```
MavenTech-Sales-Pipeline/
├── data/
│   └── raw/
│       ├── accounts.csv
│       ├── products.csv
│       ├── sales_pipeline.csv
│       └── sales_teams.csv
├── images/                         dashboard screenshots
├── powerbi/
│   ├── MavenTech Sales Pipeline.pbix
│   └── MavenTech Sales Pipeline.pdf
├── sql/
│   ├── 00_create_database_and_schemas.sql
│   ├── 01_load_stg.sql
│   ├── 02_profile_stg.sql
│   ├── 03_clean.sql
│   ├── 04_features.sql
│   ├── 05_build_dimensions.sql
│   ├── 06_build_fact.sql
│   ├── 07_validation.sql
│   ├── 08_views.sql
│   └── 09_stored_procedures.sql
├── LICENSE
└── README.md
```

## 🚀 How to Run

1. Open SQL Server Management Studio (SSMS) and run `sql/00_create_database_and_schemas.sql`.
2. In `sql/01_load_stg.sql`, change the CSV path to the `data/raw` folder on your computer. Then run scripts `01` to `09` in order.
3. Cleaning is done in SQL (`03_clean.sql`), so only the raw files are included.
4. Check that all 27 checks in `07_validation.sql` show PASS.
5. Open `powerbi/MavenTech Sales Pipeline.pbix` in Power BI Desktop and point the data source to your `maventech_crm` database (`dw` schema).
6. To rebuild the visuals, create the DAX measures (`Total Revenue`, `Win Rate %`, `Net Price Realization %`, `Won Deals Above List %`, `Open Deals`) on the `dw` tables.

---

**Sahil Bhowad** | Data Analyst | Mumbai | [LinkedIn](https://www.linkedin.com/in/sahil-bhowad-7a915934a/) | [GitHub](https://github.com/SahilBhowad)
