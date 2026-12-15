# 🗃️ SQL Projects — Data Analytics Portfolio

A growing collection of end-to-end data projects from raw data to clean
SQL pipelines, business insight, and Python visualization. Each project
have its own folder, is fully reproducible, and documents its own
design decisions in detail.

Built with **PostgreSQL** for data modeling/transformation and **Python**
(pandas, matplotlib, seaborn) for analysis and visualization.

## 📂 Projects

| Project | What it demonstrates | Key skills |
|---|---|---|
| [`ecommerce-churn-sql`](ecommerce-churn-sql) | Diagnose *why* customers churn for an online retailer. Build from raw CSV to a risk-scored and business-ready recommendation | SQL data cleaning, CTEs, window functions, rule-based risk scoring, EDA, data visualization |
| [`sql-data-warehouse-project`](sql-data-warehouse-project) | Build a data warehouse from scratch using the **Medallion Architecture** (Bronze → Silver → Gold) on two mock source systems (CRM + ERP) | Data modeling, ETL design, PL/pgSQL procedures, star schema, data quality testing, YoY analysis |

> More projects will be added here over time — see [Adding a New
> Project](#-adding-a-new-project) below for the structure new projects follow.

## 🧰 Tech Stack

- **PostgreSQL** — schema design, DDL, PL/pgSQL procedures, window functions, CTEs
- **Python** — pandas, SQLAlchemy, matplotlib, seaborn
- **Jupyter Notebook** — analysis and visualization layer
- **uv** — Python dependency management (see `pyproject.toml`)

## 🚀 Quick Start

Each project is self-contained with its own `README.md` and SQL setup
scripts. Start there for project-specific instructions (database setup,
load order, how to reproduce the charts).

To set up the shared Python environment for all projects (uses [uv](https://docs.astral.sh/uv/)):

```bash
git clone https://github.com/khairul746/SQLProjects.git
cd SQLProjects
uv sync
```

Then open any project's folder and follow its own `README.md`.

## 📁 Repository Structure

```
SQLProjects/
├── README.md                      # you are here
├── pyproject.toml, uv.lock        # shared Python environment (all projects)
├── .python-version
├── ecommerce-churn-sql/           # project 1
│   └── README.md                  # full write-up: setup, SQL, insights
├── sql-data-warehouse-project/    # project 2
│   └── README.md                  # full write-up: setup, SQL, insights
└── <next-project>/                # future projects land here
```

## ➕ Adding a New Project

Every project in this repo follows the same shape, so anyone skimming the
repo knows where to look:

```
<project-name>/
├── README.md              # overview, how to reproduce, key findings
├── requirements.txt       # project-specific deps, if they differ from the shared env
├── data/                  # raw source data
├── sql/                   # schema, cleaning, analysis scripts (numbered in run order)
├── notebooks/             # Python analysis / visualization
├── images/                # chart exports used in the project's README
├── tests/                 # data quality checks, if applicable
└── docs/                  # data catalog, naming conventions, etc.
```

Each project's own `README.md` is the source of truth for that project —
this root README only indexes and summarizes.

---

*Portfolio by [khairul746](https://github.com/khairul746).*
