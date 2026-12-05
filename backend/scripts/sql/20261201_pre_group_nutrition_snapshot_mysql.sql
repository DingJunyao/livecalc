-- 商品入组前营养快照（MySQL）
ALTER TABLE products ADD COLUMN pre_group_custom_nutrition_data JSON NULL;
ALTER TABLE products ADD COLUMN pre_group_custom_nutrition_source VARCHAR(50) NULL;
