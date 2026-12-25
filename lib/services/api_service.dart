import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';

import '../config.dart';
import '../models/menu_models.dart';
import '../models/order_models.dart';

class ApiService {
  static Map<String, String> _headers(String role) => {
    'Content-Type': 'application/json',
    'X-Role': role,
  };

  static Future<({List<MenuItemModel> items, List<ModifierModel> modifiers})>
  fetchMenu() async {
    final res = await http.get(Uri.parse('${AppConfig.baseUrl}/api/menu'));
    if (res.statusCode != 200) throw Exception('Ошибка загрузки меню');
    final data = jsonDecode(utf8.decode(res.bodyBytes));
    return (
      items: (data['items'] as List)
          .map((e) => MenuItemModel.fromJson(e))
          .toList(),
      modifiers: (data['modifiers'] as List)
          .map((e) => ModifierModel.fromJson(e))
          .toList(),
    );
  }

  static Future<List<OrderModel>> fetchActiveOrders() async {
    final res = await http.get(Uri.parse('${AppConfig.baseUrl}/api/orders'));
    if (res.statusCode != 200) throw Exception('Ошибка загрузки заказов');
    final list = jsonDecode(utf8.decode(res.bodyBytes)) as List;
    return list.map((e) => OrderModel.fromJson(e)).toList();
  }

  static Future<void> createOrder(List<CartItem> cart, String? comment) async {
    final body = {
      'comment': (comment != null && comment.trim().isNotEmpty)
          ? comment.trim()
          : null,
      'items': cart
          .map(
            (c) => {
              'menu_item_id': c.menuItem.id,
              'quantity': c.quantity,
              'modifier_ids': c.modifiers.map((m) => m.id).toList(),
            },
          )
          .toList(),
    };
    final res = await http.post(
      Uri.parse('${AppConfig.baseUrl}/api/orders'),
      headers: _headers('barista'),
      body: jsonEncode(body),
    );
    if (res.statusCode != 200)
      throw Exception('Не удалось создать заказ: ${res.body}');
  }

  static Future<void> triggerOrderAction(
    int orderId,
    String action,
    String role,
  ) async {
    // action: start | ready | complete | cancel
    final res = await http.post(
      Uri.parse('${AppConfig.baseUrl}/api/orders/$orderId/$action'),
      headers: _headers(role),
    );
    if (res.statusCode != 200) throw Exception('Ошибка обновления статуса');
  }

  static WebSocketChannel connectWs(String role) {
    return WebSocketChannel.connect(Uri.parse('${AppConfig.wsBaseUrl}/$role'));
  }
}
