-- Data exploration and validation | Q01-Q09
-- MySQL 8.0+ | Run after loading and validating the data.
USE olist_ecommerce;

-- Initial import checks: expected counts are in the README.
SELECT 'Customers' AS table_name, COUNT(*) AS total_rows
FROM customers

UNION ALL
SELECT 'Orders', COUNT(*) FROM orders

UNION ALL
SELECT 'Order Items', COUNT(*) FROM order_items

UNION ALL
SELECT 'Payments', COUNT(*) FROM payments

UNION ALL
SELECT 'Reviews', COUNT(*) FROM reviews

UNION ALL
SELECT 'Products', COUNT(*) FROM products

UNION ALL
SELECT 'Sellers', COUNT(*) FROM sellers

UNION ALL
SELECT 'Geolocation', COUNT(*) FROM geolocation

UNION ALL
SELECT 'Category Translation', COUNT(*)
FROM category_translation;
-- Key uniqueness; repeated order_id in order_items is normal.
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT order_id) AS unique_orders,
    COUNT(*) - COUNT(DISTINCT order_id)
        AS duplicate_or_null_ids
FROM orders;

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT customer_id) AS unique_customer_ids,
    COUNT(DISTINCT customer_unique_id) AS unique_customers,
    COUNT(*) - COUNT(DISTINCT customer_id)
        AS duplicate_or_null_ids
FROM customers;

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT order_id, order_item_id)
        AS unique_order_items,
    COUNT(*) - COUNT(DISTINCT order_id, order_item_id)
        AS duplicate_or_null_keys
FROM order_items;
-- Q01. Explore order statuses
with count_status as(select order_status,count( *) status_cont
from orders
group by order_status)
select order_status,status_cont,  round(status_cont /sum(status_cont) over() * 100,2) as percentage_cont
from count_status
order by status_cont desc ;

-- Q02. Missing timestamp analysis
SELECT
    COUNT(*) - COUNT(order_approved_at) AS missing_approval,
    COUNT(*) - COUNT(order_delivered_carrier_date) AS missing_carrier_date,
    COUNT(*) - COUNT(order_delivered_customer_date) AS missing_delivery,
    COUNT(*) - COUNT(order_estimated_delivery_date) AS missing_estimated_date,
    COUNT(*) - COUNT(order_purchase_timestamp) AS missing_purchase_date
FROM orders;

-- Q03. Investigate missing delivery dates
SELECT
    order_status,
    (COUNT(*) - COUNT(order_delivered_customer_date)) AS missing_delivery_count
FROM
    orders
GROUP BY order_status
ORDER BY missing_delivery_count DESC;

-- Q04. Date consistency validation
SELECT
    order_id,
    order_status,
    order_approved_at,
    order_delivered_customer_date,
    order_delivered_carrier_date,
    order_purchase_timestamp AS purchased_date
FROM
    orders
WHERE
    order_approved_at < order_purchase_timestamp
        OR order_delivered_carrier_date < order_approved_at
        OR order_delivered_customer_date < order_delivered_carrier_date;

SELECT COUNT(*) AS inconsistent_orders
FROM orders
WHERE order_approved_at < order_purchase_timestamp
   OR order_delivered_carrier_date < order_approved_at
   OR order_delivered_customer_date < order_delivered_carrier_date;

-- Q05. Validate numerical data
SELECT
    COUNT(*) AS total_items,

    SUM(CASE WHEN price IS NULL
        THEN 1 ELSE 0 END) AS missing_price,

    SUM(CASE WHEN price = 0
        THEN 1 ELSE 0 END) AS zero_price,

    SUM(CASE WHEN price < 0
        THEN 1 ELSE 0 END) AS negative_price,

    SUM(CASE WHEN freight_value IS NULL
        THEN 1 ELSE 0 END) AS missing_freight,

    SUM(CASE WHEN freight_value = 0
        THEN 1 ELSE 0 END) AS zero_freight,

    SUM(CASE WHEN freight_value < 0
        THEN 1 ELSE 0 END) AS negative_freight

FROM order_items;

-- Q06. Order status summary
select count(*) as total_orders,
        sum(case when order_status = 'delivered' then 1 else 0 end) as delivered_orders,
        sum(case when order_status = 'canceled' then 1 else 0 end ) as canceled_orders,
        sum(case when order_status = 'shipped' then 1 else 0 end) as shipped_orders
from orders;

-- Q07. Orders without matching customers
select o.customer_id , o.order_id, o.order_status
from orders o
left join customers c
on o.customer_id = c.customer_id
where c.customer_id is null;

-- Q08. Orders without matching item records
select COUNT(o.order_id) AS orders_without_items
from orders o
left join order_items oi
on o.order_id = oi.order_id
where oi.order_id is null ;

-- Q09. Status of orders without items
select  o.order_status, count(o.order_id) as order_without_items
from orders o
left join order_items oi
on o.order_id = oi.order_id
where oi.order_id is null
group by o.order_status
ORDER BY order_without_items DESC;

-- Additional relationship checks: item records without matching products or sellers.
SELECT COUNT(*) AS unmatched_products
FROM order_items oi LEFT JOIN products p ON p.product_id = oi.product_id
WHERE p.product_id IS NULL;

SELECT COUNT(*) AS unmatched_sellers
FROM order_items oi LEFT JOIN sellers s ON s.seller_id = oi.seller_id
WHERE s.seller_id IS NULL;
-- Final monetary validation: zero payments are investigated, not automatically removed.
SELECT
    COUNT(*) AS total_records,
    COUNT(CASE WHEN payment_value IS NULL THEN 1 END)
        AS null_payment,
    COUNT(CASE WHEN payment_value < 0 THEN 1 END)
        AS negative_payment,
    COUNT(CASE WHEN payment_value = 0 THEN 1 END)
        AS zero_payment
FROM payments;

-- Investigate zero-payment records
SELECT
    p.order_id,
    p.payment_type,
    p.payment_sequential,
    p.payment_installments,
    p.payment_value,
    o.order_status
FROM payments p
JOIN orders o
    ON p.order_id = o.order_id
WHERE p.payment_value = 0;

SELECT
    order_id,
    COUNT(*) AS payment_records,
    SUM(payment_value) AS total_payment
FROM payments
WHERE order_id IN (
    SELECT order_id
    FROM payments
    WHERE payment_value = 0
)
GROUP BY order_id;
