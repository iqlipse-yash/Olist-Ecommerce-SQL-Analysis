-- Sales and geographical performance | Q10-Q14
-- MySQL 8.0+ | Run after loading and validating the data.
USE olist_ecommerce;

-- Q10. Overall delivered-order performance
select   count(distinct o.order_id) as total_orders,
        count( oi.order_item_id) as total_items,
        sum(oi.price) as total_sales,
        sum(oi.freight_value) as total_freight,
        round(sum(oi.price)/ count(distinct oi.order_id),2 )as avg_order_value
from orders o
left join order_items oi
on o.order_id = oi.order_id
where o.order_status = 'delivered' ;

-- Q11. Monthly sales trend and reusable view
create or replace view monthly_sales_summary as
select date_format(o.order_purchase_timestamp, '%Y-%m') as sales_month,
        count(distinct o.order_id) as total_orders,
        count(oi.order_item_id) as total_items,
        sum(oi.price)as total_sales,
        round(sum(oi.price) / count(distinct oi.order_id),2) as avg_order_value
 from orders o
 left join order_items oi
 on oi.order_id = o.order_id
 where order_status = 'delivered'
 group by date_format(order_purchase_timestamp, '%Y-%m');

SELECT * FROM monthly_sales_summary ORDER BY sales_month;

-- Q12. Month-over-month sales growth (consecutive calendar months only)
WITH sales_summary AS (
    SELECT *,
           LAG(total_sales) OVER(ORDER BY sales_month)
               AS previous_month_sales,
           LAG(sales_month) OVER(ORDER BY sales_month)
               AS previous_month
    FROM monthly_sales_summary
)
SELECT
    sales_month,
    total_sales,
    previous_month,
    previous_month_sales,
    CASE
        WHEN PERIOD_DIFF(
            REPLACE(sales_month, '-', ''),
            REPLACE(previous_month, '-', '')
        ) = 1
        THEN ROUND(
            (total_sales - previous_month_sales)
            / NULLIF(previous_month_sales, 0) * 100,
            2
        )
        ELSE NULL
    END AS mom_growth_pct
FROM sales_summary
ORDER BY sales_month;

-- Q13. Cumulative sales performance
select sales_month,total_sales, sum(total_sales) over(order by sales_month) cumulative_sales,
round(sum(total_sales) over(order by sales_month) / sum(total_sales) over() * 100 ,2) as cumulative_sales_pct
FROM monthly_sales_summary
ORDER BY sales_month;

-- Q14. Geographical sales performance
with state_rank as
    (select
        c.customer_state,
        sum(oi.price) as total_sales,
        count( distinct c.customer_unique_id) as total_customers,
        count(distinct o.order_id) as total_orders,round(sum(oi.price) / count(distinct oi.order_id),2) as avg_order_value
    from customers c
    join orders o
    on o.customer_id = c.customer_id
    join order_items oi
    on oi.order_id = o.order_id
    where order_status = 'delivered'
    group by c.customer_state
    )
select
    rank() over( order by total_sales desc) as rank_no,
    customer_state,
    total_sales,
    total_customers,
    total_orders,
    avg_order_value
FROM state_rank
ORDER BY rank_no, customer_state;
