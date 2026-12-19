"""商品名称规格解析（spec_parser）测试。"""
from app.services.spec_parser import parse_specs, primary_spec


def test_parse_mass_and_volume():
    assert parse_specs("有机菠菜 300g") == [(300.0, "g")]
    assert parse_specs("纯牛奶 250ML") == [(250.0, "mL")]
    assert parse_specs("洗衣液 2L") == [(2.0, "L")]
    assert parse_specs("大米 5kg") == [(5.0, "kg")]
    assert parse_specs("五花肉 1.5斤") == [(1.5, "斤")]
    assert parse_specs("虾米 2两") == [(2.0, "两")]


def test_parse_chinese_unit_aliases():
    assert parse_specs("菠菜 300克") == [(300.0, "g")]
    assert parse_specs("面粉 1千克") == [(1.0, "kg")]
    assert parse_specs("牛奶 250毫升") == [(250.0, "mL")]
    assert parse_specs("酱油 1升") == [(1.0, "L")]


def test_parse_count_packages():
    assert parse_specs("抽纸 3包") == [(3.0, "包")]
    assert parse_specs("可乐 24罐") == [(24.0, "罐")]


def test_primary_spec_takes_last_match():
    """主规格取最后一个匹配：规格惯例写在名称尾部。"""
    assert primary_spec("鸡蛋 10枚 500g") == (500.0, "g")
    assert primary_spec("抽纸 3包") == (3.0, "包")


def test_parse_ignores_non_food_or_missing_units():
    assert parse_specs("维生素 500mg") == []
    assert parse_specs("无规格商品") == []
    assert parse_specs("") == []
    assert parse_specs(None) == []
    assert primary_spec("无规格商品") is None
