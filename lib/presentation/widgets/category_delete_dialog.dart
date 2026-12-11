import 'package:flutter/material.dart';

import '../../data/repositories/category_offline_repository.dart';
import '../../domain/models/category_record.dart';

/// نافذة الحذف المزدوجة.
///
/// تعرض خيارين: «حذف من الهاتف فقط» يزيل النسخة المحلية ويُبقي القسم على
/// الخادم (قد يظهر مجدداً بعد المزامنة القادمة)، و«حذف نهائي» يوسم السجل
/// pendingDelete ليُحذف من الخادم عند المزامنة. القسم الذي لم يصل الخادم
/// بعد يُحذف محلياً مباشرة بخيار واحد. تعيد [DeleteScope]، أو null عند
/// الإلغاء.
class CategoryDeleteDialog extends StatelessWidget {
  const CategoryDeleteDialog({required this.record, super.key});

  final CategoryRecord record;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final neverSynced = record.remoteId == null;

    return AlertDialog(
      title: const Text('حذف القسم'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('كيف تريد حذف "${record.name}"؟'),
          const SizedBox(height: 12),
          if (neverSynced)
            Text(
              'هذا القسم لم يُرسل إلى الخادم بعد، فسيُحذف من الجهاز مباشرة '
              'دون أي طلب شبكة.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          else ...<Widget>[
            _Explanation(
              text:
                  '«حذف من الهاتف فقط» يزيل النسخة المحلية ويُبقي القسم على '
                  'الخادم، فقد يظهر مجدداً بعد المزامنة القادمة.',
            ),
            const SizedBox(height: 6),
            _Explanation(
              text:
                  '«حذف نهائي» يوسم القسم للحذف من الخادم عند المزامنة '
                  'القادمة.',
            ),
          ],
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop<DeleteScope>(),
          child: const Text('إلغاء'),
        ),
        if (!neverSynced)
          OutlinedButton(
            onPressed: () =>
                Navigator.of(context).pop<DeleteScope>(DeleteScope.localOnly),
            child: const Text('حذف من الهاتف فقط'),
          ),
        FilledButton(
          onPressed: () =>
              Navigator.of(context).pop<DeleteScope>(DeleteScope.permanent),
          child: Text(neverSynced ? 'حذف' : 'حذف نهائي'),
        ),
      ],
    );
  }
}

class _Explanation extends StatelessWidget {
  const _Explanation({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}
