class OrderItemModel {
  final int id;
  final String name;
  final int quantity;
  final List<Map<String, dynamic>> modifiers;
  final double unitPrice;

  OrderItemModel({
    required this.id,
    required this.name,
    required this.quantity,
    required this.modifiers,
    required this.unitPrice,
  });

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    return OrderItemModel(
      id: json['id'],
      name: json['name'],
      quantity: json['quantity'],
      modifiers: List<Map<String, dynamic>>.from(json['modifiers'] ?? []),
      unitPrice: double.parse(json['unit_price'].toString()),
    );
  }
}

class OrderModel {
  final int id;
  final String orderNumber;
  final String status;
  final double totalPrice;
  final String? comment;
  final List<OrderItemModel> items;

  OrderModel({
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.totalPrice,
    this.comment,
    required this.items,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    return OrderModel(
      id: json['id'],
      orderNumber: json['order_number'],
      status: json['status'],
      totalPrice: double.parse(json['total_price'].toString()),
      comment: json['comment'],
      items: (json['items'] as List? ?? [])
          .map((e) => OrderItemModel.fromJson(e))
          .toList(),
    );
  }
}
