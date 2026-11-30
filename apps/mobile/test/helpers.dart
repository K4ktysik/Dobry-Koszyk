import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dobry_koszyk/core/api.dart';
import 'package:dobry_koszyk/core/storage.dart';

class MemoryTokenStorage extends TokenStorage {
  String? token;
  @override
  Future<String?> read() async => token;
  @override
  Future<void> write(String t) async => token = t;
  @override
  Future<void> clear() async => token = null;
}

typedef Handler = Object? Function(RequestOptions o);

/// Routes requests to canned JSON responses: key = "METHOD /path".
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.routes);
  final Map<String, Handler> routes;
  final List<String> calls = [];

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    final path = o.uri.path.replaceFirst('/api/v1', '');
    final key = '${o.method} $path';
    calls.add(key);
    final h = routes[key];
    if (h == null) {
      return ResponseBody.fromString(
        jsonEncode({
          'error': {'code': 'not_found', 'message': 'nf', 'details': null},
        }),
        404,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }
    final body = h(o);
    if (body is (int, Object)) {
      return ResponseBody.fromString(
        jsonEncode(body.$2),
        body.$1,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

ApiClient fakeApi(FakeAdapter adapter, {String? token = 'tok'}) {
  final storage = MemoryTokenStorage()..token = token;
  final dio = Dio(BaseOptions(baseUrl: 'http://test/api/v1'))..httpClientAdapter = adapter;
  return ApiClient(storage, dio: dio);
}

Map<String, dynamic> profileFixture({bool onboarded = true, int step = 0}) => {
  'user': {
    'id': 1,
    'email': null,
    'is_guest': true,
    'is_admin': false,
    'display_name': null,
    'language': 'pl',
    'city': null,
    'postal_code': null,
    'consent_health_data': false,
    'consent_ai_processing': false,
  },
  'household': {'id': 1, 'name': 'Dom', 'invite_code': 'ABCD1234'},
  'preferences': {
    'onboarding_step': step,
    'onboarding_completed': onboarded,
    'diet_type': 'none',
    'diet_preferences': [],
    'cooking_styles': [],
    'meal_types': ['breakfast', 'lunch', 'dinner'],
    'plan_days': [0, 1, 2, 3, 4, 5, 6],
    'cook_days': [0, 1, 2, 3, 4, 5, 6],
    'max_total_minutes': null,
    'optimization_mode': 'balanced',
    'max_stores': 2,
    'allow_over_budget': false,
    'notifications': {},
    'quiet_hours': {'from': '22:00', 'to': '07:00'},
  },
  'members': [
    {
      'id': 1,
      'name': 'Ja',
      'age_group': 'adult',
      'portion_pct': 100,
      'user_id': 1,
      'allergens': [],
      'avoid_traces': true,
      'excluded_ingredients': [],
      'custom_allergens': [],
      'preferences': [],
    },
  ],
  'equipment': ['electric_stove'],
  'stores': ['biedronka'],
  'loyalty_programs': [],
  'budget': {'amount_grosze': 20000, 'period': 'week'},
  'nutrition_goal': null,
};

Map<String, dynamic> planFixture() => {
  'id': 7,
  'week_start': '2026-12-07',
  'status': 'active',
  'version': 1,
  'optimization_mode': 'balanced',
  'solver_status': 'feasible',
  'shopping_list_id': 3,
  'summary': {
    'budget_grosze': 20000,
    'basket_total_grosze': 9279,
    'basket_regular_grosze': 9500,
    'promo_savings_grosze': 221,
    'used_ingredients_cost_grosze': 6081,
    'leftover_value_grosze': 3198,
    'budget_remaining_grosze': 10721,
    'items_count': 12,
    'price_coverage_pct': 0,
    'demo_prices': true,
    'prices_as_of': '2026-12-07T09:00:00+01:00',
    'stores': [],
    'stages': [
      {'code': 'fetch_offers', 'ms': 12},
    ],
  },
  'items': [
    {
      'id': 1,
      'day': '2026-12-07',
      'meal_type': 'lunch',
      'recipe_id': 5,
      'recipe_code': 'spaghetti_bolognese',
      'title': 'Spaghetti bolognese',
      'image_url': null,
      'total_minutes': 40,
      'kcal_per_portion': 650,
      'portions': 1.0,
      'portions_pct': 100,
      'cost_grosze': 512,
      'cost_per_portion_grosze': 512,
      'prep_day': '2026-12-07',
      'cooked': false,
      'notes': {},
    },
  ],
};
