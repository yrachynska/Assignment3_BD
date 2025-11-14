create schema ass3;
drop table ass3.orders_fact;

CREATE TABLE ass3.customers_stage AS
SELECT
customer_id, last_name, first_name,
COALESCE(phone_number, 'no_phone') AS phone_number,
COALESCE(purchases_num, 0) AS purchases_num
FROM ass3.customers_raw
WHERE customer_id IS NOT NULL;

CREATE TABLE ass3.employers_stage AS
SELECT
employee_id, last_name, first_name,salary,position,
FROM ass3.employee_raw
WHERE employee_id IS NOT NULL
AND salary IS NOT NULL
AND position IS NOT NULL;


CREATE TABLE ass3.products_stage AS
SELECT
product_id, name, cost,price,quantity
FROM ass3.products_raw
WHERE product_id IS NOT NULL
AND name IS NOT NULL
AND cost IS NOT NULL
AND price IS NOT NULL
AND quantity IS NOT NULL;


CREATE TABLE ass3.location_stage AS
SELECT * FROM(
SELECT
cast(JSON_VALUE(string_field_0,'$.location_id') as int64) AS location_id,
JSON_VALUE(string_field_0, '$.street_name') AS street_name ,
JSON_VALUE(string_field_0,'$.city') AS  city,
JSON_VALUE(string_field_0,'$.area') AS area, 
JSON_VALUE(string_field_0, '$.type') AS type,
JSON_VALUE(string_field_0, '$.district') AS district
FROM ass3.location_raw
)
WHERE location_id IS NOT NULL
AND street_name IS NOT NULL
AND city IS NOT NULL
AND area IS NOT NULL
AND type IS NOT NULL
AND district IS NOT NULL;


CREATE TABLE ass3.orders_stage AS
SELECT *
FROM
(
SELECT
CAST(JSON_VALUE(string_field_0,'$.order_id') AS INT64) AS order_id,
CAST(JSON_VALUE(string_field_0,'$.location_id') AS INT64)  AS location_id,
CAST(JSON_VALUE(string_field_0,'$.employee_id') AS INT64) AS employee_id,
CAST(JSON_VALUE(string_field_0,'$.customer_id') AS INT64) AS customer_id,
CAST(JSON_VALUE(string_field_0,  '$.product_id') AS INT64) AS product_id,
CAST(JSON_VALUE(string_field_0, '$.date')AS  TIMESTAMP)AS order_date
FROM ass3.orders_raw
)
WHERE order_id IS NOT NULL
AND location_id IS NOT NULL
AND employee_id IS NOT NULL
AND customer_id IS NOT NULL
AND product_id IS NOT NULL
AND order_date IS NOT NULL;

CREATE TABLE ass3.orders_fact AS
SELECT
os.order_id ,os.customer_id, os.employee_id,
os.product_id, os.location_id ,
os.order_date,
ps.price,
(ps.price - ps.cost) AS margin
FROM ass3.orders_stage os
JOIN ass3.products_stage ps ON os.product_id = ps.product_id;


CREATE TABLE ass3.dim_products AS
SELECT
product_id, name, price, quantity, cost, 
TRUE AS active_row,
CURRENT_TIMESTAMP() AS start_date,
NULL AS end_date
FROM ass3.products_stage;

---
UPDATE ass3.dim_products dim
SET
  dim.active_row = FALSE,
  dim.end_date = CURRENT_TIMESTAMP()
WHERE
  dim.active_row = TRUE
  AND EXISTS (
    SELECT 1 FROM ass3.products_stage stg
    WHERE stg.product_id = dim.product_id
      AND (stg.price != dim.price OR stg.quantity != dim.quantity OR stg.cost != dim.cost)
  );

INSERT INTO ass3.dim_products (
  product_id, name, price, quantity, cost,
  active_row, start_date, end_date
)
SELECT
  stg.product_id, stg.name, stg.price, stg.quantity, stg.cost,
  TRUE AS active_row,
  CURRENT_TIMESTAMP() AS start_date,
  NULL AS end_date                                 
FROM ass3.products_stage stg
WHERE
  stg.product_id NOT IN (
    SELECT dim.product_id
    FROM ass3.dim_products dim
    WHERE dim.active_row = TRUE
  );
---

CREATE TABLE ass3.dim_customers AS
SELECT
customer_id,
last_name,first_name, phone_number, purchases_num,
FROM ass3.customers_stage;


CREATE TABLE  ass3.dim_employers AS
SELECT employee_id,last_name,  first_name,position, salary,
FROM ass3.employers_stage;


CREATE TABLE ass3.dim_location AS
SELECT location_id,  street_name, city,area, type, district,
FROM ass3.location_stage;

create table ass3.matrics_cities as
select 
loc.city,
max(em.salary) as max_salary,
count(ord.customer_id) as count_customer,
avg(ord.margin) as avg_margin
from `ass3.orders_fact`as ord
join `ass3.dim_location` as loc 
on loc.location_id=ord.location_id
join `ass3.dim_employers` as em
on em.employee_id=ord.employee_id
group by loc.city;









