import 'package:flutter/material.dart';

import '../models/order_models.dart';
import '../theme/app_theme.dart';
import 'status_badge.dart';
import 'order_comment_box.dart';
import 'order_items_list.dart';

class OrderCard extends StatelessWidget {
  final OrderModel order;
  final bool showPrices;
  final Widget? footer;

  const OrderCard({
    super.key,
    required this.order,
    this.showPrices = false,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = PapochkaColors.byStatus(order.status);

    return Card(
      color: PapochkaColors.surfaceCard,
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: borderColor.withValues(alpha: 0.7), width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  order.orderNumber,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                StatusBadge(status: order.status),
              ],
            ),
            OrderCommentBox(comment: order.comment),
            const Divider(height: 18, color: Colors.white12),
            Expanded(
              child: SingleChildScrollView(
                child: OrderItemsList(
                  items: order.items,
                  showPrices: showPrices,
                ),
              ),
            ),
            if (showPrices) ...[
              const Divider(height: 16, color: Colors.white12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Итого:', style: TextStyle(color: Colors.white70)),
                  Text(
                    '${order.totalPrice.toInt()} ₽',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.amberAccent,
                    ),
                  ),
                ],
              ),
            ],
            if (footer != null) ...[const SizedBox(height: 12), footer!],
          ],
        ),
      ),
    );
  }
}
