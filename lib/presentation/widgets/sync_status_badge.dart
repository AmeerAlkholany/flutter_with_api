import 'package:flutter/material.dart';

import '../../domain/models/sync_status.dart';

/// شعار حالة المزامنة لكل قسم، بالتخصيص المتّفق عليه:
/// أخضر = مُزامَن، أصفر = إنشاء/تعديل معلّق، أزرق = حذف معلّق.
class SyncStatusBadge extends StatelessWidget {
  const SyncStatusBadge({required this.status, super.key});

  final SyncStatus status;

  static const Color _syncedColor = Color(0xFF15803D);
  static const Color _pendingColor = Color(0xFFB45309);
  static const Color _deleteColor = Color(0xFF1D4ED8);

  Color get _color {
    switch (status) {
      case SyncStatus.synced:
        return _syncedColor;
      case SyncStatus.pendingCreate:
      case SyncStatus.pendingUpdate:
        return _pendingColor;
      case SyncStatus.pendingDelete:
        return _deleteColor;
    }
  }

  String get _label {
    switch (status) {
      case SyncStatus.synced:
        return 'مُزامَن';
      case SyncStatus.pendingCreate:
        return 'جديد معلّق';
      case SyncStatus.pendingUpdate:
        return 'تعديل معلّق';
      case SyncStatus.pendingDelete:
        return 'حذف معلّق';
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            _label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
