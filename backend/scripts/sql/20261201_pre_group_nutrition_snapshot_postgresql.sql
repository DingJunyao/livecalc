-- 商品入组前营养快照（PostgreSQL）
ALTER TABLE products ADD COLUMN IF NOT EXISTS pre_group_custom_nutrition_data JSONB;
ALTER TABLE products ADD COLUMN IF NOT EXISTS pre_group_custom_nutrition_source VARCHAR(50);
