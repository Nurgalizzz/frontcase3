import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'models.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.status, this.code, this.isNetwork = false});

  final String message;
  final int? status;
  final String? code;

  /// Сетевой сбой: повтор с тем же Idempotency-Key безопасен.
  final bool isNetwork;

  /// Понятный текст по коду ошибки из contracts/api.md §1.
  String get friendly => switch (code) {
        'MISSING_IDEMPOTENCY_KEY' => 'Не передан ключ идемпотентности запроса',
        'IDEMPOTENCY_KEY_REUSED' => 'Этот ключ уже использован для другой поездки',
        'VALIDATION_ERROR' => 'Проверьте данные поездки: $message',
        'ORDER_NOT_FOUND' => 'Заказ не найден',
        'DATABASE_UNAVAILABLE' => 'База данных сервиса недоступна',
        'MIGRATIONS_NOT_APPLIED' => 'Сервис не готов: не применены миграции базы',
        _ => message,
      };

  @override
  String toString() => code != null ? friendly : message;
}

class CreateOrderResult {
  CreateOrderResult(this.order, this.replayed);
  final Order order;
  final bool replayed;
}

class ApiClient {
  ApiClient(this.baseUrl);

  final Uri baseUrl;
  static final _http = http.Client();
  static const _timeout = Duration(seconds: 10);

  // --- Оркестратор ---

  Future<Map<String, dynamic>> health() async => (await _get('/health')) as Map<String, dynamic>;

  Future<Map<String, dynamic>> ready() async => (await _get('/ready')) as Map<String, dynamic>;

  Future<OrderPage> listOrders({int limit = 20, int offset = 0}) async {
    final j = await _get('/orders', {'limit': '$limit', 'offset': '$offset'}) as Map<String, dynamic>;
    final items = (j['items'] as List).map((e) => Order.fromJson((e as Map).cast<String, dynamic>())).toList();
    return OrderPage(items, (j['total'] as num).toInt());
  }

  Future<Order> order(String id) async =>
      Order.fromJson((await _get('/orders/$id')) as Map<String, dynamic>);

  Future<List<OrderEvent>> events(String orderId) async {
    final j = await _get('/orders/$orderId/events') as Map<String, dynamic>;
    return (j['items'] as List).map((e) => OrderEvent.fromJson((e as Map).cast<String, dynamic>())).toList();
  }

  Future<CreateOrderResult> createOrder(Map<String, dynamic> body, String idempotencyKey) async {
    final res = await _send(() => _http.post(
          _uri('/orders'),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Idempotency-Key': idempotencyKey,
          },
          body: jsonEncode(body),
        ));
    final order = Order.fromJson(_decode(res) as Map<String, dynamic>);
    return CreateOrderResult(order, res.headers['idempotent-replayed'] == 'true');
  }

  // --- Админ-API имитатора (baseUrl = адрес имитатора) ---

  Future<List<BehaviorRule>> behavior() async => ((await _get('/admin/behavior')) as List)
      .map((e) => BehaviorRule.fromJson((e as Map).cast<String, dynamic>()))
      .toList();

  Future<void> setBehavior(BehaviorRule rule) async {
    await _send(() => _http.put(_uri('/admin/behavior'),
        headers: {'Content-Type': 'application/json'}, body: jsonEncode(rule.toJson())));
  }

  Future<void> clearBehavior() async {
    await _send(() => _http.delete(_uri('/admin/behavior')));
  }

  Future<List<SupplierReservation>> reservations() async => ((await _get('/admin/reservations')) as List)
      .map((e) => SupplierReservation.fromJson((e as Map).cast<String, dynamic>()))
      .toList();

  Future<void> resetSimulator() async {
    await _send(() => _http.post(_uri('/admin/reset')));
  }

  Future<int> reservationsCount() async => ((await _get('/admin/reservations')) as List).length;

  // --- Внутреннее ---

  Uri _uri(String path, [Map<String, String>? query]) =>
      baseUrl.replace(path: path, queryParameters: query);

  Future<Object?> _get(String path, [Map<String, String>? query]) async {
    final res = await _send(() => _http.get(_uri(path, query), headers: {'Accept': 'application/json'}));
    return _decode(res);
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    http.Response res;
    try {
      res = await request().timeout(_timeout);
    } on TimeoutException {
      throw ApiException('Сервер не ответил вовремя', isNetwork: true);
    } on SocketException {
      throw ApiException('Нет соединения с сервером', isNetwork: true);
    } on http.ClientException catch (e) {
      throw ApiException('Нет соединения с сервером (${e.message})', isNetwork: true);
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      try {
        final err = (jsonDecode(utf8.decode(res.bodyBytes)) as Map)['error'] as Map;
        throw ApiException(err['message'] as String, status: res.statusCode, code: err['code'] as String?);
      } on ApiException {
        rethrow;
      } catch (_) {
        throw ApiException('HTTP ${res.statusCode}', status: res.statusCode);
      }
    }
    return res;
  }

  Object? _decode(http.Response res) {
    if (res.bodyBytes.isEmpty) return null;
    return jsonDecode(utf8.decode(res.bodyBytes));
  }
}
