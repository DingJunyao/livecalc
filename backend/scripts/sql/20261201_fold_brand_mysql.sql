-- 把“完全未出现在名称中”的品牌折叠进商品名称（MySQL）
-- 执行前备份；品牌列保留不删。

UPDATE product_records r
JOIN products p ON p.id = r.product_id
SET r.product_name = LEFT(CONCAT(TRIM(p.brand), ' ', p.name), 200)
WHERE p.brand IS NOT NULL AND TRIM(p.brand) <> '' AND LOCATE(TRIM(p.brand), p.name) = 0;

UPDATE products
SET name = LEFT(CONCAT(TRIM(brand), ' ', name), 200)
WHERE brand IS NOT NULL AND TRIM(brand) <> '' AND LOCATE(TRIM(brand), name) = 0;

SELECT id, name, brand FROM products
WHERE brand IS NOT NULL AND TRIM(brand) <> '' AND LOCATE(TRIM(brand), name) > 0
ORDER BY id LIMIT 20;
