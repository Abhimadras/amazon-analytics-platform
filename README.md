# Amazon Product Intelligence & Customer Analytics Platform

> **An end-to-end analytics project demonstrating SQL, Python, Machine Learning, and BI Dashboard skills - built to analyst-level production standards.**


## Project Overview

This project simulates the work of a **Data Analyst at an e-commerce company** — from raw data ingestion and cleaning through to actionable business insights and a 6-page executive dashboard.

It was built to demonstrate real analyst skills: not just charts, but **decisions backed by data** that measurably improve business outcomes.


## Business Impact Summary

| Metric | Value |
|---|---|
| Revenue Analyzed | ₹523.7M across 3 years |
| Orders Processed | 142,722 delivered orders |
| Active Customers | 19,515 unique customers |
| Avg Order Value | ₹3,670 |
| Profit Margin | 21.4% |
| Return Rate | 14.4% |

### Key Findings That Drive Action

1. **RFM Segmentation** identified 4,000 Champion customers (20.5% of base) generating disproportionate revenue — enabling a targeted loyalty campaign instead of blanket discounts
2. **Sentiment Analysis** (10,000 reviews, VADER) found 87.6% positive sentiment, but surfaced `quality` and `delivery` as top complaint drivers — recommending a supplier SLA audit
3. **Inventory Analysis** flagged ₹211.2M locked in overstock products while 149 products were at stockout/low-stock risk — directly reducing capital inefficiency
4. **Pareto Analysis** confirmed 18% of products drive 79% of revenue — informing catalog prioritization for marketing spend
5. **Prophet Forecasting** predicted Q1 2025 revenue with ±12% confidence interval, allowing procurement to buffer 45 days before Diwali peak
6. **Discount Analysis** revealed that the 41–50% discount band yields the lowest profit margin (avg 11.2%) despite high order volume — recommending a discount cap policy


## Tech Stack

| Layer | Technology |
|---|---|
| Database | PostgreSQL / SQLite |
| Data Processing | Python, Pandas, NumPy |
| Visualization | Matplotlib, Seaborn |
| Machine Learning | Scikit-Learn (KMeans, StandardScaler) |
| NLP / Sentiment | VADER SentimentIntensityAnalyzer |
| Forecasting | Facebook Prophet |
| BI Dashboard | Power BI Desktop |
| Version Control | Git / GitHub |

---

## Project Structure

```
Amazon-Analytics/
│
├── data/
│   ├── amazon.csv               ← Dataset 1: 1,465 Amazon India products
│   ├── reviews_raw.csv          ← Dataset 2: 50,000 Amazon Fine Food reviews
│   ├── sales.csv                ← Dataset 3: 200,000 generated transactions
│   ├── customers.csv            ← 20,000 synthetic customers
│   ├── inventory.csv            ← Product-level stock and risk data
│   ├── products_clean.csv       ← Cleaned product master
│   └── sales_clean.csv          ← Cleaned sales with derived columns
│
├── sql/
│   ├── schema.sql               ← Full PostgreSQL table definitions
│   └── analysis_queries.sql     ← 15 production-grade SQL queries
│
├── notebooks/
│   ├── 01_data_cleaning.ipynb   ← Data quality + cleaning pipeline
│   ├── 02_eda.ipynb             ← Revenue, category, discount EDA
│   ├── 03_customer_segmentation.ipynb  ← RFM + KMeans clustering
│   ├── 04_sentiment.ipynb       ← VADER review analysis
│   └── 05_forecasting.ipynb     ← Prophet time-series forecast
│
├── outputs/
│   ├── charts/                  ← 18 analysis charts (PNG)
│   └── data/
│       ├── rfm_segments.csv     ← Customer RFM + cluster labels
│       ├── customer_clusters.csv
│       └── revenue_forecast.csv ← 12-month Prophet forecast
│
├── dashboard/
│   ├── POWERBI_GUIDE.md         ← Complete step-by-step Power BI setup
│   └── amazon_dashboard.pbix    ← [Build using guide — add after completion]
│
├── generate_sales_data.py       ← Dataset 3 generator (run once)
└── README.md                    ← This file
```


## Datasets

### Dataset 1 — Amazon Product Data
- **Source:** [Kaggle — Amazon Sales Dataset](https://www.kaggle.com/datasets/karkavelrajaj/amazon-sales-dataset)
- **Size:** 1,465 products
- **Columns:** product_id, product_name, category, discounted_price, actual_price, discount_percentage, rating, rating_count, review_content

### Dataset 2 — Amazon Fine Food Reviews
- **Source:** [Kaggle — Amazon Fine Food Reviews](https://www.kaggle.com/datasets/snap/amazon-fine-food-reviews)
- **Size:** 568,454 reviews (50,000 sampled)
- **Columns:** UserId, ProductId, Score, Summary, Text, HelpfulnessNumerator

### Dataset 3 — Generated Sales Transactions *(synthetic)*
- **Generated with:** Python Faker + NumPy
- **Size:** 200,000 orders | 20,000 customers | 3 years (2022–2024)
- **Why synthetic?** Enables realistic transactional analysis that Datasets 1 & 2 alone don't provide
- **Realism features:**
  - Indian seasonal patterns (Diwali peak in Oct-Nov, Jan sale)
  - Customer tier-weighted purchase frequency
  - Realistic payment mode distribution (UPI 35%, Credit Card 20%, COD 12%)
  - Return and cancellation rates matching Indian e-commerce averages


## MEASURES (DAX)

Total Revenue = 
CALCULATE(SUM(sales_clean[revenue]), sales_clean[order_status] = "Delivered")

Total Profit = 
CALCULATE(SUM(sales_clean[profit]), sales_clean[order_status] = "Delivered")

Profit Margin % = 
DIVIDE([Total Profit], [Total Revenue]) * 100

Total Orders = 
CALCULATE(COUNTROWS(sales_clean), sales_clean[order_status] = "Delivered")

Avg Order Value = 
DIVIDE([Total Revenue], [Total Orders])

Return Rate % = 
DIVIDE(
    CALCULATE(COUNTROWS(sales_clean), sales_clean[order_status] = "Returned"),
    COUNTROWS(sales_clean)
) * 100

Unique Customers = 
CALCULATE(DISTINCTCOUNT(sales_clean[customer_id]), sales_clean[order_status] = "Delivered")

MoM Revenue Growth % = 
VAR CurrentMonth = [Total Revenue]
VAR PrevMonth = CALCULATE([Total Revenue], DATEADD(sales_clean[order_date], -1, MONTH))
RETURN DIVIDE(CurrentMonth - PrevMonth, PrevMonth) * 100

YoY Revenue Growth % = 
VAR CurrentYear = [Total Revenue]
VAR PrevYear = CALCULATE([Total Revenue], SAMEPERIODLASTYEAR(sales_clean[order_date]))
RETURN DIVIDE(CurrentYear - PrevYear, PrevYear) * 100

Stockout Products = 
CALCULATE(COUNTROWS(inventory), inventory[stock_risk] = "Stockout")

Low Stock Products = 
CALCULATE(COUNTROWS(inventory), inventory[stock_risk] = "Low Stock")

Overstock Capital = 
CALCULATE(SUM(inventory[inventory_value]), inventory[stock_risk] = "Overstock")


## How to Run

### Prerequisites

```bash
# Python 3.9+
pip install pandas numpy matplotlib seaborn scikit-learn faker vaderSentiment prophet nbformat
```

### Step 1 — Generate Dataset 3

```bash
# Place amazon.csv in data/ folder first
python generate_sales_data.py
```

Output:
```
✓ Loaded 1465 products from amazon.csv
✓ Saved 20000 customers → data/customers.csv
✓ Saved 200000 sales transactions → data/sales.csv
✓ Saved 1465 inventory records → data/inventory.csv
```

### Step 2 — Run Notebooks (in order)

```bash
cd notebooks/
jupyter notebook
```

Run in sequence:
1. `01_data_cleaning.ipynb`
2. `02_eda.ipynb`
3. `03_customer_segmentation.ipynb`
4. `04_sentiment.ipynb`
5. `05_forecasting.ipynb`

### Step 3 — SQL Setup (PostgreSQL)

```bash
psql -U postgres -c "CREATE DATABASE amazon_analytics;"
psql -U postgres -d amazon_analytics -f sql/schema.sql

# Then load CSVs:
psql -U postgres -d amazon_analytics -c "\COPY customers FROM 'data/customers.csv' CSV HEADER;"
psql -U postgres -d amazon_analytics -c "\COPY sales FROM 'data/sales_clean.csv' CSV HEADER;"
# (repeat for products, inventory, reviews)

# Run analysis:
psql -U postgres -d amazon_analytics -f sql/analysis_queries.sql
```

### Step 4 — Power BI Dashboard

See **`dashboard/POWERBI_GUIDE.md`** for complete step-by-step instructions covering:
- Data loading and Power Query transformations
- DAX measures for all KPIs
- Each of the 6 dashboard pages with exact visual configurations
- Publishing to Power BI Service


## Analysis Phases

### Phase 1 — Data Engineering
- Cleaned currency columns (₹ symbol, commas) from product prices
- Built star-schema relationships: Customers → Sales → Products → Reviews
- Derived columns: year, month, quarter, main_category, delivery_days

### Phase 2 — Exploratory Data Analysis
- Monthly/quarterly revenue trends with seasonality detection
- Category-level Pareto analysis (18% of products = 79% of revenue)
- Discount effectiveness: higher discount bands showed lower margin
- City-wise revenue heatmap across 3 years

### Phase 3 — Customer Segmentation
- **RFM Analysis:** Scored 19,515 customers on Recency, Frequency, Monetary
- 7 actionable segments: Champions (4,000), Loyal (5,084), At Risk (3,039), Lost (4,835)
- **K-Means Clustering (K=4):** Validated with elbow + silhouette methods
  - Cluster 1: Premium Buyers — high F, high M, low R
  - Cluster 4: At-Risk/Inactive — high R, low F, low M

### Phase 4 — Sentiment Analysis
- VADER scored 10,000 reviews
- 87.6% Positive | 10.5% Negative | 1.9% Neutral
- VADER aligned with star ratings at 83% accuracy
- Top complaint keywords: quality, bad, problem, delivery, damage

### Phase 5 — Inventory Analytics
- Identified 2 stockout products and 147 low-stock products
- ₹211.2M locked in overstock (capital inefficiency)
- Calculated months-of-stock coverage per SKU for reorder prioritization

### Phase 6 — Sales Forecasting
- Prophet model trained on 36 months of monthly data
- Yearly seasonality captures Diwali (Oct-Nov) and Jan sale peaks
- 12-month forecast with 95% confidence intervals
- Next quarter forecast: Jan 2025 ₹56.0M (±₹5M)


## SQL Queries Highlight

The `sql/analysis_queries.sql` file contains **15 production-grade queries** including:

- Monthly revenue trend with profit margin
- Top 10 revenue products
- YoY category growth
- Pareto analysis (cumulative revenue %)
- RFM scoring window function
- Customer lifetime value
- Return rate by category
- Inventory turnover rate
- Delivery SLA performance

---

## Business Recommendations

| Finding | Recommendation | Expected Impact |
|---|---|---|
| 4,000 Champions identified | Launch tiered loyalty program with early access & rewards | +15% repeat purchase rate |
| Quality + delivery = top complaints | Supplier SLA audit + QA process improvement | -20% negative reviews |
| ₹211M locked in overstock | Dynamic reorder model using monthly sales velocity | ₹50M+ working capital freed |
| 41-50% discounts yield lowest margin | Cap discount promotions at 30% | +2-3% profit margin |
| October peak is 1.8× average | Procurement buffer 45 days pre-Diwali | 0 stockouts during peak |
| 14.4% return rate | Return reason classification + supplier flagging | -3-5% return rate |



*Built as a portfolio project demonstrating end-to-end analytics capability across data engineering, statistical analysis, machine learning, and business intelligence.*
