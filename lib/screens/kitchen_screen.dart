import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../models/order_models.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/order_card.dart';
import '../widgets/ws_connection_dot.dart';

class KitchenScreen extends StatefulWidget {
  const KitchenScreen({super.key});

  @override
  State<KitchenScreen> createState() => _KitchenScreenState();
}

class _KitchenScreenState extends State<KitchenScreen> {
  List<OrderModel> _orders = [];
  bool _isLoading = true;
  bool _isWsConnected = false;

  WebSocketChannel? _channel;
  StreamSubscription? _wsSub;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    try {
      final all = await ApiService.fetchActiveOrders();
      if (!mounted) return;
      setState(() {
        _orders = all
            .where((o) => o.status == 'new' || o.status == 'preparing')
            .toList();
        _isLoading = false;
      });
      _connectWs();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showSnack('Ошибка сети: $e');
    }
  }

  void _connectWs() {
    _wsSub?.cancel();
    _channel?.sink.close();
    _channel = ApiService.connectWs('kitchen');
    setState(() => _isWsConnected = true);

    _wsSub = _channel!.stream.listen(
      (raw) {
        final data = jsonDecode(raw);
        final event = data['event'];
        final order = OrderModel.fromJson(data['order']);
        if (!mounted) return;

        setState(() {
          if (event == 'order_created') {
            _orders.add(order);
          } else if (event == 'order_updated') {
            if (order.status == 'new' || order.status == 'preparing') {
              final idx = _orders.indexWhere((o) => o.id == order.id);
              idx != -1 ? _orders[idx] = order : _orders.add(order);
            } else {
              _orders.removeWhere((o) => o.id == order.id);
            }
          } else if (event == 'order_removed') {
            _orders.removeWhere((o) => o.id == order.id);
          }
        });
      },
      onDone: () => mounted ? setState(() => _isWsConnected = false) : null,
      onError: (_) => mounted ? setState(() => _isWsConnected = false) : null,
    );
  }

  void _showSnack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _changeStatus(OrderModel order, String action) async {
    try {
      await ApiService.triggerOrderAction(order.id, action, 'kitchen');
    } catch (e) {
      _showSnack('Ошибка: $e');
    }
  }

  @override
  void dispose() {
    _wsSub?.cancel();
    _channel?.sink.close();
    super.dispose();
  }

  // --- Хелперы разметки ---

  Widget _buildOrderFooter(OrderModel order) {
    final isNew = order.status == 'new';
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: isNew
            ? PapochkaColors.statusPreparing
            : PapochkaColors.statusReady,
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
      onPressed: () => _changeStatus(order, isNew ? 'start' : 'ready'),
      icon: Icon(isNew ? Icons.play_arrow : Icons.check_circle_outline),
      label: Text(
        isNew ? 'Взять в работу' : 'Готово к выдаче',
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildOrdersGrid() {
    if (_orders.isEmpty) {
      return const EmptyStateView(
        icon: Icons.coffee_maker_outlined,
        title: 'Очередь приготовления пуста',
        subtitle: 'Новые заказы появятся здесь автоматически',
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 380,
        childAspectRatio: 0.85,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: _orders.length,
      itemBuilder: (_, i) => OrderCard(
        order: _orders[i],
        showPrices: false,
        footer: _buildOrderFooter(_orders[i]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Экран Кухни / Бара — Papochka'),
        actions: [
          WsConnectionDot(isConnected: _isWsConnected),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadOrders),
        ],
      ),
      body: _buildOrdersGrid(),
    );
  }
}
