import 'package:flutter/material.dart';

class PapochkaColors {
  static const Color coffeePrimary = Color(0xFF8D6E63);
  static const Color coffeeDark = Color(0xFF3E2723);
  static const Color surfaceCard = Color(0xFF1E1E24);

  static const Color statusNew = Color(0xFF2196F3);
  static const Color statusPreparing = Color(0xFFFF9800);
  static const Color statusReady = Color(0xFF4CAF50);
  static const Color statusCancelled = Color(0xFFE53935);

  static Color byStatus(String status) {
    switch (status) {
      case 'new':
        return statusNew;
      case 'preparing':
        return statusPreparing;
      case 'ready':
        return statusReady;
      case 'cancelled':
        return statusCancelled;
      default:
        return Colors.grey;
    }
  }

  static String labelByStatus(String status) {
    switch (status) {
      case 'new':
        return 'Новый';
      case 'preparing':
        return 'Готовится';
      case 'ready':
        return 'Готов к выдаче';
      case 'completed':
        return 'Выдан';
      case 'cancelled':
        return 'Отменён';
      default:
        return status;
    }
  }
}
