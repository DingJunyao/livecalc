import '../../../core/api/api_client.dart';
import '../../../shared/models/nutrition.dart';
import '../../../shared/utils/nutrition_basis.dart';
import '../models/usda_models.dart';

class NutritionRepository {
  final ApiClient _client;
  NutritionRepository({ApiClient? client})
      : _client = client ?? ApiClient.instance;

  /// 原料营养（GET /nutrition/ingredients/{id}/nutrition）。
  /// 404（无营养数据）时返回 null。
  Future<NutritionInfo?> getIngredientNutrition(int id) async {
    try {
      final response =
          await _client.dio.get('/nutrition/ingredients/$id/nutrition');
      return NutritionInfo.fromJson(response.data as Map<String, dynamic>);
    } on Exception catch (e) {
      if (e.toString().contains('404')) return null;
      rethrow;
    }
  }

  /// 商品营养（GET /nutrition/products/{id}/nutrition，含继承原料的数据）。
  Future<NutritionInfo?> getProductNutrition(int id) async {
    try {
      final response =
          await _client.dio.get('/nutrition/products/$id/nutrition');
      return NutritionInfo.fromJson(response.data as Map<String, dynamic>);
    } on Exception catch (e) {
      if (e.toString().contains('404')) return null;
      rethrow;
    }
  }

  Future<MutationReviewResult> saveIngredientNutrition(
    int id,
    List<NutrientEntry> nutrients, {
    NutritionBasis basis = const NutritionBasis(),
  }) async {
    final response = await _client.dio.post(
      '/nutrition/ingredients/$id/nutrition',
      data: _payload(nutrients, basis),
    );
    return MutationReviewResult.fromJson(
      response.data is Map
          ? Map<String, dynamic>.from(response.data as Map)
          : {'success': true},
    );
  }

  Future<MutationReviewResult> saveProductNutrition(
    int id,
    List<NutrientEntry> nutrients, {
    NutritionBasis basis = const NutritionBasis(),
  }) async {
    final response = await _client.dio.post(
      '/nutrition/products/$id/nutrition',
      data: _payload(nutrients, basis),
    );
    return MutationReviewResult.fromJson(
      response.data is Map
          ? Map<String, dynamic>.from(response.data as Map)
          : {'success': true},
    );
  }

  Future<MutationReviewResult> saveSpecGroupNutrition(
    int groupId,
    List<NutrientEntry> nutrients, {
    NutritionBasis basis = const NutritionBasis(),
  }) async {
    final all = <String, dynamic>{};
    for (final n in nutrients) {
      all[n.originalKey ?? n.label] = {'value': n.value, 'unit': n.unit};
    }
    final response = await _client.dio.put(
      '/product-spec-groups/$groupId/nutrition',
      data: {
        'custom_nutrition_data': {
          'all_nutrients': all,
          'core_nutrients': all,
          'reference_amount': normalizeBasisAmount(basis.amount),
          'reference_unit': normalizeBasisUnit(basis.unit),
        },
      },
    );
    return MutationReviewResult.fromJson(
      response.data is Map
          ? Map<String, dynamic>.from(response.data as Map)
          : {'success': true},
    );
  }

  Future<MutationReviewResult> clearSpecGroupNutrition(int groupId) async {
    final response = await _client.dio.put(
      '/product-spec-groups/$groupId/nutrition',
      data: {'custom_nutrition_data': null},
    );
    return MutationReviewResult.fromJson(
      response.data is Map
          ? Map<String, dynamic>.from(response.data as Map)
          : {'success': true},
    );
  }

  /// 清空商品自定义营养（回退到继承原料数据）。
  Future<MutationReviewResult> clearProductNutrition(int id) async {
    final response =
        await _client.dio.put('/products/entity/$id/nutrition', data: null);
    return MutationReviewResult.fromJson(
      response.data is Map
          ? Map<String, dynamic>.from(response.data as Map)
          : {'success': true},
    );
  }

  Map<String, dynamic> _payload(
    List<NutrientEntry> nutrients,
    NutritionBasis basis,
  ) {
    return {
      'base_quantity': normalizeBasisAmount(basis.amount),
      'base_unit': normalizeBasisUnit(basis.unit),
      'source': 'custom',
      'nutrients': [
        for (final n in nutrients)
          {
            'name': n.label,
            'value': n.value,
            'unit': n.unit,
            if (n.originalKey != null && n.originalKey!.isNotEmpty)
              'key': n.originalKey,
          },
      ],
    };
  }
}
