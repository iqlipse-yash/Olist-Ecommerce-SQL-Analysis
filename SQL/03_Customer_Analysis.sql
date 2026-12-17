-- Customer purchasing behaviour | Q15-Q17 and bonus
-- MySQL 8.0+ | Run after loading and validating the data.
USE olist_ecommerce;

-- Q15. One-time versus repeat buyers
with customer_orders as (
select c.customer_unique_id, COUNT(distinct o.order_id) as total_orders
from customers c
join orders o
on o.customer_id = c.customer_id
where o.order_status = 'delivered'
GROUP BY c.customer_unique_id
),
customer_classification as (select *,case when total_orders = 1 then 'One-time customer' else 'Repeat customer'
end as customer_type
from customer_orders
)
select customer_type,COUNT(*) as total_customers, SUM(total_orders) as total_orders
from customer_classification
group by customer_type;

-- Q16. Repeat purchase rate
CREATE OR REPLACE VIEW customer_order_summary AS
SELECT
    c.customer_unique_id,
    COUNT(DISTINCT o.order_id) AS total_orders
FROM customers c
JOIN orders o
    ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
GROUP BY c.customer_unique_id;

-- what percentage of purchasing customers returned to make another purchase.
with customer_classification as( select *,case when total_orders = 1 then 'One-time customer' else 'Repeat customer'
end as customer_type
from customer_order_summary
),
customer_type as(select customer_type,COUNT(*) as total_customers, SUM(total_orders) as total_orders
from customer_classification
group by customer_type)

select * , round(total_customers / sum(total_customers) over() * 100,2) as customers_pct
from customer_type;

-- Q17. Time between consecutive purchases per customer
with cust_date as (
select  customer_unique_id,
        date(order_purchase_timestamp) as order_purchase_date,
        count(o.order_id) over(partition by customer_unique_id) as order_count,
        lead(date(order_purchase_timestamp)) over(partition by c.customer_unique_id order by o.order_purchase_timestamp, o.order_id) as next_purchasing_date
from orders o
join customers c
on c.customer_id = o.customer_id
where order_status = 'delivered'
)
select customer_unique_id,
    MAX(order_count) AS total_orders,
    ROUND(
        AVG(DATEDIFF(
            next_purchasing_date,
            order_purchase_date
        )), 2
    ) AS avg_days_between_purchases
from cust_date
where order_count > 1 and next_purchasing_date is not null
GROUP BY customer_unique_id
;

-- Bonus. Monthly cohort retention (observed activity months only).
WITH first_purchase AS (
    SELECT
        c.customer_unique_id,
        DATE(MIN(o.order_purchase_timestamp))
            AS first_purchase_date,
        DATE_FORMAT(MIN(o.order_purchase_timestamp), '%Y-%m')
            AS cohort_month
    FROM orders o
    JOIN customers c
        ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
),
customer_activity AS (
    SELECT DISTINCT
        c.customer_unique_id,
        DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m')
            AS activity_month
    FROM customers c
    JOIN orders o
        ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
),
month_number as(
SELECT
    fp.customer_unique_id,
    fp.cohort_month,
    ca.activity_month,
    PERIOD_DIFF(
        REPLACE(ca.activity_month, '-', ''),
        REPLACE(fp.cohort_month, '-', '')
    ) AS month_number
FROM first_purchase fp
JOIN customer_activity ca
    ON ca.customer_unique_id = fp.customer_unique_id),

cohort_activity as (select  cohort_month, month_number, count(distinct  customer_unique_id) as active_customers
from month_number
group by cohort_month, month_number),

cohort_size as (select cohort_month, count(customer_unique_id) cohort_size_cust
from first_purchase
group by cohort_month),

all_set as(select cs.cohort_month , cact.month_number, cs.cohort_size_cust, cact.active_customers
from cohort_size cs
join cohort_activity cact
on cs.cohort_month = cact.cohort_month
ORDER BY cs.cohort_month, cact.month_number)

select cohort_month, month_number, cohort_size_cust, active_customers,
     round(active_customers / nullif(cohort_size_cust,0) *100,2)    as retention_percentage
from all_set
order by cohort_month, month_number;
