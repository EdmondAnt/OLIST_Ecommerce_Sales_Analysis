![Olist_logo](Assets/logo_olist.svg)

# Olist Health & Beauty Category Analysis
Edmond Antonian, 2026.10
Tools used: T-SQL, Python

## 1. Business Background
### 1.1 Client Background

**Olist** is a Brazilian ecommerce company that offers a wide range of online retail tools. These include a marketplace, an ERP system, marketplace integration, credit and financial services, a point-of-sale (POS) system and shipping.

This analysis uses **Olist** order data from September 2016 to October 2018. For the financial year, I use August 2017 to July 2018, the most recent period with complete data.

In this period, the dataset covers about 70k unique customers and more than 2.5k sellers, spread across almost all of Brazil. Revenue between August 2017 and July 2018 reached R$9.9 million (Brazilian reals) and grew steadily year on year.

Health and Beauty was one of the biggest contributors to this growth. Its revenue rose by around  280%, from almost R$250k (Oct 2016 to Sep 2017) to R$916k (Oct 2017 to Sep 2018), alongside a sharp rise in the number of orders. Understand  ing what made the category successful, and how to repeat it, can help the whole business.

### 1.2 Purpose and Audience
This report is written for the Category Management team and the Head of Operations. It reviews the category's performance over the last complete year, covering:
- sales trends
- customers and their satisfaction
- delivery performance
- seller growth
- the main factors behind these results

## 2. Key Metrics

- **Sales**
  - *Revenue(Gross Merchendise Value):* total price of items sold, excluding delivery charges, since we don't know take value of platform.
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

## 3. Executive Summary
![top10.png](Assets/top10.png)

1.

## 4. Database Structure and ERD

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

The two marketing tables (`marketing_qualified_leads` and `closed_deals`) describe how sellers were recruited. They are not relevant to this analysis, so they are not used.	

**Data preparation notes**

- Only delivered orders are included.
- Category names were translated into English using the translation table.
- Revenue is the item price. Freight is analysed separately.
- Payments were compared with item price plus freight to check that revenue figures are reliable. Small discrepancy of around R$ 2k were found, which can be ignored.
- Products with no category are aggregated as "misc.".

## 5. Insights Deep-Dive

### 5.1 Category Overview
Olist has total of 73 categories. 
Health & Beauty(H&B) represents second-largest category, generating R$ 916k in revenue during a period under review, which is close to the leading category, Watches & Gifts.
H&B's share in total marketplace revenue is almost 10%, making it an important growth driver for the business. The category is also one of the largest categories in terms of product assortment, seller participation and customer base. 
H&B includes 1848 products, which is 7% of the total products sold on the marketplace. It is supported by 391 sellers representing 15.5% of active sellers, and 6402 customers, or 9.1% of all customers.

Compared with other categories, Health & Beauty demonstrates one of the strongest revenue growth rates. Although it started from a solid base, being already ranked second in a FY16-17, the category acheived 280% growth and remained in second place.
This suggests that the category is not only large, but also expanding at a pace that is strategically significant for future growth.

### 5.2 Sales Trend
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

* Chart above illustrates how major popular holidays and marketing campaigns, such as Black Friday, influence sales. 
* A 14-day period before an event was selected as the campaign window. 
* A 28-day period before that window was used as the baseline for comparison.
* All events, except Children's day and Christmas resulted in a revenue uplift for the Health & Beauty, than for Olist overall.
* For Children's day, other categories delivered 4% revenue uplift, while H&B declined by 35%. This may be associated with a fact that children’s products are not a core target segment for the category.
* For the Christmas, the marketplace experienced a decline of -43%. This decline may be associated with a previous Black Friday campaign and and seasonal demand patterns.
* The most significant campaign was Black Friday, which delivered a 118% uplift in revenue for Health & Beauty. This aligns with the earlier charts, which showed a sharp increase in both order volume and AOV during the same period.


### 5.3 Product Performance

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

Since our data doesn't have information on availability, we can't establish true demand or causality. But we can discover, which products drive sales in the Health and Beaty category. As shown on the matrix below, products in a high/high corner has most of listed products and drives revenue. Health and Beaty are driven by high-price items, this information can help sellers to correctly understand what products are growth drivers and where most of the revenue concentrated.

![price_size_matrix](Assets/price_size_matrix.png)

Chart below presents Pareto analysis of the Health and Beaty products. Category follows Pareto principle, and top 21% of products account for the 80% of revenue. Furthermore, as it is shown on the chart, top 10 products accounts for 21% of the revenue. Detailed Product analysis, may uncover additional information about product demand, customers buying behaviour, price elasticity.

![pareto_products](Assets/pareto_top_products.png)

### 5.4 Customer Behaviour

Olist acts as a middleman between retailers and marketplaces. It means, that it has data aggregated from different sellers and different marketplaces, which yields much more diverse dataset. Olist data includes sample of 7.7k unique customers.
At the start of period(2017-08-01), there was 1.35k unique customer, in 1 year, customer base grew by 6.3k. This considerable growth, balanced by high churn rate, 99% of customers churned within 1 year period. It is not critical for the Olist business model, since they provide retail engine for, so customers naturally come from different platform and sellers.
Customer repeat rate for is 1.45%, which as well would be catastrophical for normal retailer, but is normal for olist business model.
To Analyse Customer behaviour for H&B, I am going to compare it with All categories baseline. Here is 3 angles, 

=== ANGLE 1: CONSUMABLE REPLENISHMENT ===
Unique Health & Beauty Customers:        8,498
Repeat Rate (within Health & Beauty):    1.67%
Repeat Rate (across ANY Olist category): 3.95%
Median Replenishment Window:             12 days

=== ANGLE 2: MEDIAN FREIGHT-TO-PRICE RATIO (%) BY STATE ===
category_group  Health & Beauty  Rest of Platform
customer_state                                   
SP                         17.6              18.8
MG                         20.6              24.2
RJ                         19.6              24.1
RS                         22.4              25.7
PR                         22.7              25.0
BA                         24.8              29.3
SC                         21.7              25.0
PE                         27.2              33.2

=== ANGLE 3: HEALTH & BEAUTY PRICE TIERS & INSTALLMENTS ===
                     orders  share_of_orders  avg_order_value  \
price_tier                                                      
Everyday (< R$60)      3112             36.0             52.8   
Mid-Tier (R$60–150)    3392             39.2            118.7   
Premium (> R$150)      2143             24.8            397.8   

                     avg_installments  pct_using_installments  
price_tier                                                     
Everyday (< R$60)                 1.8                    39.7  
Mid-Tier (R$60–150)               3.1                    62.2  
Premium (> R$150)                 4.7                    72.4
- Orders per customer and basket size.
- Payment methods and installments.


### 5.5 Seller Analysis

- Number of active sellers, top-seller revenue share, seller geography.
- Seller performance vs review score.

### 5.6 Delivery and Customer Satisfaction

- Review score distribution.
- Delivery time vs review score.
- Late deliveries and cancellation rate.
- Common complaint themes in review comments, if you use the text.

## 6. Recommendations

- **Sales:** 
- **Products:** 
- **Customers:** 
- **Regions:** 
- **Sellers and operations:** 

## 7. Limitations and Next Steps

- Data is a sample covering about two years, with no cost or margin data.
- Suggested follow-ups

## 8. Appendix

- SQL or Python code