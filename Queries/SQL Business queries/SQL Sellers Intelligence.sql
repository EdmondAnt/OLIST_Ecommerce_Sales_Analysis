-- Sellers intelligence: fact table at order x seller grain
-- Output: one row per (order_id, seller_id) within the date range and category.
-- Month, count_orders, count_products_listed and seller-level revenue are
-- derived downstream by aggregating this result.
-- Sign convention: positive day values = late (bad).

DECLARE @start_date date          = '2017-08-01';
DECLARE @end_date   date          = '2018-08-01';
DECLARE @category   nvarchar(100) = 'health_beauty';   -- NULL = all categories

WITH ord AS (   -- date filter first, so every later CTE only touches these orders
    SELECT
        o.order_id,
        o.customer_id,
        o.order_status,
        o.order_purchase_timestamp,
        o.order_approved_at,
        o.order_delivered_carrier_date,
        o.order_delivered_customer_date,
        o.order_estimated_delivery_date
    FROM olist.orders AS o
    WHERE o.order_purchase_timestamp <  @end_date
),

prod AS (       -- category filter
    SELECT p.product_id
    FROM olist.products AS p
    LEFT JOIN olist.category_translation AS t
        ON t.product_category_name = p.product_category_name
    WHERE COALESCE(t.product_category_name_english, p.product_category_name) = @category
),

items AS (      -- order x seller grain, category-filtered
    SELECT
        i.order_id,
        i.seller_id,
        COUNT(*)                   AS item_count,
        SUM(i.price)               AS gmv,
        SUM(i.freight_value)       AS freight,
        MIN(i.shipping_limit_date) AS shipping_limit_date
    FROM olist.order_items AS i
    JOIN ord  ON ord.order_id    = i.order_id
    JOIN prod ON prod.product_id = i.product_id
    GROUP BY i.order_id, i.seller_id
),

seller_cnt AS ( -- all sellers in the order, regardless of category filter
    SELECT
        i.order_id,
        COUNT(DISTINCT i.seller_id) AS sellers_in_order
    FROM olist.order_items AS i
    JOIN ord ON ord.order_id = i.order_id
    GROUP BY i.order_id
),

rev AS (        -- reviews can be duplicated per order, so collapse to one row
    SELECT
        r.order_id,
        AVG(r.review_score * 1.0) AS review_score
    FROM olist.reviews AS r
    JOIN ord ON ord.order_id = r.order_id
    GROUP BY r.order_id
)

SELECT
    o.order_purchase_timestamp,
    i.seller_id,
    s.seller_city,
    s.seller_state,
    o.order_id,
    c.customer_unique_id,
    c.customer_state,
    o.order_status,
    i.item_count,
    i.gmv,
    i.freight,
    sc.sellers_in_order,
    r.review_score,
    DATEDIFF(DAY,  o.order_estimated_delivery_date, o.order_delivered_customer_date) AS days_late_vs_estimate,
    DATEDIFF(DAY,  i.shipping_limit_date,           o.order_delivered_carrier_date)  AS days_late_handover,
    DATEDIFF(HOUR, o.order_purchase_timestamp,      o.order_approved_at)             AS hours_to_approval,
    CASE WHEN o.order_status = 'canceled'         THEN 1 ELSE 0 END                  AS is_cancelled,
    CASE WHEN s.seller_state = c.customer_state   THEN 1 ELSE 0 END                  AS same_state
FROM items AS i
JOIN ord AS o
    ON o.order_id = i.order_id
JOIN olist.customers AS c
    ON c.customer_id = o.customer_id
JOIN seller_cnt AS sc
    ON sc.order_id = i.order_id
LEFT JOIN olist.sellers AS s
    ON s.seller_id = i.seller_id
LEFT JOIN rev AS r
    ON r.order_id = i.order_id
; 