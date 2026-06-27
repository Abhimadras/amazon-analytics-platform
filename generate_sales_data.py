"""
Dataset 3 Generator - Amazon Analytics Project
Generates 200,000 realistic sales transactions, 20,000 customers, 3 years of data.

Usage:
    python generate_sales_data.py

Output files saved to: data/
    - customers.csv
    - sales.csv
    - inventory.csv
"""

import pandas as pd
import numpy as np
from faker import Faker
import random
from datetime import datetime, timedelta
import os


# PROJECT PATHS

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
DATA_DIR = os.path.join(BASE_DIR, "data")

# This will create data folder automatically if missing
os.makedirs(DATA_DIR, exist_ok=True)

fake = Faker('en_IN')
random.seed(42)
np.random.seed(42)

print("=" * 60)
print("GENERATING DATASET 3: SALES TRANSACTIONS")
print("=" * 60)

# 1. Loading product list from Dataset 1 (amazon.csv)
amazon_file = os.path.join(DATA_DIR, "amazon.csv")

products_df = pd.read_csv(amazon_file)

# Clean prices
def clean_price(x):
    try:
        return float(str(x).replace('₹', '').replace(',', '').strip())
    except:
        return np.nan

products_df['price_clean']    = products_df['discounted_price'].apply(clean_price)
products_df['actual_clean']   = products_df['actual_price'].apply(clean_price)
products_df['discount_clean'] = products_df['discount_percentage'].apply(
    lambda x: float(str(x).replace('%','').strip()) if pd.notnull(x) else 0
)

# Drop rows with bad prices
products_df = products_df.dropna(subset=['price_clean', 'actual_clean'])
products_df = products_df[products_df['price_clean'] > 0]

# Extract top-level category
products_df['main_category'] = products_df['category'].apply(
    lambda x: str(x).split('|')[0].strip()
)

product_ids   = products_df['product_id'].tolist()
product_names = dict(zip(products_df['product_id'], products_df['product_name']))
product_prices= dict(zip(products_df['product_id'], products_df['price_clean']))
product_cats  = dict(zip(products_df['product_id'], products_df['main_category']))

print(f" Loaded {len(product_ids)} products from amazon.csv")

# 2. Generate 20,000 Customers
print("\nGenerating 20,000 customers...")

CUSTOMER_COUNT = 20_000

# Tier weights: 60% regular, 25% loyal, 15% premium
tiers  = random.choices(['Regular', 'Loyal', 'Premium'],
                         weights=[60, 25, 15], k=CUSTOMER_COUNT)
cities = ['Mumbai', 'Delhi', 'Bangalore', 'Hyderabad', 'Chennai',
          'Pune', 'Kolkata', 'Ahmedabad', 'Jaipur', 'Lucknow',
          'Surat', 'Kanpur', 'Nagpur', 'Noida', 'Gurgaon']
city_weights = [15,14,12,8,7,6,5,5,4,4,4,4,4,4,4]

customers = []
for i in range(CUSTOMER_COUNT):
    customers.append({
        'customer_id'   : f'CUST{i+1:05d}',
        'customer_name' : fake.name(),
        'email'         : fake.email(),
        'phone'         : fake.phone_number(),
        'city'          : random.choices(cities, weights=city_weights)[0],
        'state'         : 'India',
        'pincode'       : fake.postcode(),
        'registration_date': fake.date_between(start_date='-4y', end_date='-1y'),
        'customer_tier' : tiers[i],
        'gender'        : random.choice(['Male', 'Female', 'Other'])
    })

customers_df = pd.DataFrame(customers)
customers_output = os.path.join(DATA_DIR, "customers.csv")

customers_df.to_csv(
    customers_output,
    index=False
)
print(f" Saved {len(customers_df)} customers → {customers_output}")

# 3. Generate 200,000 Sales Transactions 
print("\nGenerating 200,000 sales transactions (this takes ~30 seconds)...")

ORDER_COUNT = 200_000
start_date  = datetime(2022, 1, 1)
end_date    = datetime(2024, 12, 31)
date_range  = (end_date - start_date).days

# Seasonal multipliers by month (Indian e-commerce peaks: Oct-Nov Diwali, Jan sale)
seasonal = {1:1.3, 2:0.9, 3:1.0, 4:0.95, 5:0.9, 6:1.0,
            7:1.1, 8:1.1, 9:1.15, 10:1.5, 11:1.8, 12:1.2}

# Tier purchase frequency multipliers
tier_freq = {'Regular': 1, 'Loyal': 3, 'Premium': 6}

statuses = ['Delivered', 'Delivered', 'Delivered', 'Delivered',
            'Returned', 'Cancelled', 'Delivered']

payment_modes = ['Credit Card', 'Debit Card', 'UPI', 'Net Banking', 'COD', 'EMI']
payment_weights = [20, 18, 35, 10, 12, 5]

sales = []
order_id_counter = 1

# Build weighted customer pool (premium/loyal customers order more)
customer_pool = []
for _, row in customers_df.iterrows():
    freq = tier_freq[row['customer_tier']]
    customer_pool.extend([row['customer_id']] * freq)

for _ in range(ORDER_COUNT):
    # Random date (weighted toward more recent)
    day_offset  = int(np.random.triangular(0, date_range * 0.7, date_range))
    order_date  = start_date + timedelta(days=day_offset)
    
    # Apply seasonal weight - resample if unlucky month
    if random.random() > seasonal[order_date.month] / 1.8:
        order_date = start_date + timedelta(days=random.randint(int(date_range*0.6), date_range))
    
    cust_id    = random.choice(customer_pool)
    product_id = random.choice(product_ids)
    price      = product_prices[product_id]
    
    # Quantity: mostly 1, sometimes 2-3
    qty    = random.choices([1, 2, 3, 4], weights=[70, 18, 8, 4])[0]
    
    # Discount: 0-50%
    disc_pct   = random.choices([0, 5, 10, 15, 20, 25, 30, 40, 50],
                                  weights=[10, 10, 15, 15, 15, 10, 10, 8, 7])[0]
    disc_amt   = round(price * qty * disc_pct / 100, 2)
    revenue    = round(price * qty - disc_amt, 2)
    
    # Margin: 8-35%
    margin_pct = round(random.uniform(8, 35), 1)
    profit     = round(revenue * margin_pct / 100, 2)
    
    status     = random.choices(statuses)[0]
    if status == 'Returned':
        revenue = -revenue * 0.9   # partial refund
        profit  = -profit
    elif status == 'Cancelled':
        revenue = 0
        profit  = 0

    delivery_days = random.choices([1, 2, 3, 4, 5, 7, 10],
                                    weights=[5, 15, 25, 20, 15, 10, 10])[0]
    delivery_date = order_date + timedelta(days=delivery_days)

    sales.append({
        'order_id'       : f'ORD{order_id_counter:07d}',
        'customer_id'    : cust_id,
        'product_id'     : product_id,
        'product_name'   : product_names[product_id][:80],
        'category'       : product_cats[product_id],
        'order_date'     : order_date.strftime('%Y-%m-%d'),
        'delivery_date'  : delivery_date.strftime('%Y-%m-%d'),
        'quantity'       : qty,
        'unit_price'     : price,
        'discount_pct'   : disc_pct,
        'discount_amount': abs(disc_amt),
        'revenue'        : revenue,
        'profit'         : profit,
        'margin_pct'     : margin_pct,
        'order_status'   : status,
        'payment_mode'   : random.choices(payment_modes, weights=payment_weights)[0],
        'delivery_days'  : delivery_days,
    })
    order_id_counter += 1

sales_df = pd.DataFrame(sales)
sales_output = os.path.join(DATA_DIR, "sales.csv")

sales_df.to_csv(
    sales_output,
    index=False
)
print(f" Saved {len(sales_df)} sales transactions → {sales_output}")

# 4. Generate Inventory Table 
print("\nGenerating inventory table...")

inventory = []
for pid in product_ids:
    avg_monthly_sales = random.randint(5, 200)
    stock             = random.randint(0, 500)
    reorder_level     = int(avg_monthly_sales * 0.5)
    lead_time_days    = random.choice([3, 5, 7, 10, 14, 21])
    
    if stock == 0:
        risk = 'Stockout'
    elif stock < reorder_level:
        risk = 'Low Stock'
    elif stock > avg_monthly_sales * 6:
        risk = 'Overstock'
    else:
        risk = 'Healthy'
    
    inventory.append({
        'product_id'         : pid,
        'product_name'       : product_names[pid][:80],
        'category'           : product_cats[pid],
        'stock_qty'          : stock,
        'reorder_level'      : reorder_level,
        'lead_time_days'     : lead_time_days,
        'unit_cost'          : round(product_prices[pid] * 0.65, 2),
        'avg_monthly_sales'  : avg_monthly_sales,
        'inventory_value'    : round(stock * product_prices[pid] * 0.65, 2),
        'stock_risk'         : risk,
        'last_restocked_date': fake.date_between(start_date='-90d', end_date='today').strftime('%Y-%m-%d'),
    })

inventory_df = pd.DataFrame(inventory)
inventory_output = os.path.join(DATA_DIR, "inventory.csv")

inventory_df.to_csv(
    inventory_output,
    index=False
)
print(f" Saved {len(inventory_df)} inventory records → {inventory_output}")

#  5. Summary

print("\n" + "=" * 60)
print("GENERATION COMPLETE — SUMMARY")
print("=" * 60)
print(f"  Products   : {len(product_ids):>8,}")
print(f"  Customers  : {len(customers_df):>8,}")
print(f"  Orders     : {len(sales_df):>8,}")
print(f"  Inventory  : {len(inventory_df):>8,}")
print(f"\n  Date Range : {sales_df['order_date'].min()} → {sales_df['order_date'].max()}")
print(f"  Total Revenue  : ₹{sales_df[sales_df['revenue']>0]['revenue'].sum():>15,.0f}")
print(f"  Total Profit   : ₹{sales_df[sales_df['profit']>0]['profit'].sum():>15,.0f}")
print(f"  Avg Order Value: ₹{sales_df[sales_df['revenue']>0]['revenue'].mean():>15,.1f}")
print(f"\n  Delivered  : {(sales_df['order_status']=='Delivered').sum():>8,}")
print(f"  Returned   : {(sales_df['order_status']=='Returned').sum():>8,}")
print(f"  Cancelled  : {(sales_df['order_status']=='Cancelled').sum():>8,}")
print("\n All files saved in data/")
