-- Original query took 7 minutes to run, optimised version with temporary tables
-- dropped run time to few seconds.

DROP TABLE IF EXISTS #ord, #prod_cat;

DECLARE @end_date date          = '2018-08-01';
DECLARE @category nvarchar(100) = N'health_beauty';

-- Shared pieces, computed once
SELECT o.order_id, o.customer_id, o.order_status, o.order_purchase_timestamp,
       o.order_approved_at, o.order_delivered_carrier_date,
       o.order_delivered_customer_date, o.order_estimated_delivery_date
INTO #ord
FROM olist.orders AS o
WHERE o.order_purchase_timestamp < @end_date;
CREATE UNIQUE CLUSTERED INDEX ix_ord ON #ord (order_id);

SELECT p.product_id,
       COALESCE(t.product_category_name_english, p.product_category_name) AS category_name
INTO #prod_cat
FROM olist.products AS p
LEFT JOIN olist.category_translation AS t
    ON t.product_category_name = p.product_category_name;
CREATE UNIQUE CLUSTERED INDEX ix_prod ON #prod_cat (product_id);

-- QUERY 1: fact table, order x seller grain
WITH items AS (
    SELECT i.order_id, i.seller_id,
           COUNT(*)                   AS item_count,
           SUM(i.price)               AS gmv,
           SUM(i.freight_value)       AS freight,
           MIN(i.shipping_limit_date) AS shipping_limit_date
    FROM olist.order_items AS i
    JOIN #ord      AS o  ON o.order_id    = i.order_id
    JOIN #prod_cat AS pc ON pc.product_id = i.product_id
    WHERE pc.category_name = @category
    GROUP BY i.order_id, i.seller_id
),
order_cnt AS (
    SELECT i.order_id,
           COUNT(DISTINCT i.seller_id) AS sellers_in_order,
           COUNT(*)                    AS items_in_order
    FROM olist.order_items AS i
    JOIN #ord AS o ON o.order_id = i.order_id
    GROUP BY i.order_id
),
rev AS (
    SELECT r.order_id, AVG(r.review_score * 1.0) AS review_score
    FROM olist.reviews AS r
    JOIN #ord AS o ON o.order_id = r.order_id
    GROUP BY r.order_id
)
SELECT
    o.order_purchase_timestamp,
    i.seller_id, s.seller_city, s.seller_state,
    o.order_id, c.customer_unique_id, c.customer_state, o.order_status,
    i.item_count, i.gmv, i.freight,
    oc.sellers_in_order, oc.items_in_order,
    r.review_score,

    -- delivery metrics (positive = late)
    DATEDIFF(DAY,  o.order_estimated_delivery_date, o.order_delivered_customer_date) AS days_late_vs_estimate,
    DATEDIFF(DAY,  i.shipping_limit_date,           o.order_delivered_carrier_date)  AS days_late_handover,
    DATEDIFF(HOUR, o.order_purchase_timestamp,      o.order_approved_at)             AS hours_to_approval,

    -- flags
    CASE WHEN o.order_status = 'canceled'       THEN 1 ELSE 0 END AS is_cancelled,
    CASE WHEN s.seller_state = c.customer_state THEN 1 ELSE 0 END AS same_state,
    CASE WHEN oc.sellers_in_order = 1
          AND oc.items_in_order   = i.item_count THEN 1 ELSE 0 END AS is_clean_order
FROM items AS i
JOIN #ord AS o              ON o.order_id    = i.order_id
JOIN olist.customers AS c   ON c.customer_id = o.customer_id
JOIN order_cnt AS oc        ON oc.order_id   = i.order_id
LEFT JOIN olist.sellers AS s ON s.seller_id  = i.seller_id
LEFT JOIN rev AS r          ON r.order_id    = i.order_id
OPTION (RECOMPILE);


-- QUERY 2: seller dimension, one row per seller
-- QUERY 2: seller dimension (sales + category share inputs + acquisition funnel)
-- One row per seller_id.
WITH seller_sales AS (
    SELECT
        i.seller_id,
        SUM(i.price)                                                         AS gmv_total,
        SUM(CASE WHEN pc.category_name = @category THEN i.price ELSE 0 END)  AS gmv_category,
        COUNT(DISTINCT i.order_id)                                           AS orders_total,
        COUNT(DISTINCT i.product_id)                                         AS products_sold,
        MIN(CASE WHEN o.order_status NOT IN ('canceled', 'unavailable')
                 THEN o.order_purchase_timestamp END)                        AS first_sale_date
    FROM olist.order_items AS i
    JOIN #ord      AS o  ON o.order_id    = i.order_id
    JOIN #prod_cat AS pc ON pc.product_id = i.product_id
    GROUP BY i.seller_id
),

deal AS (       -- guard: keep one closed deal per seller (earliest win)
    SELECT
        d.seller_id, d.mql_id, d.won_date, d.business_segment, d.lead_type,
        d.lead_behaviour_profile, d.business_type, d.has_company, d.has_gtin,
        d.declared_monthly_revenue, d.declared_product_catalog_size,
        d.sdr_id, d.sr_id,
        ROW_NUMBER() OVER (PARTITION BY d.seller_id ORDER BY d.won_date) AS rn
    FROM olist.closed_deals AS d
    WHERE d.won_date < @end_date          -- ignore wins after the data cut-off
)

SELECT
    s.seller_id,
    s.seller_city,
    s.seller_state,

    -- sales (inputs for category_share / seller_type in pandas)
    ss.gmv_total,
    ss.gmv_category,
    ss.orders_total,
    ss.products_sold,
    ss.first_sale_date,

    -- funnel attributes (NULL for organic / unattributed sellers)
    CASE WHEN d.seller_id IS NULL THEN 'organic_or_unattributed'
         WHEN m.origin IN ('direct_traffic', 'referral')            THEN 'direct_referral'
         WHEN m.origin IN ('email', 'display', 'other_publicities') THEN 'other_marketing'
         ELSE COALESCE(m.origin, 'unknown') END                  AS acquisition_channel,
    CASE WHEN d.seller_id IS NULL THEN 0 ELSE 1 END              AS is_funnel_seller,
    m.landing_page_id,
    m.first_contact_date,
    d.won_date,
    d.business_segment,
    d.lead_type,
    d.lead_behaviour_profile,
    d.business_type,
    d.has_company,
    d.has_gtin,
    d.declared_monthly_revenue,
    d.declared_product_catalog_size,
    d.sdr_id,
    d.sr_id,

    -- funnel timings
    DATEDIFF(DAY, m.first_contact_date, d.won_date)              AS days_to_close,
    DATEDIFF(DAY, d.won_date, ss.first_sale_date)                AS days_to_first_sale,  -- negative = sold before the win

    -- activation flags (use only is_mature_90d = 1 rows for activation rates)
    CASE WHEN ss.first_sale_date IS NOT NULL THEN 1 ELSE 0 END   AS is_activated,
    CASE WHEN d.won_date <= DATEADD(DAY, -90, @end_date)
         THEN 1 ELSE 0 END                                       AS is_mature_90d,
    CASE WHEN ss.first_sale_date <= DATEADD(DAY, 90, d.won_date)
         THEN 1 ELSE 0 END                                       AS activated_90d
FROM olist.sellers AS s
LEFT JOIN seller_sales AS ss ON ss.seller_id = s.seller_id
LEFT JOIN deal         AS d  ON d.seller_id  = s.seller_id AND d.rn = 1
LEFT JOIN olist.marketing_qualified_leads AS m ON m.mql_id = d.mql_id;