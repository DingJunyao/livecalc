-- 商品规格字段 + 用户质量数量附注斤偏好（MySQL）
-- 执行前备份。脚本可重复执行性差（MySQL 8.0 不支持 ADD COLUMN IF NOT EXISTS），重复执行报错可忽略。

ALTER TABLE products
  ADD COLUMN spec_amount DECIMAL(10, 3) NULL,
  ADD COLUMN spec_unit_id INT NULL;
ALTER TABLE products
  ADD CONSTRAINT fk_products_spec_unit FOREIGN KEY (spec_unit_id) REFERENCES units (id) ON DELETE SET NULL;
ALTER TABLE users
  ADD COLUMN mass_jin_annotation TINYINT(1) NOT NULL DEFAULT 0;
