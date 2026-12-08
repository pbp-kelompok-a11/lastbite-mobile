import 'dart:convert';

import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../../../core/api_config.dart';
import '../models/order.dart';

class OrderApiException implements Exception {
  const OrderApiException(this.message);

  final String message;
}

class OrderApi {
  OrderApi(this._request);

  final CookieRequest _request;
  static const _orders = '/api/orders/';
  static const _timeout = Duration(seconds: 15);

  Future<List<Order>> fetchOrders() => _fetchList(_orders, Order.fromJson);

  Future<List<ReservableBag>> fetchBags() =>
      _fetchList('/api/surprise-bags/', ReservableBag.fromJson);

  Future<Order> reserve(ReservableBag bag, int quantity, String key) =>
      _postOrder(_orders, {
        'surprise_bag': bag.id,
        'quantity': quantity,
        'reservation_key': key,
      });

  Future<Order> update(Order order, OrderAction action, {String? code}) =>
      _postOrder('$_orders${order.id}/${action.name}/', {
        'action': action.name,
        if (code != null) 'pickup_code': code,
      });

  Future<String> pickupCode(Order order) async {
    final response = await _request
        .get(ApiConfig.url('$_orders${order.id}/pickup-code/'))
        .timeout(_timeout);
    if (response is Map<String, dynamic> && response['pickup_code'] is String) {
      return response['pickup_code'] as String;
    }
    throw _failure(response);
  }

  Future<List<T>> _fetchList<T>(
    String path,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    final response = await _request.get(ApiConfig.url(path)).timeout(_timeout);
    if (response is! List) throw _failure(response);
    return response
        .map((item) => fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Order> _postOrder(String path, Map<String, Object> fields) async {
    final response = await _request
        .postJson(ApiConfig.url(path), jsonEncode(fields))
        .timeout(_timeout);
    if (response is Map<String, dynamic> && response['id'] is String) {
      return Order.fromJson(response);
    }
    throw _failure(response);
  }

  OrderApiException _failure(Object? response) {
    if (response is Map) {
      for (final value in response.values) {
        if (value is String && value.isNotEmpty) {
          return OrderApiException(value);
        }
        if (value is List && value.isNotEmpty && value.first is String) {
          return OrderApiException(value.first as String);
        }
      }
    }
    return const OrderApiException('Respons pesanan tidak dapat dibaca.');
  }
}

String orderError(Object error) => error is OrderApiException
    ? error.message
    : 'Koneksi atau layanan Order bermasalah. Coba lagi.';
