import 'package:flutter/material.dart';

class OrderCommentBox extends StatelessWidget {
  final String? comment;

  const OrderCommentBox({super.key, required this.comment});

  @override
  Widget build(BuildContext context) {
    if (comment == null || comment!.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8, bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.14),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.chat_bubble_outline,
            size: 16,
            color: Colors.amberAccent,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              comment!,
              style: const TextStyle(color: Colors.amberAccent, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
