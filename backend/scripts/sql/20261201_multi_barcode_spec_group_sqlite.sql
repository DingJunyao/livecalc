-- 多条码收口 + 商品规格组（SQLite）
-- 执行前请备份 data/livecalc.db。脚本按“新库/未执行过 20260314 迁移”的库设计；
-- 若某列已存在，跳过对应语句即可（Alembic 迁移已做 inspector 判断）。

CREATE TABLE IF NOT EXISTS product_spec_groups (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name VARCHAR(200) NOT NULL,
  ingredient_id INTEGER NOT NULL REFERENCES ingredients(id),
  custom_nutrition_data JSON,
  custom_nutrition_source VARCHAR(50),
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  created_by INTEGER REFERENCES users(id),
  updated_by INTEGER REFERENCES users(id),
  is_active BOOLEAN NOT NULL DEFAULT 1
);
CREATE INDEX IF NOT EXISTS ix_product_spec_groups_id ON product_spec_groups(id);
CREATE INDEX IF NOT EXISTS ix_product_spec_groups_name ON product_spec_groups(name);
CREATE INDEX IF NOT EXISTS ix_product_spec_groups_ingredient_id ON product_spec_groups(ingredient_id);

-- 若列不存在再执行：
ALTER TABLE products ADD COLUMN spec_group_id INTEGER REFERENCES product_spec_groups(id);
CREATE INDEX IF NOT EXISTS ix_products_spec_group_id ON products(spec_group_id);

-- 回填现有单条码（跳过已存在的码）
INSERT INTO product_barcodes
  (product_id, barcode, barcode_type, is_primary, is_active, created_at, updated_at)
SELECT p.id, TRIM(p.barcode), 'gtin',
       CASE WHEN EXISTS (
         SELECT 1 FROM product_barcodes b
         WHERE b.product_id = p.id AND b.is_primary = 1 AND b.is_active = 1
       ) THEN 0 ELSE 1 END,
       1, p.created_at, p.updated_at
FROM products p
WHERE p.barcode IS NOT NULL AND TRIM(p.barcode) <> ''
  AND NOT EXISTS (SELECT 1 FROM product_barcodes b WHERE b.barcode = TRIM(p.barcode));

-- 去重后建唯一索引（重复码先停用 id 较大的行）
UPDATE product_barcodes SET is_active = 0, is_primary = 0
WHERE id NOT IN (SELECT MIN(id) FROM product_barcodes GROUP BY barcode);
CREATE UNIQUE INDEX IF NOT EXISTS uq_product_barcodes_barcode ON product_barcodes(barcode);

-- 验证
SELECT COUNT(*) AS products_with_barcode FROM products WHERE barcode IS NOT NULL AND TRIM(barcode) <> '';
SELECT COUNT(*) AS barcode_rows FROM product_barcodes WHERE is_active = 1;

-- 回滚（谨慎）：
-- DROP INDEX IF EXISTS uq_product_barcodes_barcode;
-- DROP INDEX IF EXISTS ix_products_spec_group_id;
-- ALTER TABLE products DROP COLUMN spec_group_id;   -- 需 SQLite >= 3.35
-- DROP TABLE product_spec_groups;
