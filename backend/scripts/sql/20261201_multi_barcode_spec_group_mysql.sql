-- 多条码收口 + 商品规格组（MySQL）
-- 执行前备份。若列/索引已存在请跳过对应语句。

CREATE TABLE IF NOT EXISTS product_spec_groups (
  id INTEGER PRIMARY KEY AUTO_INCREMENT,
  name VARCHAR(200) NOT NULL,
  ingredient_id INTEGER NOT NULL,
  custom_nutrition_data JSON NULL,
  custom_nutrition_source VARCHAR(50) NULL,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  created_by INTEGER NULL,
  updated_by INTEGER NULL,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  KEY ix_product_spec_groups_name (name),
  KEY ix_product_spec_groups_ingredient_id (ingredient_id),
  CONSTRAINT fk_psg_ingredient FOREIGN KEY (ingredient_id) REFERENCES ingredients(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

ALTER TABLE products ADD COLUMN spec_group_id INTEGER NULL;
ALTER TABLE products ADD KEY ix_products_spec_group_id (spec_group_id);
ALTER TABLE products ADD CONSTRAINT fk_products_spec_group
  FOREIGN KEY (spec_group_id) REFERENCES product_spec_groups(id) ON DELETE SET NULL;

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

UPDATE product_barcodes b
JOIN (
  SELECT MIN(id) AS keep_id, barcode FROM product_barcodes GROUP BY barcode
) keep ON keep.barcode = b.barcode
SET b.is_active = 0, b.is_primary = 0
WHERE b.id <> keep.keep_id;

CREATE UNIQUE INDEX uq_product_barcodes_barcode ON product_barcodes (barcode);

SELECT COUNT(*) AS products_with_barcode FROM products WHERE barcode IS NOT NULL AND TRIM(barcode) <> '';
SELECT COUNT(*) AS barcode_rows FROM product_barcodes WHERE is_active = 1;
