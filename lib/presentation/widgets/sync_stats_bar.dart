import 'package:flutter/material.dart';

/// شريط إحصاءات المزامنة: الإجمالي والمُزامَن والمعلّق، مع زر مزامنة
/// يدوي يظهر مؤشر تقدّم أثناء العمل.
///
/// يستقبل القيم جاهزة ولا يحمل أي منطق أعمال.
class SyncStatsBar extends StatelessWidget {
  const SyncStatsBar({
    required this.total,
    required this.syncedCount,
    required this.pendingCount,
    required this.isSyncing,
    required this.onSync,
    super.key,
  });

  final int total;
  final int syncedCount;
  final int pendingCount;
  final bool isSyncing;
  final VoidCallback onSync;

  static const Color _syncedColor = Color(0xFF15803D);
  static const Color _pendingColor = Color(0xFFB45309);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: <Widget>[
            Text(
              'الإجمالي: $total',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 12),
            _Count(label: 'مُزامَن', count: syncedCount, color: _syncedColor),
            const SizedBox(width: 8),
            _Count(label: 'معلّق', count: pendingCount, color: _pendingColor),
            const Spacer(),
            if (isSyncing)
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              IconButton(
                onPressed: onSync,
                icon: const Icon(Icons.sync),
                tooltip: 'مزامنة الآن',
              ),
          ],
        ),
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$label: $count',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
