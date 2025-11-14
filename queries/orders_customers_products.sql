SELECT
    c.customer_name    AS customer_name,
    c.customer_email   AS customer_email,
    p.product_name     AS product_name,
    p.category         AS category,
    o.quantity         AS quantity,
    o.price_per_unit   AS price_per_unit,
    o.total_amount     AS total_amount,
    o.order_date       AS order_date
FROM orders    AS o
INNER JOIN customers AS c
    ON o.customer_id = c.customer_id
INNER JOIN products  AS p
    ON o.product_id = p.product_id
ORDER BY o.order_date DESC;

