# 🛒 E-Commerce Customer Churn Analysis (SQL + Python)

Analysis of customer churn for an online e-commerce company, using **PostgreSQL**
for data cleaning and analysis, and **Python (pandas, matplotlib, seaborn)** for
visualization. The goal: find out *why* customers are leaving and give the
business a concrete, data-backed list of actions to reduce churn.

![Overall churn rate](images/01_overall_churn_rate.png)

## 📁 Project Structure

```
ecommerce-churn-sql/
├── README.md
├── requirements.txt
├── data/
│   └── raw/
│       └── ecommerce_churn.csv        # 5,630 customers, 20 attributes
├── sql/
│   ├── 01_schema_and_load.sql         # table DDL + CSV load
│   ├── 02_data_cleaning.sql           # null handling, category standardization
│   ├── 03_exploratory_analysis.sql    # univariate churn breakdowns
│   ├── 04_churn_deep_dive.sql         # CTEs, window functions, risk scoring
│   └── 05_business_recommendations.sql# executive-summary query
├── notebooks/
│   └── churn_analysis_visualization.ipynb
└── images/                            # chart exports used in this README
```

## 🗂️ Dataset

| | |
|---|---|
| Rows | 5,630 customers |
| Columns | 20 (demographics, app usage, order behavior, satisfaction, churn flag) |
| Target | `Churn` (1 = churned, 0 = retained) |
| Class balance | 16.8% churned / 83.2% retained |
| Missing data | 7 numeric columns have 4–5% nulls (handled via median imputation) |

Source dataset style follows the public *E-Commerce Customer Churn* dataset
used in the reference project ([Judithokon/Ecommerce-Customer-Churn-Analysis-Using-SQL](https://github.com/Judithokon/Ecommerce-Customer-Churn-Analysis-Using-SQL)).

## 🛠️ How to Reproduce

```bash
# 1. Create the database
createdb ecommerce_churn

# 2. Run the SQL scripts in order
psql -d ecommerce_churn -f sql/01_schema_and_load.sql
psql -d ecommerce_churn -f sql/02_data_cleaning.sql
psql -d ecommerce_churn -f sql/03_exploratory_analysis.sql
psql -d ecommerce_churn -f sql/04_churn_deep_dive.sql
psql -d ecommerce_churn -f sql/05_business_recommendations.sql

# 3. (Optional) regenerate the charts
pip install -r requirements.txt
jupyter nbconvert --to notebook --execute --inplace notebooks/churn_analysis_visualization.ipynb
```

## 🔍 Key Insights

**1. Tenure is the single biggest churn driver.**
New customers (0–3 months) churn at **41.9%**, compared to 9.2% for 4–12
month customers and 0% for customers past 25 months. Churn is overwhelmingly
an onboarding problem, not a loyal-customer problem.

![Churn by tenure](images/02_churn_by_tenure.png)

**2. Complaints roughly triple churn risk.**
Customers who logged a complaint in the last month churn at **31.7%**
vs **10.9%** for those who didn't.

**3. Mobile Phone category has the highest churn (27.4%) *and* the highest volume.**
This is the segment with the most to gain from fixing: it isn't a small, easily
ignored niche — it's one of the two largest product categories in the business.

![Churn by category and payment](images/03_churn_by_category_payment.png)

**4. Payment friction matters.** Cash on Delivery customers churn at 24.9%
vs 14.2% for Credit Card customers — possibly linked to lower platform
lock-in / loyalty-program participation.

**5. Satisfaction score has a surprising U-shape.** Churn is lowest at a
score of 1 (11.5%) and *highest* at a score of 5 (23.8%). This likely
reflects customers who rate the product well but leave anyway for external
reasons (price, a competitor) — a signal worth validating with the business
rather than assuming satisfaction alone retains customers.

![Complaint and satisfaction impact](images/04_complaint_satisfaction.png)

**6. A simple 5-point rule-based risk score cleanly separates churn risk**
— no machine learning required. Customers scoring 4/5 on complaint +
dissatisfaction + new-customer + inactivity + multi-device flags churn at
**51%**, vs **4.2%** for a score of 0.

![Risk score vs churn](images/05_risk_score_vs_churn.png)

## ✅ Recommendations

| Finding | Recommended Action |
|---|---|
| 41.9% churn in first 3 months | Build a structured onboarding journey with day-7 / day-30 / day-60 check-ins and an early-tenure win-back offer |
| Complaints triple churn risk | Route any customer with an open complaint to priority support; auto-follow-up within 48h of resolution |
| Mobile Phone category churns highest at high volume | Audit the mobile-phone buying journey specifically (pricing, delivery time, product page quality) |
| Cash on Delivery churns more than Credit Card | Incentivize card/digital payment adoption with a small first-time discount or cashback boost |
| Risk score 3–4 customers are cheap to identify, high-value to save | Export the risk-score ≥3 segment (see `04_churn_deep_dive.sql`, query 5) weekly as a retention-campaign target list |

## 🧰 Tools Used

- **PostgreSQL 16** — schema design, data cleaning, window functions, CTEs
- **Python** — pandas, SQLAlchemy, matplotlib, seaborn
- **Jupyter Notebook** — visualization and narrative analysis

---
*This project was built as a data analyst / data science portfolio piece,
inspired by [Judithokon's original SQL-only version](https://github.com/Judithokon/Ecommerce-Customer-Churn-Analysis-Using-SQL),
extended here with deeper SQL (CTEs, window functions, risk scoring) and a
full Python visualization layer.*
