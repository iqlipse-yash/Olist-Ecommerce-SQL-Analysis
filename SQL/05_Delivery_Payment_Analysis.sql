-- Delivery, reviews and payments | Q22-Q25
-- MySQL 8.0+ | Run after loading and validating the data.
USE olist_ecommerce;

-- Q22. Overall delivery performance
select
    count(distinct order_id) as total_delivered_orders,
    round(avg(datediff(date(order_delivered_customer_date) ,date(order_purchase_timestamp))),2) as avg_delivery_days,
    count(case when date(order_estimated_delivery_date) < date(order_delivered_customer_date) then order_id end) as late_delivery,
    count(case when date(order_estimated_delivery_date) >=  date(order_delivered_customer_date) then order_id end) as on_time_delivery,
    round(count(case when date(order_estimated_delivery_date) >=  date(order_delivered_customer_date) then order_id end) /count(distinct order_id)  *100 ,2) as
    on_time_delivery_pct,
    round( count(case when date(order_estimated_delivery_date) < date(order_delivered_customer_date) then order_id end) /count(distinct order_id)  *100 ,2) as
    late_delivery_pct
from orders
where order_status = 'delivered'
    AND order_purchase_timestamp IS NOT NULL
    AND order_delivered_customer_date IS NOT NULL
    AND order_estimated_delivery_date IS NOT NULL;

-- Q23. State-wise delivery performance (at least 100 eligible orders)
select  c.customer_state ,
        count(distinct o.order_id ) as total_orders,
        round(avg(datediff(date(order_delivered_customer_date), date(order_purchase_timestamp) )),2) as avg_delivery_days,
        COUNT(DISTINCT CASE WHEN DATE(o.order_estimated_delivery_date) < DATE(o.order_delivered_customer_date) THEN o.order_id END) as late_orders,
         round (COUNT(DISTINCT CASE WHEN DATE(o.order_estimated_delivery_date) < DATE(o.order_delivered_customer_date) THEN o.order_id END) /count(distinct o.order_id ) *100,2)
         as late_delivery_pct

from orders o
join customers c
on c.customer_id = o.customer_id
where order_status = 'delivered'
    AND order_purchase_timestamp IS NOT NULL
    AND order_delivered_customer_date IS NOT NULL
    AND order_estimated_delivery_date IS NOT NULL
group by c.customer_state
HAVING COUNT(DISTINCT o.order_id) >= 100
order by late_delivery_pct desc;

-- Q24. Delivery timing and review score (association, not causation)
with review_score_table as(
select
        DATE(order_delivered_customer_date) AS actual_date, DATE(order_estimated_delivery_date) AS estimated_date,
        case when date(order_delivered_customer_date) <= date(order_estimated_delivery_date)     THEN 'On time' ELSE 'Late' end as delivery_status,
        r.review_score,
        o.order_id
from orders o
join reviews r
on r.order_id = o.order_id
where o.order_status = 'delivered'
AND o.order_delivered_customer_date IS NOT NULL
AND o.order_estimated_delivery_date IS NOT NULL
)
select
    delivery_status,
    count(distinct order_id) as total_orders,
    ROUND(AVG(review_score), 2) AS avg_review_score
from review_score_table
group by delivery_status;

-- Q25. Payment method and payment value contribution
with payment_details as(
select
    p.payment_type,
    count(distinct o.order_id) as total_orders,
    round(sum(p.payment_value),2) as total_payment_value,
    round(avg(p.payment_value) ,2) AS avg_payment_record_value
from orders o
join payments p
on p.order_id = o.order_id
where o.order_status = 'delivered'
group by p.payment_type
)
select
        payment_type,
        total_orders,
        total_payment_value,
        avg_payment_record_value,
        round(total_payment_value /sum(total_payment_value) over() *100 ,2) AS payment_cont_pct
from payment_details
order by payment_cont_pct desc;
