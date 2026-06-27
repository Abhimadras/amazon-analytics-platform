-- ============================================================
-- Amazon Analytics Platform — Business Analysis Queries
-- Each query is production-grade with business context
-- ============================================================


-- ╔══════════════════════════════════════════════════════════════╗
-- ║  SECTION 1: REVENUE & SALES PERFORMANCE                     ║
-- ╚══════════════════════════════════════════════════════════════╝

-- Q1: Monthly Revenue Trend (3 years)
-- Business Use: Identify seasonality and growth trajectory
SELECT
    DATE_TRUNC('month', order_date)       AS month,
    COUNT(DISTINCT order_id)              AS total_orders,
    SUM(CASE WHEN order_status = 'Delivered' THEN revenue ELSE 0 END) AS gross_revenue,
    SUM(CASE WHEN order_status = 'Delivered' THEN profit  ELSE 0 END) AS gross_profit,
    ROUND(
        SUM(CASE WHEN order_status = 'Delivered' THEN profit ELSE 0 END) * 100.0
        / NULLIF(SUM(CASE WHEN order_status = 'Delivered' THEN revenue ELSE 0 END), 0),
    2)                                    AS profit_margin_pct
FROM sales
GROUP BY 1
ORDER BY 1;


-- Q2: Top 10 Revenue-Generating Products
-- Business Use: Double down on bestsellers for inventory and marketing
SELECT
    product_name,
    category,
    COUNT(DISTINCT order_id)                           AS orders,
    SUM(quantity)                                      AS units_sold,
    ROUND(SUM(revenue)::NUMERIC, 0)                   AS total_revenue,
    ROUND(SUM(profit)::NUMERIC, 0)                    AS total_profit,
    ROUND(AVG(margin_pct), 1)                         AS avg_margin_pct
FROM sales
WHERE order_status = 'Delivered'
GROUP BY product_name, category
ORDER BY total_revenue DESC
LIMIT 10;


-- Q3: Revenue by Category with YoY Growth
-- Business Use: Portfolio analysis — which categories are growing?
WITH yearly AS (
    SELECT
        category,
        EXTRACT(YEAR FROM order_date)  AS yr,
        SUM(revenue)                   AS revenue
    FROM sales
    WHERE order_status = 'Delivered'
    GROUP BY 1, 2
)
SELECT
    y2.category,
    ROUND(y1.revenue::NUMERIC,0)   AS revenue_2023,
    ROUND(y2.revenue::NUMERIC,0)   AS revenue_2024,
    ROUND((y2.revenue - y1.revenue) * 100.0 / NULLIF(y1.revenue,0), 1) AS yoy_growth_pct
FROM yearly y1
JOIN yearly y2 ON y1.category = y2.category
    AND y1.yr = 2023 AND y2.yr = 2024
ORDER BY yoy_growth_pct DESC;


-- Q4: Pareto Analysis — 80/20 Rule on Products
-- Business Use: Identify the critical few products driving most revenue
WITH product_rev AS (
    SELECT
        product_name,
        SUM(revenue) AS revenue
    FROM sales
    WHERE order_status = 'Delivered'
    GROUP BY product_name
),
ranked AS (
    SELECT
        product_name,
        revenue,
        SUM(revenue) OVER (ORDER BY revenue DESC) AS cumulative_revenue,
        SUM(revenue) OVER ()                      AS total_revenue
    FROM product_rev
)
SELECT
    product_name,
    ROUND(revenue::NUMERIC, 0)                        AS revenue,
    ROUND(cumulative_revenue * 100.0 / total_revenue, 1) AS cumulative_pct
FROM ranked
ORDER BY revenue DESC
LIMIT 30;


-- Q5: Average Order Value by Payment Mode
-- Business Use: Optimize checkout experience; EMI drives larger baskets
SELECT
    payment_mode,
    COUNT(order_id)                          AS orders,
    ROUND(AVG(revenue)::NUMERIC, 0)         AS avg_order_value,
    ROUND(SUM(revenue)::NUMERIC, 0)         AS total_revenue
FROM sales
WHERE order_status = 'Delivered'
GROUP BY payment_mode
ORDER BY avg_order_value DESC;


-- ╔══════════════════════════════════════════════════════════════╗
-- ║  SECTION 2: CUSTOMER ANALYTICS                              ║
-- ╚══════════════════════════════════════════════════════════════╝

-- Q6: Customer Purchase Frequency Distribution
-- Business Use: Understand how many customers are one-time vs repeat buyers
SELECT
    order_count_bucket,
    COUNT(*) AS customers,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 1) AS pct_of_customers
FROM (
    SELECT
        customer_id,
        CASE
            WHEN COUNT(order_id) = 1  THEN '1 Order (One-time)'
            WHEN COUNT(order_id) <= 3 THEN '2-3 Orders'
            WHEN COUNT(order_id) <= 7 THEN '4-7 Orders'
            WHEN COUNT(order_id) <= 15 THEN '8-15 Orders'
            ELSE '16+ Orders (Champions)'
        END AS order_count_bucket
    FROM sales
    WHERE order_status = 'Delivered'
    GROUP BY customer_id
) sub
GROUP BY order_count_bucket
ORDER BY MIN(order_count_bucket);


-- Q7: RFM Scoring
-- Business Use: Segment customers for targeted campaigns
WITH rfm_base AS (
    SELECT
        customer_id,
        MAX(order_date)                               AS last_order_date,
        CURRENT_DATE - MAX(order_date)::DATE          AS recency_days,
        COUNT(DISTINCT order_id)                      AS frequency,
        ROUND(SUM(revenue)::NUMERIC, 0)              AS monetary
    FROM sales
    WHERE order_status = 'Delivered'
    GROUP BY customer_id
),
rfm_scored AS (
    SELECT *,
        NTILE(5) OVER (ORDER BY recency_days DESC)  AS R,  -- lower recency = higher score
        NTILE(5) OVER (ORDER BY frequency)          AS F,
        NTILE(5) OVER (ORDER BY monetary)           AS M
    FROM rfm_base
)
SELECT
    customer_id,
    recency_days,
    frequency,
    monetary,
    R, F, M,
    (R*100 + F*10 + M)                              AS rfm_score,
    CASE
        WHEN R >= 4 AND F >= 4 AND M >= 4           THEN 'Champions'
        WHEN R >= 3 AND F >= 3                      THEN 'Loyal Customers'
        WHEN R >= 4 AND F <= 2                      THEN 'New Customers'
        WHEN R >= 3 AND F >= 1 AND M >= 3           THEN 'Potential Loyalists'
        WHEN R = 2 AND F >= 2                       THEN 'At Risk'
        WHEN R <= 2 AND F >= 3                      THEN 'Cannot Lose Them'
        ELSE                                             'Lost Customers'
    END AS segment
FROM rfm_scored
ORDER BY rfm_score DESC;


-- Q8: Customer Lifetime Value (CLV) Top 20
-- Business Use: Identify VIP customers for retention programs
SELECT
    s.customer_id,
    c.customer_name,
    c.city,
    c.customer_tier,
    COUNT(DISTINCT s.order_id)                  AS total_orders,
    ROUND(SUM(s.revenue)::NUMERIC, 0)          AS lifetime_revenue,
    ROUND(AVG(s.revenue)::NUMERIC, 0)          AS avg_order_value,
    MIN(s.order_date)                           AS first_order,
    MAX(s.order_date)                           AS last_order
FROM sales s
JOIN customers c USING (customer_id)
WHERE s.order_status = 'Delivered'
GROUP BY s.customer_id, c.customer_name, c.city, c.customer_tier
ORDER BY lifetime_revenue DESC
LIMIT 20;


-- Q9: Repeat Purchase Rate
-- Business Use: Core retention KPI
SELECT
    ROUND(
        COUNT(CASE WHEN order_count > 1 THEN 1 END) * 100.0
        / COUNT(*),
    1) AS repeat_purchase_rate_pct,
    COUNT(CASE WHEN order_count = 1 THEN 1 END) AS one_time_customers,
    COUNT(CASE WHEN order_count > 1 THEN 1 END) AS repeat_customers
FROM (
    SELECT customer_id, COUNT(DISTINCT order_id) AS order_count
    FROM sales
    WHERE order_status = 'Delivered'
    GROUP BY customer_id
) sub;


-- Q10: City-wise Revenue Ranking
-- Business Use: Geo targeting for ads and logistics
SELECT
    c.city,
    COUNT(DISTINCT s.customer_id)         AS unique_customers,
    COUNT(DISTINCT s.order_id)            AS total_orders,
    ROUND(SUM(s.revenue)::NUMERIC, 0)    AS total_revenue,
    ROUND(AVG(s.revenue)::NUMERIC, 0)    AS avg_order_value
FROM sales s
JOIN customers c USING (customer_id)
WHERE s.order_status = 'Delivered'
GROUP BY c.city
ORDER BY total_revenue DESC;


-- ╔══════════════════════════════════════════════════════════════╗
-- ║  SECTION 3: DISCOUNT & PRICING ANALYTICS                    ║
-- ╚══════════════════════════════════════════════════════════════╝

-- Q11: Discount Effectiveness Analysis
-- Business Use: Do heavy discounts actually drive proportionally more revenue?
SELECT
    CASE
        WHEN discount_pct = 0         THEN '0% (No Discount)'
        WHEN discount_pct <= 10       THEN '1-10%'
        WHEN discount_pct <= 20       THEN '11-20%'
        WHEN discount_pct <= 30       THEN '21-30%'
        WHEN discount_pct <= 40       THEN '31-40%'
        ELSE                               '41-50%'
    END                                    AS discount_band,
    COUNT(order_id)                        AS orders,
    ROUND(AVG(revenue)::NUMERIC, 0)       AS avg_order_value,
    ROUND(AVG(margin_pct)::NUMERIC, 1)    AS avg_margin_pct,
    ROUND(SUM(revenue)::NUMERIC, 0)       AS total_revenue
FROM sales
WHERE order_status = 'Delivered'
GROUP BY discount_band
ORDER BY MIN(discount_pct);


-- ╔══════════════════════════════════════════════════════════════╗
-- ║  SECTION 4: RETURNS & OPERATIONS                            ║
-- ╚══════════════════════════════════════════════════════════════╝

-- Q12: Return Rate by Category
-- Business Use: High returns signal quality or expectation issues
SELECT
    category,
    COUNT(order_id)                                    AS total_orders,
    SUM(CASE WHEN order_status='Returned' THEN 1 ELSE 0 END) AS returns,
    ROUND(
        SUM(CASE WHEN order_status='Returned' THEN 1 ELSE 0 END) * 100.0
        / COUNT(order_id),
    1)                                                 AS return_rate_pct
FROM sales
GROUP BY category
ORDER BY return_rate_pct DESC;


-- Q13: Delivery Performance
-- Business Use: Logistics SLA monitoring
SELECT
    CASE
        WHEN delivery_days <= 2  THEN 'Express (1-2 days)'
        WHEN delivery_days <= 4  THEN 'Standard (3-4 days)'
        WHEN delivery_days <= 7  THEN 'Slow (5-7 days)'
        ELSE                          'Very Slow (7+ days)'
    END                                     AS delivery_bucket,
    COUNT(order_id)                         AS orders,
    ROUND(COUNT(order_id)*100.0 / SUM(COUNT(order_id)) OVER (), 1) AS pct
FROM sales
WHERE order_status = 'Delivered'
GROUP BY delivery_bucket
ORDER BY MIN(delivery_days);


-- ╔══════════════════════════════════════════════════════════════╗
-- ║  SECTION 5: INVENTORY ANALYTICS                             ║
-- ╚══════════════════════════════════════════════════════════════╝

-- Q14: Stockout & Overstock Risk Products
-- Business Use: Prioritize reorder to avoid lost sales
SELECT
    product_name,
    category,
    stock_qty,
    reorder_level,
    avg_monthly_sales,
    lead_time_days,
    stock_risk,
    ROUND(inventory_value::NUMERIC, 0) AS inventory_value
FROM inventory
WHERE stock_risk IN ('Stockout', 'Low Stock')
ORDER BY stock_qty ASC
LIMIT 20;


-- Q15: Inventory Turnover Rate
-- Business Use: Dead stock costs money — identify slow movers
SELECT
    i.product_name,
    i.category,
    i.stock_qty,
    i.avg_monthly_sales,
    CASE WHEN i.avg_monthly_sales > 0
         THEN ROUND(i.stock_qty::NUMERIC / i.avg_monthly_sales, 1)
         ELSE NULL END                  AS months_of_stock,
    i.stock_risk
FROM inventory i
ORDER BY months_of_stock DESC NULLS LAST
LIMIT 20;
