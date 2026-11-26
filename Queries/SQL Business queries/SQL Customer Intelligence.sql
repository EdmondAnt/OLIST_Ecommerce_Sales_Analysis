DECLARE @category           nvarchar(100) = 'health_beauty';

WITH latest_location AS (
    -- 1. Deduplicate customer location using their most recent order
    SELECT 
        c.customer_unique_id,
        c.customer_state,
        c.customer_city,
        c.customer_zip_code_prefix,
        ROW_NUMBER() OVER (
            PARTITION BY c.customer_unique_id 
            ORDER BY o.order_purchase_timestamp DESC
        ) AS rn
    FROM olist.customers AS c
    JOIN olist.orders AS o 
        ON c.customer_id = o.customer_id
),
order_items_agg AS (
    SELECT 
        i.order_id,
        COUNT(i.order_item_id) AS item_count,
        SUM(i.price) AS items_price,
        SUM(i.freight_value) AS freight_value,
        MAX(t.product_category_name_english) AS primary_category,
        -- Flag if the order contains at least one Health & Beauty item
        MAX(CASE 
            WHEN t.product_category_name_english = @category THEN 1 
            ELSE 0 
        END) AS is_health_beauty
    FROM olist.order_items AS i
    LEFT JOIN olist.products AS p 
        ON i.product_id = p.product_id
    LEFT JOIN olist.category_translation AS t 
        ON p.product_category_name = t.product_category_name
    GROUP BY i.order_id
),
order_payments_agg AS (
    -- 3. Aggregate payments to order level (captures primary method & max installments)
    SELECT 
        order_id,
        SUM(payment_value) AS total_payment_value,
        MAX(payment_installments) AS max_installments,
        MAX(CASE WHEN payment_sequential = 1 THEN payment_type END) AS primary_payment_type
    FROM olist.payments
    GROUP BY order_id
),
order_reviews_agg AS (
    -- 4. Aggregate reviews to order level (handles rare duplicate reviews per order)
    SELECT 
        order_id,
        AVG(CAST(review_score AS FLOAT)) AS review_score,
        MAX(CASE WHEN review_comment_message IS NOT NULL AND LEN(review_comment_message) > 0 THEN 1 ELSE 0 END) AS has_written_review
    FROM olist.reviews
    GROUP BY order_id
)
-- 5. Final clean order-level table ready for Python
SELECT 
    o.order_id,
    c.customer_unique_id,
    ll.customer_state,
    ll.customer_city,
    ll.customer_zip_code_prefix,
    o.order_purchase_timestamp,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,
    DATEDIFF(day, o.order_purchase_timestamp, o.order_delivered_customer_date) AS actual_delivery_days,
    DATEDIFF(day, o.order_estimated_delivery_date, o.order_delivered_customer_date) AS days_vs_estimate, -- Positive = late
    oi.primary_category,
    oi.item_count,
    oi.items_price,
    oi.freight_value,
    op.primary_payment_type,
    op.max_installments,
    op.total_payment_value,
    orv.review_score,
    orv.has_written_review,
    oi.is_health_beauty
FROM olist.orders AS o
JOIN olist.customers AS c 
    ON o.customer_id = c.customer_id
JOIN latest_location AS ll 
    ON c.customer_unique_id = ll.customer_unique_id AND ll.rn = 1
LEFT JOIN order_items_agg AS oi 
    ON o.order_id = oi.order_id
LEFT JOIN order_payments_agg AS op 
    ON o.order_id = op.order_id
LEFT JOIN order_reviews_agg AS orv 
    ON o.order_id = orv.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL;