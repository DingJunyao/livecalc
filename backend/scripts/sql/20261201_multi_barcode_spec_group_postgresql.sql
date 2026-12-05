-- 多条码收口 + 商品规格组（PostgreSQL，未启用 PostGIS）
-- 执行前备份。脚本可重复执行（IF NOT EXISTS）。

CREATE TABLE IF NOT EXISTS product_spec_groups (
  id SERIAL PRIMARY KEY,
  name VARCHAR(200) NOT NULL,
  ingredient_id INTEGER NOT NULL REFERENCES ingredients(id),
  custom_nutrition_data JSONB,
  custom_nutrition_source VARCHAR(50),
  created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
  created_by INTEGER REFERENCES users(id),
  updated_by INTEGER REFERENCES users(id),
  is_active BOOLEAN NOT NULL DEFAULT TRUE
);
CREATE INDEX IF NOT EXISTS ix_product_spec_groups_name ON product_spec_groups(name);
CREATE INDEX IF NOT EXISTS ix_product_spec_groups_ingredient_id ON product_spec_groups(ingredient_id);

ALTER TABLE products ADD COLUMN IF NOT EXISTS spec_group_id INTEGER REFERENCES product_spec_groups(id) ON DELETE SET NULL;
CREATE INDEX IF NOT EXISTS ix_products_spec_group_id ON products(spec_group_id);

INSERT INTO product_barcodes
  (product_id, barcode, barcode_type, is_primary, is_active, created_at, updated_at)
SELECT p.id, TRIM(p.barcode), 'gtin',
       NOT EXISTS (
         SELECT 1 FROM product_barcodes b
         WHERE b.product_id = p.id AND b.is_primary AND b.is_active
       ),
       TRUE, p.created_at, p.updated_at
FROM products p
WHERE p.barcode IS NOT NULL AND TRIM(p.barcode) <> ''
  AND NOT EXISTS (SELECT 1 FROM product_barcodes b WHERE b.barcode = TRIM(p.barcode));

WITH keep AS (
  SELECT MIN(id) AS keep_id, barcode FROM product_barcodes GROUP BY barcode
)
UPDATE product_barcodes b
SET is_active = FALSE, is_primary = FALSE
FROM keep
WHERE keep.barcode = b.barcode AND b.id <> keep.keep_id;

CREATE UNIQUE INDEX IF NOT EXISTS uq_product_barcodes_barcode ON product_barcodes(barcode);

SELECT COUNT(*) AS products_with_barcode FROM products WHERE barcode IS NOT NULL AND TRIM(barcode) <> '';
SELECT COUNT(*) AS barcode_rows FROM product_barcodes WHERE is_active;
