-- 商品规格字段 + 用户质量数量附注斤偏好（PostgreSQL，未启用 PostGIS，启用 PostGIS 同样适用）
-- 执行前备份。脚本可重复执行（IF NOT EXISTS）。

ALTER TABLE products ADD COLUMN IF NOT EXISTS spec_amount NUMERIC(10, 3);
ALTER TABLE products ADD COLUMN IF NOT EXISTS spec_unit_id INTEGER REFERENCES units(id) ON DELETE SET NULL;
ALTER TABLE users ADD COLUMN IF NOT EXISTS mass_jin_annotation BOOLEAN NOT NULL DEFAULT FALSE;
