-- Calculate Total number of customers, unique customer increase, 
--churn rate(users at the beginning of period - users at the end/users at the beginning of period)
-- Repeat purchase rate 
DECLARE @start_date         date          = '2017-08-01';
DECLARE @end_date           date          = '2018-08-01'; 
DECLARE @category           nvarchar(100) = 'health_beauty';

WITH latest_location AS (
    -- 1. Get only the most recent location per customer (across all orders)
    SELECT 
        c.customer_unique_id,
        c.customer_zip_code_prefix,
        c.customer_state,
        c.customer_city,
        ROW_NUMBER() OVER (
            PARTITION BY c.customer_unique_id 
            ORDER BY o.order_purchase_timestamp DESC
        ) AS rn
    FROM olist.customers AS c
    JOIN olist.orders AS o 
        ON c.customer_id = o.customer_id
),
category_orders AS (
    -- 2. Get ALL delivered orders for the target category (up to @end_date)
    SELECT DISTINCT
        o.order_id,
        o.order_purchase_timestamp,
        c.customer_unique_id
    FROM olist.orders AS o
    JOIN olist.customers AS c 
        ON c.customer_id = o.customer_id
    JOIN olist.order_items AS i 
        ON o.order_id = i.order_id
    JOIN olist.products AS p 
        ON p.product_id = i.product_id
    JOIN olist.category_translation AS t 
        ON t.product_category_name = p.product_category_name
    WHERE o.order_status = 'delivered'
      AND t.product_category_name_english = @category
      AND o.order_purchase_timestamp < DATEADD(day, 1, @end_date)
)
-- 3. Output a clean order-level dataset for Python
SELECT 
    co.order_id,
    co.customer_unique_id,
    co.order_purchase_timestamp,
    ll.customer_zip_code_prefix,
    ll.customer_state,
    ll.customer_city
FROM category_orders AS co
JOIN latest_location AS ll 
    ON co.customer_unique_id = ll.customer_unique_id
WHERE ll.rn = 1;



