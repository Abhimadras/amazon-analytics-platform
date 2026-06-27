-- ============================================================
-- Amazon Analytics Platform — Schema Definition
-- Database: PostgreSQL 14+  |  Author: [Your Name]
-- ============================================================

-- Drop tables if re-running
DROP TABLE IF EXISTS reviews    CASCADE;
DROP TABLE IF EXISTS inventory  CASCADE;
DROP TABLE IF EXISTS sales      CASCADE;
DROP TABLE IF EXISTS products   CASCADE;
DROP TABLE IF EXISTS customers  CASCADE;

-- ── CUSTOMERS ───────────────────────────────────────────────────
CREATE TABLE customers (
    customer_id        VARCHAR(10)  PRIMARY KEY,
    customer_name      VARCHAR(100) NOT NULL,
    email              VARCHAR(100),
    phone              VARCHAR(30),
    city               VARCHAR(50),
    state              VARCHAR(50),
    pincode            VARCHAR(10),
    registration_date  DATE,
    customer_tier      VARCHAR(20)  CHECK (customer_tier IN ('Regular','Loyal','Premium')),
    gender             VARCHAR(10)
);

-- ── PRODUCTS ────────────────────────────────────────────────────
CREATE TABLE products (
    product_id          VARCHAR(20)  PRIMARY KEY,
    product_name        VARCHAR(500),
    category            VARCHAR(200),
    main_category       VARCHAR(100),
    discounted_price    NUMERIC(12,2),
    actual_price        NUMERIC(12,2),
    discount_percentage NUMERIC(5,2),
    rating              NUMERIC(3,1),
    rating_count        INTEGER,
    about_product       TEXT
);

-- ── SALES ───────────────────────────────────────────────────────
CREATE TABLE sales (
    order_id        VARCHAR(12)  PRIMARY KEY,
    customer_id     VARCHAR(10)  REFERENCES customers(customer_id),
    product_id      VARCHAR(20)  REFERENCES products(product_id),
    product_name    VARCHAR(100),
    category        VARCHAR(100),
    order_date      DATE         NOT NULL,
    delivery_date   DATE,
    quantity        INTEGER      DEFAULT 1,
    unit_price      NUMERIC(12,2),
    discount_pct    NUMERIC(5,2),
    discount_amount NUMERIC(12,2),
    revenue         NUMERIC(14,2),
    profit          NUMERIC(14,2),
    margin_pct      NUMERIC(5,2),
    order_status    VARCHAR(20)  CHECK (order_status IN ('Delivered','Returned','Cancelled')),
    payment_mode    VARCHAR(30),
    delivery_days   INTEGER
);

-- ── REVIEWS ─────────────────────────────────────────────────────
CREATE TABLE reviews (
    review_id          INTEGER      PRIMARY KEY,
    product_id         VARCHAR(20),
    user_id            VARCHAR(50),
    profile_name       VARCHAR(100),
    helpfulness_num    INTEGER,
    helpfulness_den    INTEGER,
    score              INTEGER      CHECK (score BETWEEN 1 AND 5),
    review_date        DATE,
    summary            TEXT,
    review_text        TEXT,
    sentiment          VARCHAR(10)  -- filled by Python later
);

-- ── INVENTORY ───────────────────────────────────────────────────
CREATE TABLE inventory (
    product_id          VARCHAR(20) PRIMARY KEY REFERENCES products(product_id),
    product_name        VARCHAR(100),
    category            VARCHAR(100),
    stock_qty           INTEGER,
    reorder_level       INTEGER,
    lead_time_days      INTEGER,
    unit_cost           NUMERIC(12,2),
    avg_monthly_sales   INTEGER,
    inventory_value     NUMERIC(14,2),
    stock_risk          VARCHAR(20),
    last_restocked_date DATE
);

-- ── INDEXES (for query performance) ─────────────────────────────
CREATE INDEX idx_sales_customer ON sales(customer_id);
CREATE INDEX idx_sales_product  ON sales(product_id);
CREATE INDEX idx_sales_date     ON sales(order_date);
CREATE INDEX idx_sales_status   ON sales(order_status);
CREATE INDEX idx_reviews_score  ON reviews(score);
