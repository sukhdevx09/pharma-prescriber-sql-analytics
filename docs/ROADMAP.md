# Pharma Prescriber Performance & Territory Analytics — Roadmap

A complete step-by-step path from an empty folder to a finished, portfolio-ready
SQL project. Everything referenced here (data, schema, queries) is already
generated and tested for you — this doc just tells you the order to do things in
and what to actually learn/say at each step.

---

## Step 0 — Folder structure (already done for you)

```
pharma-prescriber-analytics/
├── data/
│   ├── prescriptions.csv      (14,037 rows — the main fact table)
│   └── prescribers.csv        (300 rows — prescriber master/dimension table)
├── sql/
│   ├── 01_schema.sql          (CREATE TABLE statements)
│   ├── 02_load_data.sql       (how to load the CSVs + org_hierarchy data)
│   ├── 03_core_queries.sql    (Queries 1-4: aggregation, trend, ranking, tiering)
│   └── 04_advanced_queries.sql (Queries 5-9: self-join, outliers, share, cohort, recursive)
├── scripts/
│   └── generate_data.py       (regenerate/modify the synthetic dataset anytime)
└── docs/
    └── ROADMAP.md             (this file)
```

If you're doing this yourself from scratch next time: `mkdir` the four
subfolders (data, sql, scripts, docs) first — keeping data, SQL, and docs
separated is itself something interviewers notice as good practice.

---

## Step 1 — Understand the dataset before writing any SQL

Open `data/prescriptions.csv` and `data/prescribers.csv` in Excel/a text editor
for 5 minutes. Know the two tables cold:

- **prescribers** (dimension table): one row per doctor — id, name, specialty,
  region, district
- **prescriptions** (fact table): one row per doctor + drug + month combination
  — units prescribed, cost

This is a classic **star-schema shape** (one fact table, one dimension table) —
say this explicitly in your README/interview. It signals you understand basic
data warehousing concepts, not just "I wrote some queries."

---

## Step 2 — Set up a real database and load the data

Pick ONE:
- **MySQL Workbench** (recommended, since your resume already lists MySQL)
- **PostgreSQL + pgAdmin**
- Quick local test: SQLite (fine for practice, but mention MySQL/Postgres on
  your resume since that's what you've used before)

1. Run `sql/01_schema.sql` to create the tables.
2. Load the CSVs using `sql/02_load_data.sql` (has both a `LOAD DATA INFILE`
   version and a Python/pandas fallback if that's disabled on your machine).
3. Run a quick sanity check:
   ```sql
   SELECT COUNT(*) FROM prescriptions;   -- should be 14,037
   SELECT COUNT(*) FROM prescribers;     -- should be 300
   ```

---

## Step 3 — Run the core queries, in order, and understand each one

Work through `sql/03_core_queries.sql` top to bottom. Don't just run them —
for each one, be able to answer "what business question does this answer?":

| Query | Technique | Business Question |
|---|---|---|
| 1 | GROUP BY + SUM | "What's total volume per doctor per month?" |
| 2 | LAG() window function | "Is this doctor's prescribing going up or down?" |
| 3 | RANK() PARTITION BY | "Who are the top 10 doctors in EACH region?" |
| 4 | Nested CASE + CTEs | "Which tier (Platinum/Gold/Silver/At-Risk) is each doctor in?" |

---

## Step 4 — Run the advanced queries — this is what makes the project stand out

Work through `sql/04_advanced_queries.sql`:

| Query | Technique | Business Question |
|---|---|---|
| 5 | Self-join (early vs. recent period) | "Which high-value doctors are quietly declining?" |
| 6 | STDDEV() + z-score | "Which doctors' numbers look statistically abnormal?" |
| 7 | SUM() OVER (PARTITION BY) | "What % market share does each drug have per region?" |
| 8 | Cohort-style grouping | "How does prescriber activity persist over time from when they start?" |
| 9 | Recursive CTE | "Roll up totals: district → region → national in ONE query" |

**All 9 queries have already been tested against the actual generated data** —
they run correctly and return meaningful results (e.g., Query 6 correctly
catches the outlier doctors seeded into the data; Query 9 correctly rolls up
so National = sum of all regions = sum of all districts).

---

## Step 5 — Write the business conclusion (this is what recruiters actually read)

After running the queries, write 3-5 sentences summarizing what you found —
treat this like the final slide of a consulting deck, not a lab report.
Use YOUR actual numbers once you run the queries (they'll differ slightly
from any example here since there's randomness in the generator), e.g.:

> "The top 15% of prescribers by volume account for the majority of total
> prescription volume. Of the ~300 prescribers analyzed, a subset of previously
> high-value doctors show a >30% decline in average monthly volume between
> early 2024 and late 2025 — these are flagged as an 'At-Risk' tier and
> represent a clear re-engagement priority. Statistical outlier detection
> also surfaced a handful of prescribers whose volumes deviate sharply from
> regional norms, worth a data-quality or field investigation."

Then add the **action** line (from our earlier discussion):

> "Recommended actions: prioritize Platinum-tier prescribers for continued
> medical education access and rep engagement; proactively re-engage
> At-Risk-tier prescribers before further decline; investigate flagged
> outliers for data quality or unusual practice patterns."

---

## Step 6 — Push to GitHub

1. `git init` inside the project folder
2. Add a `.gitignore` if needed (not much to ignore here — CSVs are small
   enough to commit directly, which is good for reviewers to see instantly)
3. Write a clear `README.md` at the root (separate from this roadmap) with:
   - One-paragraph problem statement
   - Tech stack (MySQL/PostgreSQL, pure SQL — no ML/BI tool, intentionally)
   - Schema diagram or table description
   - 2-3 example queries + their output (screenshot or pasted table)
   - Your final conclusion + recommended actions (from Step 5)
4. Name the repo clearly: `pharma-prescriber-sql-analytics` (not `sql-project-2`)

## Step 7 — Add it to your resume

Follow the same format as your other projects:
```
Pharma Prescriber Performance & Territory Analytics
Key Skills: SQL  MySQL  Window Functions  Recursive CTEs  PostgreSQL
Project Link: https://github.com/sukhdevx09/pharma-prescriber-sql-analytics
- Built a pure-SQL commercial analytics pipeline over 14K+ synthetic pharma
  prescription records, using window functions (RANK, LAG), self-joins, and
  recursive CTEs to segment prescribers by value and trend.
- Designed a prescriber tiering system (Platinum/Gold/Silver/At-Risk) combining
  lifetime volume and recent trend, and flagged statistically anomalous
  prescribers using STDDEV-based outlier detection.
- Identified [X]% of previously high-value prescribers showing significant
  volume decline, representing an estimated [Y] units of at-risk prescription
  volume — recommended for proactive sales re-engagement.
```
(Fill in [X] and [Y] with your actual query results once you run them.)

---

## What to say if asked "why did you build this project?"

Be direct and honest: you researched the company (ProcDNA — life sciences /
pharma commercial analytics consulting) and built a project intentionally
aligned to their domain, using a technique (pure SQL, no ML) that fills a gap
your other projects don't cover. This is a *good* answer — it shows initiative
and research, not something to hide.
