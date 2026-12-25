import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../models/menu_models.dart';
import '../models/order_models.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/menu_item_card.dart';
import '../widgets/modifier_picker_dialog.dart';
import '../widgets/order_card.dart';
import '../widgets/ws_connection_dot.dart';

class BaristaScreen extends StatefulWidget {
  const BaristaScreen({super.key});

  @override
  State<BaristaScreen> createState() => _BaristaScreenState();
}

class _BaristaScreenState extends State<BaristaScreen> {
  List<MenuItemModel> _menuItems = [];
  List<ModifierModel> _modifiers = [];
  List<OrderModel> _activeOrders = [];
  final List<CartItem> _cart = [];
  final TextEditingController _commentController = TextEditingController();

  String _selectedCategory = 'all';
  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _isWsConnected = false;

  WebSocketChannel? _channel;
  StreamSubscription? _wsSub;

  @override
  void initState() {
    super.initState();
    _initData();
  }

  Future<void> _initData() async {
    try {
      final menuData = await ApiService.fetchMenu();
      final orders = await ApiService.fetchActiveOrders();
      if (!mounted) return;
      setState(() {
        _menuItems = menuData.items;
        _modifiers = menuData.modifiers;
        _activeOrders = orders;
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
    _channel = ApiService.connectWs('barista');
    setState(() => _isWsConnected = true);

    _wsSub = _channel!.stream.listen(
      (raw) {
        final data = jsonDecode(raw);
        final event = data['event'];
        final order = OrderModel.fromJson(data['order']);
        if (!mounted) return;

        setState(() {
          if (event == 'order_created') {
            _activeOrders.add(order);
          } else if (event == 'order_updated') {
            final idx = _activeOrders.indexWhere((o) => o.id == order.id);
            idx != -1 ? _activeOrders[idx] = order : _activeOrders.add(order);
          } else if (event == 'order_removed') {
            _activeOrders.removeWhere((o) => o.id == order.id);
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
    _commentController.dispose();
    super.dispose();
  }

  void _showSnack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _onMenuItemTap(MenuItemModel item) async {
    if (item.category == 'dessert' || _modifiers.isEmpty) {
      setState(() => _cart.add(CartItem(menuItem: item, modifiers: [])));
      return;
    }
    final chosen = await ModifierPickerDialog.show(
      context,
      item: item,
      modifiers: _modifiers,
    );
    if (chosen != null) {
      setState(() => _cart.add(CartItem(menuItem: item, modifiers: chosen)));
    }
  }

  Future<void> _submitOrder() async {
    if (_cart.isEmpty || _isSubmitting) return;
    setState(() => _isSubmitting = true);
    try {
      await ApiService.createOrder(_cart, _commentController.text);
      if (!mounted) return;
      setState(() {
        _cart.clear();
        _commentController.clear();
      });
      _showSnack('Заказ отправлен на кухню');
    } catch (e) {
      _showSnack('Ошибка: $e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Widget _buildCategoryBar() {
    return Padding(
      padding: const EdgeInsets.all(10),
      child: SegmentedButton<String>(
        segments: const [
          ButtonSegment(value: 'all', label: Text('Все')),
          ButtonSegment(value: 'coffee', label: Text('Кофе')),
          ButtonSegment(value: 'tea', label: Text('Чай')),
          ButtonSegment(value: 'dessert', label: Text('Десерты')),
        ],
        selected: {_selectedCategory},
        onSelectionChanged: (val) =>
            setState(() => _selectedCategory = val.first),
      ),
    );
  }

  Widget _buildMenuGrid() {
    final items = _selectedCategory == 'all'
        ? _menuItems
        : _menuItems.where((i) => i.category == _selectedCategory).toList();

    if (items.isEmpty) {
      return const EmptyStateView(
        icon: Icons.coffee_outlined,
        title: 'Категория пуста',
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 200,
        childAspectRatio: 1.2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: items.length,
      itemBuilder: (_, i) =>
          MenuItemCard(item: items[i], onTap: () => _onMenuItemTap(items[i])),
    );
  }

  Widget _buildCartTile(CartItem c, int index) {
    final mods = c.modifiers.map((m) => m.name).join(', ');
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text('${c.menuItem.name} • ${c.totalPrice.toInt()} ₽'),
      subtitle: mods.isNotEmpty
          ? Text(mods, style: const TextStyle(color: Colors.white60))
          : null,
      trailing: IconButton(
        icon: const Icon(Icons.close, size: 18, color: Colors.redAccent),
        onPressed: () => setState(() => _cart.removeAt(index)),
      ),
    );
  }

  Widget _buildCartPanel() {
    final total = _cart.fold(0.0, (sum, item) => sum + item.totalPrice);

    return Container(
      color: Colors.black12,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Текущий чек',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              if (_cart.isNotEmpty)
                TextButton(
                  onPressed: () => setState(() => _cart.clear()),
                  child: const Text(
                    'Очистить',
                    style: TextStyle(color: Colors.redAccent),
                  ),
                ),
            ],
          ),
          const Divider(),
          Expanded(
            child: _cart.isEmpty
                ? const EmptyStateView(
                    icon: Icons.shopping_bag_outlined,
                    title: 'Чек пуст',
                  )
                : ListView.separated(
                    itemCount: _cart.length,
                    separatorBuilder: (_, __) => const Divider(height: 8),
                    itemBuilder: (_, i) => _buildCartTile(_cart[i], i),
                  ),
          ),
          TextField(
            controller: _commentController,
            decoration: const InputDecoration(
              hintText: 'Комментарий к заказу',
              isDense: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _cart.isEmpty || _isSubmitting ? null : _submitOrder,
            icon: const Icon(Icons.send),
            label: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Оформить • ${total.toInt()} ₽',
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderAction(OrderModel order) {
    if (order.status == 'ready') {
      return FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: PapochkaColors.statusReady,
        ),
        onPressed: () =>
            ApiService.triggerOrderAction(order.id, 'complete', 'barista'),
        icon: const Icon(Icons.done_all),
        label: const Text('Выдан клиенту'),
      );
    }
    return OutlinedButton(
      onPressed: () =>
          ApiService.triggerOrderAction(order.id, 'cancel', 'barista'),
      child: const Text('Отменить', style: TextStyle(color: Colors.redAccent)),
    );
  }

  Widget _buildOrdersStrip() {
    return SizedBox(
      height: 280,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(14, 10, 14, 4),
            child: Text(
              'Активные заказы',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: _activeOrders.isEmpty
                ? const EmptyStateView(
                    icon: Icons.check_circle_outline,
                    title: 'Заказов нет',
                  )
                : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    itemCount: _activeOrders.length,
                    itemBuilder: (_, i) => SizedBox(
                      width: 270,
                      child: OrderCard(
                        order: _activeOrders[i],
                        showPrices: true,
                        footer: _buildOrderAction(_activeOrders[i]),
                      ),
                    ),
                  ),
          ),
        ],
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
        title: const Text('Касса Бариста — Papochka'),
        actions: [
          WsConnectionDot(isConnected: _isWsConnected),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _initData),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    children: [
                      _buildCategoryBar(),
                      Expanded(child: _buildMenuGrid()),
                    ],
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(flex: 2, child: _buildCartPanel()),
              ],
            ),
          ),
          const Divider(height: 1),
          _buildOrdersStrip(),
        ],
      ),
    );
  }
}
