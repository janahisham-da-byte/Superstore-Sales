USE CentralSuperstoreDB;
GO
SELECT 'dim_customers' AS TableName, COUNT(*) AS TotalRows FROM dim_customers
UNION ALL SELECT 'dim_locations', COUNT(*) FROM dim_locations
UNION ALL SELECT 'dim_products', COUNT(*) FROM dim_products
UNION ALL SELECT 'dim_orders', COUNT(*) FROM dim_orders
UNION ALL SELECT 'fact_order_items', COUNT(*) FROM fact_order_items;
GO

SELECT 
    COUNT(DISTINCT order_id) AS total_orders,
    COUNT(row_id) AS total_line_items,
    SUM(quantity) AS total_units_sold,
    ROUND(SUM(sales), 2) AS total_sales,
    ROUND(SUM(profit), 2) AS total_profit,
    ROUND(AVG(profit), 2) AS avg_profit_per_item,
    ROUND(MAX(sales), 2) AS max_single_item_sale,
    ROUND(AVG(discount) * 100, 2) AS avg_discount_pct,
    ROUND((SUM(profit) / SUM(sales)) * 100, 2) AS profit_margin_pct
FROM fact_order_items;

SELECT 
    l.state,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(f.sales), 2) AS total_sales,
    ROUND(SUM(f.profit), 2) AS total_profit,
    ROUND(AVG(f.discount) * 100, 2) AS avg_discount_pct,
    ROUND((SUM(f.profit) / SUM(f.sales)) * 100, 2) AS profit_margin_pct
FROM fact_order_items f
JOIN dim_orders o ON f.order_id = o.order_id
JOIN dim_locations l ON o.postal_code = l.postal_code
GROUP BY l.state
ORDER BY total_sales DESC;

SELECT 
    p.category,
    COUNT(f.row_id) AS items_sold,
    ROUND(SUM(f.sales), 2) AS total_sales,
    ROUND(SUM(f.profit), 2) AS total_profit,
    ROUND(AVG(f.profit), 2) AS avg_profit,
    ROUND(AVG(f.discount) * 100, 2) AS avg_discount_pct,
    ROUND((SUM(f.profit) / SUM(f.sales)) * 100, 2) AS profit_margin_pct
FROM fact_order_items f
JOIN dim_products p ON f.product_key = p.product_key
GROUP BY p.category
ORDER BY avg_discount_pct DESC;

SELECT TOP 10
    l.city,
    l.state,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(f.sales), 2) AS total_sales,
    ROUND(SUM(f.profit), 2) AS total_profit
FROM fact_order_items f
JOIN dim_orders o ON f.order_id = o.order_id
JOIN dim_locations l ON o.postal_code = l.postal_code
GROUP BY l.city, l.state
HAVING SUM(f.profit) > 0
ORDER BY total_profit DESC;

SELECT 
    c.segment,
    COUNT(DISTINCT c.customer_id) AS unique_customers,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(f.sales), 2) AS total_sales,
    ROUND(SUM(f.profit), 2) AS total_profit,
    ROUND((SUM(f.profit) / SUM(f.sales)) * 100, 2) AS profit_margin_pct
FROM fact_order_items f
JOIN dim_orders o ON f.order_id = o.order_id
JOIN dim_customers c ON o.customer_id = c.customer_id
GROUP BY c.segment
ORDER BY total_sales DESC;

SELECT 
    p.category,
    p.sub_category,
    ROUND(SUM(f.sales), 2) AS total_sales,
    ROUND(SUM(f.profit), 2) AS total_profit,
    ROUND(AVG(f.discount) * 100, 2) AS avg_discount_pct
FROM fact_order_items f
JOIN dim_products p ON f.product_key = p.product_key
GROUP BY p.category, p.sub_category
HAVING SUM(f.profit) < 0
ORDER BY total_profit ASC;

SELECT 
    FORMAT(o.order_date, 'yyyy-MM') AS order_month,
    COUNT(DISTINCT o.order_id) AS orders,
    ROUND(SUM(f.sales), 2) AS monthly_sales,
    ROUND(SUM(f.profit), 2) AS monthly_profit
FROM fact_order_items f
JOIN dim_orders o ON f.order_id = o.order_id
GROUP BY FORMAT(o.order_date, 'yyyy-MM')
ORDER BY order_month ASC;

SELECT 
    o.ship_mode,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(AVG(CAST(DATEDIFF(DAY, o.order_date, o.ship_date) AS FLOAT)), 2) AS avg_shipping_days,
    ROUND(SUM(f.sales), 2) AS total_sales,
    ROUND(SUM(f.profit), 2) AS total_profit
FROM fact_order_items f
JOIN dim_orders o ON f.order_id = o.order_id
GROUP BY o.ship_mode
ORDER BY total_orders DESC;

SELECT 
    profit_tier,
    COUNT(*) AS product_count,
    ROUND(SUM(total_sales), 2) AS tier_sales,
    ROUND(SUM(total_profit), 2) AS tier_profit
FROM (
    SELECT 
        p.product_key,
        SUM(f.sales) AS total_sales,
        SUM(f.profit) AS total_profit,
        CASE 
            WHEN SUM(f.profit) >= 500 THEN 'High Profit (>= $500)'
            WHEN SUM(f.profit) > 0    THEN 'Medium Profit ($0.01 - $499.99)'
            ELSE 'Low / Loss (<= $0)'
        END AS profit_tier
    FROM fact_order_items f
    JOIN dim_products p ON f.product_key = p.product_key
    GROUP BY p.product_key
) t
GROUP BY profit_tier
ORDER BY tier_profit DESC;

SELECT 
    CASE 
        WHEN discount = 0     THEN '0% (No Discount)'
        WHEN discount <= 0.20 THEN '1% - 20% (Low)'
        WHEN discount <= 0.40 THEN '21% - 40% (Moderate)'
        ELSE '> 40% (Heavy)'
    END AS discount_bracket,
    COUNT(*) AS line_items,
    ROUND(SUM(sales), 2) AS total_sales,
    ROUND(SUM(profit), 2) AS total_profit,
    ROUND((SUM(profit) / SUM(sales)) * 100, 2) AS profit_margin_pct
FROM fact_order_items
GROUP BY 
    CASE 
        WHEN discount = 0     THEN '0% (No Discount)'
        WHEN discount <= 0.20 THEN '1% - 20% (Low)'
        WHEN discount <= 0.40 THEN '21% - 40% (Moderate)'
        ELSE '> 40% (Heavy)'
    END
ORDER BY profit_margin_pct DESC;

SELECT TOP 10
    p.product_id,
    p.product_name,
    p.category,
    ROUND(SUM(f.profit), 2) AS total_product_profit
FROM fact_order_items f
JOIN dim_products p ON f.product_key = p.product_key
GROUP BY p.product_key, p.product_id, p.product_name, p.category
HAVING SUM(f.profit) > (
    SELECT AVG(prod_profit) 
    FROM (SELECT SUM(profit) AS prod_profit FROM fact_order_items GROUP BY product_key) sub
)
ORDER BY total_product_profit DESC;

SELECT 
    l.state,
    ROUND(SUM(f.sales), 2) AS state_sales,
    ROUND(SUM(f.profit), 2) AS state_profit
FROM fact_order_items f
JOIN dim_orders o ON f.order_id = o.order_id
JOIN dim_locations l ON o.postal_code = l.postal_code
GROUP BY l.state
HAVING SUM(f.sales) < (
    SELECT AVG(state_total) 
    FROM (
        SELECT SUM(f2.sales) AS state_total
        FROM fact_order_items f2
        JOIN dim_orders o2 ON f2.order_id = o2.order_id
        JOIN dim_locations l2 ON o2.postal_code = l2.postal_code
        GROUP BY l2.state
    ) sub
)
ORDER BY state_sales DESC;