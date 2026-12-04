import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/category_model.dart';

/// القيم التي يعيدها نموذج القسم بعد الحفظ.
class CategoryFormResult {
  const CategoryFormResult({required this.name, this.description});

  final String name;
  final String? description;
}

/// نافذة إضافة/تعديل قسم.
class CategoryFormDialog extends StatefulWidget {
  const CategoryFormDialog({this.category, super.key});

  /// عند تمريره تكون النافذة في وضع التعديل.
  final CategoryModel? category;

  @override
  State<CategoryFormDialog> createState() => _CategoryFormDialogState();
}

class _CategoryFormDialogState extends State<CategoryFormDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController = TextEditingController(
    text: widget.category?.name ?? '',
  );
  late final TextEditingController _descriptionController =
      TextEditingController(text: widget.category?.description ?? '');

  bool get _isEditing => widget.category != null;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final description = _descriptionController.text.trim();
    Get.back<CategoryFormResult>(
      result: CategoryFormResult(
        name: _nameController.text.trim(),
        description: description.isEmpty ? null : description,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? 'تعديل القسم' : 'قسم جديد'),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TextFormField(
                  controller: _nameController,
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                  validator: (String? value) {
                    final name = value?.trim() ?? '';
                    if (name.isEmpty) {
                      return 'اسم القسم مطلوب';
                    }
                    if (name.length > 100) {
                      return 'الاسم طويل جداً';
                    }
                    return null;
                  },
                  decoration: const InputDecoration(
                    labelText: 'اسم القسم',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'الوصف (اختياري)',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Get.back<CategoryFormResult>(),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(_isEditing ? 'حفظ' : 'إضافة'),
        ),
      ],
    );
  }
}
