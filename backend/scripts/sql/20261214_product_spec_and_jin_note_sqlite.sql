-- 商品规格字段 + 用户质量数量附注斤偏好（SQLite）
-- 执行前备份。可重复执行性差（SQLite 无 ADD COLUMN IF NOT EXISTS），重复执行报错可忽略。

ALTER TABLE products ADD COLUMN spec_amount NUMERIC(10, 3);
ALTER TABLE products ADD COLUMN spec_unit_id INTEGER REFERENCES units(id) ON DELETE SET NULL;
ALTER TABLE users ADD COLUMN mass_jin_annotation BOOLEAN NOT NULL DEFAULT 0;
