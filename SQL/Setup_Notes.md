# Setup and validation notes

The provided table and import scripts are intended for a fresh schema, never to overwrite or reload an existing project. Import results depend on MySQL's CSV parsing and client settings; inspect warnings and compare all nine row counts.

The original project encountered duplicated order-item records after an interrupted/repeated import. These were investigated by comparing total rows, DISTINCT rows and distinct composite keys. An order_id can legitimately occur multiple times; the item key is (order_id, order_item_id). Before deduplicating, distinguish exact duplicate rows from conflicting records with the same key. Keep backups and only alter data when the discrepancy has been verified.

After validating that the columns contain unique non-NULL values, the following optional keys and indexes can help enforce grain and support joins. Skip an index or key if it already exists. Do not run these before validating data. No foreign key constraints are asserted in the project.

```sql
ALTER TABLE orders ADD PRIMARY KEY (order_id);
ALTER TABLE customers ADD PRIMARY KEY (customer_id);
ALTER TABLE order_items ADD PRIMARY KEY (order_id, order_item_id);
ALTER TABLE products ADD PRIMARY KEY (product_id);
ALTER TABLE sellers ADD PRIMARY KEY (seller_id);

CREATE INDEX idx_orders_customer ON orders(customer_id);
CREATE INDEX idx_items_product ON order_items(product_id);
CREATE INDEX idx_items_seller ON order_items(seller_id);
CREATE INDEX idx_reviews_order ON reviews(order_id);
CREATE INDEX idx_payments_order ON payments(order_id);
```

Use EXPLAIN to check execution plans before adding further indexes; the project does not claim a measured speedup. The geolocation table has multiple records per ZIP prefix, so do not apply a unique ZIP-prefix key or join it to item-level facts without first selecting an appropriate geographic grain.
