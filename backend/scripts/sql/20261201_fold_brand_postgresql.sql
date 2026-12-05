-- 把“完全未出现在名称中”的品牌折叠进商品名称（PostgreSQL）
-- 执行前备份；品牌列保留不删。

UPDATE product_records r
SET product_name = LEFT(TRIM(p.brand) || ' ' || p.name, 200)
FROM products p
WHERE p.id = r.product_id
  AND p.brand IS NOT NULL AND TRIM(p.brand) <> '' AND POSITION(TRIM(p.brand) IN p.name) = 0;

UPDATE products
SET name = LEFT(TRIM(brand) || ' ' || name, 200)
WHERE brand IS NOT NULL AND TRIM(brand) <> '' AND POSITION(TRIM(brand) IN name) = 0;

SELECT id, name, brand FROM products
WHERE brand IS NOT NULL AND TRIM(brand) <> '' AND POSITION(TRIM(brand) IN name) > 0
ORDER BY id LIMIT 20;
