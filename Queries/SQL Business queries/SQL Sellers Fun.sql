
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