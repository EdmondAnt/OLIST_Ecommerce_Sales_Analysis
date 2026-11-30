![Olist_logo](Assets/logo_olist.svg)

# Olist Health & Beauty Category Analysis
Edmond Antonian, 2026.10
Tools used: T-SQL, Python

## 1. Business Background
### 1.1 Client Background

**Olist** is a Brazilian ecommerce company that offers a wide range of online retail tools. These include a marketplace, an ERP system, marketplace integration, credit and financial services, a point-of-sale (POS) system and shipping.

This analysis uses **Olist** order data from September 2016 to October 2018. For the financial year, I use August 2017 to July 2018, the most recent period with complete data.

In this period, the dataset covers about 70k unique customers and more than 2.5k sellers, spread across almost all of Brazil. Revenue between August 2017 and July 2018 reached R$9.9 million (Brazilian reals) and grew steadily year on year.

Health and Beauty was one of the biggest contributors to this growth. In a separate comparison using the category-growth query's 11-month windows (1 Oct 2016–31 Aug 2017 and 1 Oct 2017–31 Aug 2018), its revenue rose by around 280%, from almost R$250k to R$916k, alongside a sharp rise in orders. These comparison windows are not the August 2017–July 2018 financial year.

### 1.2 Purpose and Audience
This report is written for the Category Management team and the Head of Operations. It reviews the category's performance over the last complete year, covering:
- sales trends
- customers and their satisfaction
- delivery performance
- seller growth
- the main factors behind these results

## 2. Key Metrics

- **Sales**
  - *Revenue (gross merchandise value, GMV):* sum of item prices, excluding delivery charges;
  - *Orders:* number of orders placed
  - *Units:* number of items sold
  - *Average order value (AOV):* revenue divided by number of orders
  - *Category share:* Health and Beauty revenue as a percentage of total Olist revenue
- **Customers**
  - *Unique customers:* people who bought at least once
  - *Repeat purchase rate:* share of customers who ordered more than once
- **Logistics**
  - *Delivery time:* days from purchase to arrival at the customer
  - *Late-delivery rate:* share of orders that arrived after the estimated date
  - *Freight share:* delivery charge as a percentage of item price
- **Customer Satisfaction**
  - *Average review score:* from 1 (worst) to 5 (best)
  - *Low-score share:* percentage of reviews scoring 1 or 2
- **Sellers and Geography**
  - *Seller concentration:* share of revenue coming from the top sellers
  - *Revenue by state:* where the category sells best


## 3. Database Structure and ERD

![ERD](Assets/DB_Schema.png)

The data is stored in SQL Server as linked tables. Each order connects to a customer, its items, payments and review. Each item connects to a product and a seller.

**Main tables and key columns**

| Table | What it holds | Key columns | N. of rows |
|---|---|---|---|
| orders | One row per order | `order_id`, `order_status`, purchase and delivery dates | 99441 |
| order_items | Each product within an order | `price`, `freight_value`, `product_id`, `seller_id` | 112650 |
| products | Product details | `product_category_name`, weight, size, photo count | 32951 |
| category_translation | Portuguese-to-English category names | `product_category_name_english` | 73 |
| customers | Where each customer lives | `customer_unique_id`, city, state | 99441 |
| sellers | Where each seller is based | `seller_id`, city, state | 3095 |
| payments | How each order was paid | `payment_type`, `payment_installments`, `payment_value` | 103886 |
| reviews | Customer ratings and comments | `review_score`, `review_creation_date` | 99224 |
| geolocation | Map coordinates for postcodes | `geolocation_zip_code_prefix`, lat, lng | 1000163 |

The two marketing tables (`marketing_qualified_leads` and `closed_deals`) provide seller acquisition and funnel attributes used in the seller analysis.

**Data preparation notes**

- The key-number and product analyses use delivered orders purchased from 1 August 2017 through 31 July 2018. Customer Intelligence uses delivered orders across the available history. The seller fact includes all statuses; the seller core summary filters to delivered orders.
- Category treatment depends on the query. The revenue-by-category chart and product query use an inner join to the translation table and exclude unmatched items; the category-growth query uses a left join and labels missing translations as "misc.".
- Revenue is the sum of item prices. Freight is analysed separately. Payment totals are a separate measure and should not be treated as item revenue.
- Payments were compared with item price plus freight as a reconciliation check; the reported difference was around R$2k.

## 4. Insights Deep-Dive

### 4.1 Category Overview
Olist has a total of 73 categories.
![top10.png](Assets/top10.png)
Health & Beauty (H&B) is the second-largest category in the reviewed period, generating R$916k in item revenue, close to the leading category, Watches & Gifts. It accounts for 9.4% of the category revenue represented in this chart.
H&B is also one of the largest categories by product assortment, seller participation and customer base. It includes 1,848 distinct products, about 7% of the marketplace's distinct products.Counts 6,402 H&B customers in the financial year (about 9.1% of the roughly 70,000 marketplace customers in that same period). Separately, Customer Analysis reports 87,206 cumulative marketplace customers and 8,498 H&B customers across its wider historical query and 441 cumulative delivered-order H&B sellers.

Compared with other categories, Health & Beauty demonstrates one of the strongest revenue growth rates. Although it started from a solid base, being already ranked second in a FY16-17, the category acheived 280% growth and remained in second place.
This suggests that the category is not only large, but also expanding at a pace that is strategically significant for future growth.

### 4.2 Sales Trend
![hb_monthly_revenue.png](Assets/hb_monthly_revenue.png)

1. #### Monthly Revenue
* H&B showd a steady declining trend before November 2017, followed by a sharp rise in November. This increase is likely associated with the promotional period surrounding Black Friday and other end-of-year marketing activity. 
* After sharp rise in November 2017, revenue corrected in December, after which the category entered a period of sustained growth.
* From December 2017 onward, the category increased by 70%, rising from R$60,688.75 to R$103,524.22. This suggests that the later part of the period was driven by a new level of demand rather than a one-off seasonal spike. 
* In order to understand where this growth originated, it is improtant to examine AOV, Number of orders and impact of marketing events during the given period.

2. #### Order Count, AOV
![hb_aov_and_orders](Assets/hb_aov_and_orders.png)

* Average order value fluctuated between R$130 and R$150, with an average of approximately R$141. The largest variations occurred between October 2017 and January 2018, which coincides with the peak period of promotional campaigns and holiday activity.
* After January 2018 AOV remained relatively stable around the average level, suggesting a period of stabilisation. It indicates that the category did not rely on price inflation to generate revenue growth.
* A similar pattern is visible in the order volume trend. Between October 2017 and January 2018, order counts recovered sharply and, unlike AOV, continued to rise steadily thereafter.
* This indicates that growth was driven primarily by higher transaction volume. By the end of the period, monthly order volume rises from a 338 orders to 699, with a pick at 790 orders.


3. #### Seasonality 
![marketing_events](Assets/event_uplift_vs_platform.png)

* The chart compares observed revenue changes around popular holidays and marketing campaigns, such as Black Friday.
* A 14-day period before an event was selected as the campaign window. 
* A 28-day period before that window was used as the baseline for comparison.
* In the selected comparison windows, the observed revenue change for H&B was higher than for Olist overall for all events except Children's Day and Christmas.
* Around Children's Day, the comparison shows a 4% increase for the rest of the marketplace and a 35% decline for H&B.
* Around Christmas, the marketplace comparison shows a 43% decline.
* Black Friday had the largest observed change for H&B, with revenue 118% above the baseline. This aligns with the increase in order volume and AOV shown in the earlier charts;

### 4.3 Sellers Performance and Acquisition

![sellers_core](Assets/sellers_core.png)

At the start of the financial year, 136 sellers had previously recorded a delivered H&B order. By the end of the period, the number of sellers increased to 441, a net uplift of 305.
The period churn rate was 36.8%: this is the share of sellers active before the period who had no delivered H&B order during it. The repeat sell rate was 74.9% among sellers active during the period, meaning they recorded at least two delivered H&B orders.

#### What channels sellers came from?

The displayed acquisition-channel groups contain 432 sellers. Of these, 376 (87.0%) are classified as organic or unattributed. This is not necessarily all organic acquisition: the category also includes sellers with no recorded source. The channel groups with fewer than 10 sellers are omitted. Together, those omitted groups account for the difference between the displayed total and the 441 cumulative sellers in the core summary.

![Seller acquisition channels](Assets/seller_acquisition_channels.png)

#### What are the geographic distribution of sellers and their performance?

![Seller geography](Assets/seller_region.png)

Among the states shown, São Paulo (SP) has by far the largest seller base with 257 sellers, followed by Paraná (PR) with 39 and Rio de Janeiro (RJ) with 32. The SP bar is split by city: São Paulo city accounts for 102 sellers, while the remaining 155 are distributed across SP cities with fewer than 10 sellers each. States with fewer than 10 sellers are omitted, so this chart highlights the larger seller hubs rather than the full footprint.

Seller concentration shows where the marketplace has the most participants, but not how much they sell or how well they perform. Next, I’ll compare seller activity and revenue contribution with delivery and review outcomes to see whether these large hubs also perform well.

#### Seller performance by H&B seller type

![Seller performance by H&B seller type](Assets/seller_performance.png)

This four-panel chart compares specialists (at least 70% of their recorded GMV is Health & Beauty) with mixed-category sellers across the available order history before 1 August 2018. Specialist H&B GMV per seller is R$3,552, compared with R$1,350 for mixed sellers. Specialists also have higher late-handover rates (8.3% versus 2.9%) and late-delivery rates (8.8% versus 6.1%); average review scores are similar (4.18 versus 4.16). Handover and final delivery are separate stages, so these differences do not show that late handovers caused late deliveries.

Review and delivery metrics use clean, single-seller orders containing only Health & Beauty items, and include only records with an available outcome. Sales productivity is item GMV divided by sellers in each type; the seller fact includes all order statuses, so treat this as recorded gross item value rather than delivered-sales revenue. Each `n` label is the number of sellers, not the number of eligible orders behind a rate or review average. The comparisons are descriptive and do not establish causality.


### 4.4 Product Performance

1. #### Products outline
Health and Beauty includes 1848 products, with average price $R 145, similar as 75% quartile price. It says, that 75% of the products costs less than $R 145 and that we have massive outliers, which is common when working with money values, like prices.
![product_share](Assets/price_bands.png)

Since prices are heavily skewed, I want to check the outliers and their impact in revenue. Table below present some of the important details about outliers.
<div>
<style type="text/css">
</style>
<table id="T_4d585">
  <thead>
    <tr>
      <th id="T_4d585_level0_col0" class="col_heading level0 col0" >Flagged products</th>
      <th id="T_4d585_level0_col1" class="col_heading level0 col1" >Units sold</th>
      <th id="T_4d585_level0_col2" class="col_heading level0 col2" >Min price (R$)</th>
      <th id="T_4d585_level0_col3" class="col_heading level0 col3" >Weighted avg price (R$)</th>
      <th id="T_4d585_level0_col4" class="col_heading level0 col4" >Max price (R$)</th>
      <th id="T_4d585_level0_col5" class="col_heading level0 col5" >Median actual weight (kg)</th>
      <th id="T_4d585_level0_col6" class="col_heading level0 col6" >Avg volumetric weight (kg)</th>
      <th id="T_4d585_level0_col7" class="col_heading level0 col7" >Max volumetric weight (kg)</th>
      <th id="T_4d585_level0_col8" class="col_heading level0 col8" >Revenue (R$)</th>
      <th id="T_4d585_level0_col9" class="col_heading level0 col9" >Revenue share (%)</th>
    </tr>
  </thead>
  <tbody>
    <tr>
      <td id="T_4d585_row0_col0" class="data row0 col0" >36</td>
      <td id="T_4d585_row0_col1" class="data row0 col1" >76</td>
      <td id="T_4d585_row0_col2" class="data row0 col2" >R$ 849.90</td>
      <td id="T_4d585_row0_col3" class="data row0 col3" >R$ 1,270.97</td>
      <td id="T_4d585_row0_col4" class="data row0 col4" >R$ 3,124.00</td>
      <td id="T_4d585_row0_col5" class="data row0 col5" >0.850</td>
      <td id="T_4d585_row0_col6" class="data row0 col6" >14.115</td>
      <td id="T_4d585_row0_col7" class="data row0 col7" >50.325</td>
      <td id="T_4d585_row0_col8" class="data row0 col8" >R$ 96,593.78</td>
      <td id="T_4d585_row0_col9" class="data row0 col9" >10.55%</td>
    </tr>
  </tbody>
</table>
<div>
Our upper fence for the outlier price starts from the 849.90 reais. First, there are 36 products flagged as outliers using IQR rule. These outliers account for only 76 sold products, and as seen on the price distribution chart, represent only 2% of the total product range. Outliers are represented both by light and heavy items, with meadian actual weight just 0.85 kg and max volumetric weight 50kg. They also brought 10% of revenue, so excluding them from analysis wouldn't be effective.

Since we don't have subcategories or any additional information about the product except the category name. I am dividing data into 9 subcategories by price and by size. Each product will have 3 bands, representing Low/Mid/High price/size divided by tertiles(33.3%) in the underlying distribution.

2. #### Which combination of price/size generated most of the sales?

Since the data doesn't include product availability, it cannot establish true demand or causality. The matrix below is colored by units sold and highlightes product counts; it shows where units and listed products are concentrated. The separate Pareto chart summarizes revenue concentration. These patterns can help identify assortment areas for further investigation.

![price_size_matrix](Assets/price_size_matrix.png)

Chart below presents Pareto analysis of the Health and Beaty products. Category follows Pareto principle, and top 21% of products account for the 80% of revenue. Furthermore, as it is shown on the chart, top 10 products accounts for 21% of the revenue. Detailed Product analysis, may uncover additional information about product demand, customers buying behaviour, price elasticity.

![pareto_products](Assets/pareto_top_products.png)


### 5.4 Customer Behaviour

Olist aggregates marketplace transactions, so these figures describe observed Olist orders rather than customers' complete purchasing histories. Between August 2017 and the 1 August 2018 cutoff, the cumulative customer count rose from 17,607 to 87,206 (+69,599). Of customers present before the period, 97.46% did not order during it; 2.60% of customers active during the period placed at least two orders. The high apparent churn and low repeat rate should be interpreted in the context of a marketplace with many one-off purchases.
To understand H&B customer behaviour, I compare repeat purchasing with marketplace-wide activity, examine freight burden across the largest H&B states, and compare payment patterns across item-price tiers.

#### Repeat purchase and replenishment

![H&B repeat purchase and replenishment](Assets/customer_repeat_purchase.png)

Among 8,498 H&B customers, 1.67% placed at least two H&B orders. For the same H&B customer cohort, 3.95% placed at least two orders anywhere on Olist. Repeat activity is therefore more common across the marketplace than within H&B; this does not establish that customers switched to other categories. Among customers with a repeat H&B order, the median gap between their first two H&B orders was 12 days, suggesting a potential replenishment window for the customers who do return.

#### Freight burden by state

![Median freight-to-price ratio by state](Assets/customer_freight_ratio_by_state.png)

The median freight-to-item-price ratio for H&B-containing orders is lower than for non-H&B orders in each of the eight states shown. The gap ranges from about 1.2 percentage points in SP (17.6% versus 18.8%) to 6.0 points in PE (27.2% versus 33.2%). The states are selected by H&B order volume. These are descriptive comparisons: the ratio can also vary with item prices and basket composition, so it does not by itself prove a shipping-size advantage.

#### Price tiers and installment use

![H&B-containing basket profile by total item-price tier](Assets/customer_price_tier_installments.png)

Everyday baskets account for 36.0% of H&B-containing orders and mid-tier baskets for 39.2%; premium baskets account for the remaining 24.8%. Average paid order value rises from R$52.8 for everyday orders to R$118.7 for mid-tier and R$397.8 for premium orders. Installment use also increases with tier: 39.7%, 62.2%, and 72.4% of orders respectively, while average installments rise from 1.8 to 4.7. This pattern shows an association between higher basket-price tiers and installment use, not that installments caused higher spending.

The tiers use the total item price of an order containing at least one H&B item. Average paid order value and installment metrics come from order-level payment data; paid order value is distinct from the report's AOV, which is based on item revenue.


## 5. Recommendations

Based on the uncovered insights, here are actionable items that Olist can take away from this analysis.

- Focus H&B campaign and inventory planning around high-demand periods such as Black Friday and year-end promotions. Ecommerce is a marketing driven business, Olist generates aggregated data across many sellers. Consulting them on events that generate highest returns will indirectly increase Olist revenue through higher sales and sellers loyalty.
- Preserve availability for high-revenue H&B products, especially the 36 IQR-identified price outliers that contribute 10.55% of category revenue.
- Segment the assortment by revenue contribution, price, size, stock availability, delivery risk, and margin to protect core products and review underperforming SKUs.
- Expand repeat-purchase research beyond the 12-day median, as only 1.67% of H&B customers placed a second H&B order.
- 60-70% of Mid-Luxury tier products use on average 3-5 installments. Helping more sellers offer installment options may increase sales of higher end products.
- Standardize seller acquisition-source capture during onboarding and separate unknown attribution from confirmed organic acquisition.
- Investigate channel-level seller performance only after missing acquisition sources are reduced and channel attribution becomes reliable.
- Compare specialist and mixed-category sellers by seller size and category mix before attributing delivery differences to specialist status.
- Investigate handover, carrier, inventory, and fulfilment-location processes for sellers with elevated late-handover or late-delivery rates.


## 6. Limitations and Next Steps

- Data is a sample covering about two years, with no cost or margin data.
- Suggested follow-ups

## 7. Appendix

- SQL or Python code