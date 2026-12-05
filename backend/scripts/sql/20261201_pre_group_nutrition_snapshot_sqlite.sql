-- 商品入组前营养快照（SQLite）
ALTER TABLE products ADD COLUMN pre_group_custom_nutrition_data JSON;
ALTER TABLE products ADD COLUMN pre_group_custom_nutrition_source VARCHAR(50);
