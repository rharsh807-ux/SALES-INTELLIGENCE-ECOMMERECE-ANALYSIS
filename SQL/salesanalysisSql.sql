-- Sales Intelligence SQL Analysis
-- Author: Harsh Raj

--BASIC BUSINESS METRICS

--1.Total Revenue
SELECT 
    ROUND(SUM(oi.price + oi.freight_value), 2) AS total_revenue
    FROM olist_order_items_dataset oi;


--2.Total Orders (Delivered Only)
SELECT 
    COUNT(DISTINCT order_id) AS total_orders
FROM olist_orders_dataset
WHERE order_status = 'delivered';

--3.Average Order Value (AOV)
SELECT 
    ROUND(SUM(oi.price + oi.freight_value) 
          / COUNT(DISTINCT oi.order_id), 2) AS avg_order_value
FROM olist_order_items_dataset oi;

--BASIC BUSINESS METRICS

--1.monthly revenue trend 
SELECT 
    MONTH(o.order_purchase_timestamp) AS months,
    ROUND(SUM(oi.price + oi.freight_value), 2) AS monthly_revenue
FROM olist_orders_dataset o
JOIN olist_order_items_dataset oi 
    ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
GROUP BY months
ORDER BY months;

--2.month over month growth 
with monthly_revenue as (
	SELECT 
    MONTH(o.order_purchase_timestamp) AS months,
    ROUND(SUM(oi.price + oi.freight_value), 2) AS revenue
FROM olist_orders_dataset o
JOIN olist_order_items_dataset oi 
    ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
GROUP BY months) 
select months,
    revenue,
    LAG(revenue) OVER (ORDER BY months) AS previous_month,
    ROUND(
        ((revenue - LAG(revenue) OVER (ORDER BY months)) 
        / LAG(revenue) OVER (ORDER BY months)) * 100, 2
    ) AS mom_growth_percent
FROM monthly_revenue;

--CUSTOMER ANALYSIS

--1.Repeat Customer Rate
WITH customer_orders AS (
    SELECT 
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS order_count
    FROM olist_customers_dataset c
    JOIN olist_orders_dataset o 
        ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)

SELECT 
    ROUND(
        (COUNT(CASE WHEN order_count > 1 THEN 1 END) * 100.0)
        / COUNT(*), 2
    ) AS repeat_customer_rate
FROM customer_orders;

--2.top 10 Customers by Revenue
SELECT 
    c.customer_unique_id,
    ROUND(SUM(oi.price + oi.freight_value), 2) AS total_spent
FROM olist_customers_dataset c
JOIN olist_orders_dataset o 
    ON c.customer_id = o.customer_id
JOIN olist_order_items_dataset oi 
    ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
GROUP BY c.customer_unique_id
ORDER BY total_spent DESC
--LIMIT 10;//using limit to get top 10 customers by total spent is not supported in vs code

--PRODUCT ANALYSIS

--top 10 Product Categories by Revenue
SELECT 
    p.product_category_name,
    ROUND(SUM(oi.price + oi.freight_value), 2) AS category_revenue
FROM olist_products_dataset p
JOIN olist_order_items_dataset oi 
    ON p.product_id = oi.product_id
JOIN olist_orders_dataset o 
    ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY p.product_category_name
ORDER BY category_revenue DESC
--LIMIT 10;

--PAYMENT ANALYSIS

--Revenue by Payment Type
SELECT 
    op.payment_type,
    ROUND(SUM(op.payment_value), 2) AS revenue
FROM olist_order_payments_dataset op
GROUP BY op.payment_type
ORDER BY revenue DESC;

--ADVANCED ANALYSIS

--1.Pareto (80/20 Rule)
WITH customer_revenue AS (
    SELECT 
        c.customer_unique_id,
        ROUND(SUM(oi.price + oi.freight_value),2) AS revenue
    FROM olist_customers_dataset c
    JOIN olist_orders_dataset o 
        ON c.customer_id = o.customer_id
    JOIN olist_order_items_dataset oi 
        ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
),

ordered_revenue AS (
    SELECT *,
        SUM(revenue) OVER () AS total_revenue,
        SUM(revenue) OVER (ORDER BY revenue DESC)
            AS cumulative_revenue
    FROM customer_revenue
)

SELECT *,
    ROUND((cumulative_revenue / total_revenue) * 100, 2) 
        AS cumulative_percent
FROM ordered_revenue;

--2.RFM(receny,frequency,monetary) in SQL
WITH snapshot AS (
    SELECT MAX(order_purchase_timestamp) AS max_date
    FROM olist_orders_dataset
),

rfm AS (
    SELECT 
        c.customer_unique_id,
        (SELECT max_date FROM snapshot) 
            - MAX(o.order_purchase_timestamp) AS recency,
        COUNT(DISTINCT o.order_id) AS frequency,
        SUM(oi.price + oi.freight_value) AS monetary
    FROM olist_customers_dataset c
    JOIN olist_orders_dataset o 
        ON c.customer_id = o.customer_id
    JOIN olist_order_items_dataset oi 
        ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)

SELECT * FROM rfm;