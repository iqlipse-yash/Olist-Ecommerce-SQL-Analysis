-- Product and seller performance | Q18-Q21
-- MySQL 8.0+ | Run after loading and validating the data.
USE olist_ecommerce;

-- Q18. Product category sales
select  COALESCE(p.product_category_name, 'Unknown Category') AS category_name,
        count(distinct oi.order_id) as total_orders,
        sum(oi.price) as total_sales,
        count(order_item_id) as total_items_sold
from products p
join order_items oi
on oi.product_id = p.product_id
join orders o
on o.order_id = oi.order_id
where order_status = 'delivered'
group by product_category_name
order by total_sales desc;

-- Category checks and missing English translations.
SELECT
    COUNT(DISTINCT product_category_name) AS total_categories,
    SUM(CASE WHEN product_category_name IS NULL
        THEN 1 ELSE 0 END) AS products_without_category
FROM products;

 -- Identify categories without English translations

SELECT DISTINCT p.product_category_name
FROM products p
LEFT JOIN category_translation t
    ON p.product_category_name = t.product_category_name
WHERE t.product_category_name IS NULL
    AND p.product_category_name IS NOT NULL;

-- Q19. Category sales contribution
with category_sales as(
SELECT
    COALESCE(p.product_category_name,
            'Unknown Category') as category_name,
    SUM(oi.price) AS total_sales
FROM
    products p
        JOIN
    order_items oi ON oi.product_id = p.product_id
        JOIN
    orders o ON o.order_id = oi.order_id
WHERE
    order_status = 'delivered'
GROUP BY product_category_name
)

select category_name, total_sales,  round(total_sales/sum(total_sales) over() *100,2 ) as category_sales_contribution_pct
from category_sales
order by category_sales_contribution_pct desc;

-- Q20. Top 10 sellers by merchandise sales
WITH top_sellers AS (
    SELECT
        oi.seller_id,
        ROUND(SUM(oi.price), 2) AS total_sales,
        COUNT(DISTINCT oi.order_id) AS total_orders,
        COUNT(oi.order_item_id) AS total_items_sold,
        ROUND(SUM(oi.price) /
              COUNT(DISTINCT oi.order_id), 2) AS avg_order_value
    FROM order_items oi
    JOIN orders o
        ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY oi.seller_id
    ORDER BY total_sales DESC, oi.seller_id
    LIMIT 10
)
SELECT
    ts.*,
    s.seller_state
FROM top_sellers ts
JOIN sellers s
    ON ts.seller_id = s.seller_id
ORDER BY ts.total_sales DESC;

-- Q21. Highest late-delivery rates among sellers with at least 50 eligible orders
SELECT
    oi.seller_id,
    COUNT(DISTINCT o.order_id) AS total_orders,
    COUNT(DISTINCT CASE
        WHEN DATE(o.order_delivered_customer_date) >
             DATE(o.order_estimated_delivery_date)
        THEN o.order_id
    END) AS late_orders,
    ROUND(
        COUNT(DISTINCT CASE
            WHEN DATE(o.order_delivered_customer_date) >
                 DATE(o.order_estimated_delivery_date)
            THEN o.order_id
        END) / COUNT(DISTINCT o.order_id) * 100, 2
    ) AS late_delivery_pct
FROM order_items oi
JOIN orders o
    ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
    AND o.order_delivered_customer_date IS NOT NULL
    AND o.order_estimated_delivery_date IS NOT NULL
GROUP BY oi.seller_id
HAVING total_orders >= 50
ORDER BY late_delivery_pct DESC, oi.seller_id
LIMIT 10;
