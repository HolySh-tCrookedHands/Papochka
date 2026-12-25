import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../models/order_models.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/ws_connection_dot.dart';

class DisplayScreen extends StatefulWidget {
  const DisplayScreen({super.key});

  @override
  State<DisplayScreen> createState() => _DisplayScreenState();
}

class _DisplayScreenState extends State<DisplayScreen> {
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
        _orders = all;
        _isLoading = false;
      });
      _connectWs();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _connectWs() {
    _wsSub?.cancel();
    _channel?.sink.close();
    _channel = ApiService.connectWs('display');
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
            final idx = _orders.indexWhere((o) => o.id == order.id);
            idx != -1 ? _orders[idx] = order : _orders.add(order);
          } else if (event == 'order_removed') {
            _orders.removeWhere((o) => o.id == order.id);
          }
        });
      },
      onDone: () => mounted ? setState(() => _isWsConnected = false) : null,
      onError: (_) => mounted ? setState(() => _isWsConnected = false) : null,
    );
  }

  @override
  void dispose() {
    _wsSub?.cancel();
    _channel?.sink.close();
    super.dispose();
  }

  // --- Хелперы разметки ---

  Widget _buildOrderTile(String number, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        border: Border.all(color: color, width: 2.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        number,
        style: TextStyle(
          fontSize: 40,
          fontWeight: FontWeight.w900,
          color: color,
          letterSpacing: 1.5,
        ),
      ),
    );
  }

  Widget _buildColumn({
    required String title,
    required Color accentColor,
    required List<OrderModel> orders,
    required String emptyText,
  }) {
    return Expanded(
      child: Container(
        color: accentColor.withValues(alpha: 0.05),
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: accentColor,
                letterSpacing: 1.2,
              ),
            ),
            const Divider(height: 32, color: Colors.white12),
            Expanded(
              child: orders.isEmpty
                  ? EmptyStateView(
                      icon: Icons.hourglass_empty,
                      title: emptyText,
                    )
                  : SingleChildScrollView(
                      child: Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        alignment: WrapAlignment.center,
                        children: orders
                            .map(
                              (o) =>
                                  _buildOrderTile(o.orderNumber, accentColor),
                            )
                            .toList(),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final preparing = _orders
        .where((o) => o.status == 'new' || o.status == 'preparing')
        .toList();
    final ready = _orders.where((o) => o.status == 'ready').toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Кофейня «Papochka» — Очередь заказов'),
        centerTitle: true,
        actions: [
          WsConnectionDot(isConnected: _isWsConnected),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadOrders),
        ],
      ),
      body: Row(
        children: [
          _buildColumn(
            title: 'ГОТОВЯТСЯ',
            accentColor: PapochkaColors.statusPreparing,
            orders: preparing,
            emptyText: 'Нет заказов в работе',
          ),
          const VerticalDivider(width: 2, color: Colors.white12),
          _buildColumn(
            title: 'ГОТОВЫ К ВЫДАЧЕ',
            accentColor: PapochkaColors.statusReady,
            orders: ready,
            emptyText: 'Ожидаем готовые заказы',
          ),
        ],
      ),
    );
  }
}
