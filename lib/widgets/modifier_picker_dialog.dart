import 'package:flutter/material.dart';

import '../models/menu_models.dart';
import '../theme/app_theme.dart';

class ModifierPickerDialog extends StatefulWidget {
  final MenuItemModel item;
  final List<ModifierModel> allModifiers;

  const ModifierPickerDialog({
    super.key,
    required this.item,
    required this.allModifiers,
  });

  static Future<List<ModifierModel>?> show(
    BuildContext context, {
    required MenuItemModel item,
    required List<ModifierModel> modifiers,
  }) {
    return showDialog<List<ModifierModel>>(
      context: context,
      builder: (_) => ModifierPickerDialog(item: item, allModifiers: modifiers),
    );
  }

  @override
  State<ModifierPickerDialog> createState() => _ModifierPickerDialogState();
}

class _ModifierPickerDialogState extends State<ModifierPickerDialog> {
  final Set<int> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    for (final mod in widget.allModifiers) {
      if (mod.extraPrice == 0 &&
          (mod.modType == 'size' || mod.modType == 'milk')) {
        _selectedIds.add(mod.id);
      }
    }
  }

  void _toggleModifier(ModifierModel mod) {
    setState(() {
      if (mod.modType == 'size' || mod.modType == 'milk') {
        _selectedIds.removeWhere((id) {
          final existing = widget.allModifiers.firstWhere((m) => m.id == id);
          return existing.modType == mod.modType;
        });
        _selectedIds.add(mod.id);
      } else {
        if (_selectedIds.contains(mod.id)) {
          _selectedIds.remove(mod.id);
        } else {
          _selectedIds.add(mod.id);
        }
      }
    });
  }

  double get _currentTotal {
    final extras = widget.allModifiers
        .where((m) => _selectedIds.contains(m.id))
        .fold(0.0, (sum, m) => sum + m.extraPrice);
    return widget.item.basePrice + extras;
  }

  Widget _buildGroup(String title, String modType) {
    final group = widget.allModifiers
        .where((m) => m.modType == modType)
        .toList();
    if (group.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.amberAccent,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: group.map((mod) {
              final selected = _selectedIds.contains(mod.id);
              final priceStr = mod.extraPrice > 0
                  ? ' (+${mod.extraPrice.toInt()} ₽)'
                  : '';
              return FilterChip(
                label: Text('${mod.name}$priceStr'),
                selected: selected,
                selectedColor: PapochkaColors.coffeePrimary.withValues(
                  alpha: 0.4,
                ),
                onSelected: (_) => _toggleModifier(mod),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: PapochkaColors.surfaceCard,
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(widget.item.name)),
          Text(
            'база ${widget.item.basePrice.toInt()} ₽',
            style: const TextStyle(fontSize: 13, color: Colors.white54),
          ),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildGroup('Объём стакана', 'size'),
              _buildGroup('Молоко', 'milk'),
              _buildGroup('Сиропы', 'syrup'),
              _buildGroup('Дополнительно', 'extra'),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: () {
            final chosen = widget.allModifiers
                .where((m) => _selectedIds.contains(m.id))
                .toList();
            Navigator.pop(context, chosen);
          },
          child: Text('Добавить • ${_currentTotal.toInt()} ₽'),
        ),
      ],
    );
  }
}
