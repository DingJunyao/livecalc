-- 把“完全未出现在名称中”的品牌折叠进商品名称（SQLite）
-- 执行前备份；品牌列保留不删。

UPDATE product_records
SET product_name = (
  SELECT SUBSTR(TRIM(p.brand) || ' ' || p.name, 1, 200)
  FROM products p WHERE p.id = product_records.product_id
)
WHERE product_id IN (
  SELECT id FROM products
  WHERE brand IS NOT NULL AND TRIM(brand) <> '' AND INSTR(name, TRIM(brand)) = 0
);

UPDATE products
SET name = SUBSTR(TRIM(brand) || ' ' || name, 1, 200)
WHERE brand IS NOT NULL AND TRIM(brand) <> '' AND INSTR(name, TRIM(brand)) = 0;

SELECT id, name, brand FROM products
WHERE brand IS NOT NULL AND TRIM(brand) <> '' AND INSTR(name, TRIM(brand)) > 0
ORDER BY id LIMIT 20;
