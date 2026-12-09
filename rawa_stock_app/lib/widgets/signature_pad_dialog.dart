import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:signature/signature.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_strings.dart';

/// يفتح نافذة رسم التوقيع باللمس ويعيد صورة PNG، أو `null` عند الإلغاء.
///
/// تُستخدم في المرحلة 4 لتوقيع أمين المخزن الافتراضي، وستُستخدم لاحقًا في
/// نماذج الوارد والمنصرف (المرحلة 5) دون أي تعديل.
Future<Uint8List?> showSignaturePadDialog(
  BuildContext context, {
  String title = AppStrings.signaturePadTitle,
}) {
  return showDialog<Uint8List>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext dialogContext) => _SignaturePadDialog(title: title),
  );
}

class _SignaturePadDialog extends StatefulWidget {
  const _SignaturePadDialog({required this.title});

  final String title;

  @override
  State<_SignaturePadDialog> createState() => _SignaturePadDialogState();
}

class _SignaturePadDialogState extends State<_SignaturePadDialog> {
  late final SignatureController _controller;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _controller = SignatureController(
      penStrokeWidth: 3.0,
      exportBackgroundColor: Colors.white,
    );
  }

  @override
  void dispose() {
    // تحرير المتحكم ضروري لتفريغ موارد الرسم عند إغلاق النافذة.
    _controller.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    setState(() => _errorMessage = null);
  }

  Future<void> _save() async {
    if (_controller.isEmpty) {
      setState(
        () => _errorMessage = 'لوحة التوقيع فارغة، ارسم التوقيع أولًا.',
      );
      return;
    }
    final Uint8List? bytes = await _controller.toPngBytes();
    if (!mounted) {
      return;
    }
    if (bytes == null || bytes.isEmpty) {
      setState(() => _errorMessage = 'تعذّر تحويل التوقيع إلى صورة، حاول مرة أخرى.');
      return;
    }
    Navigator.of(context).pop<Uint8List>(bytes);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return AlertDialog(
      title: Text(widget.title),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Container(
                height: 200,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    return Signature(
                      controller: _controller,
                      width: constraints.maxWidth,
                      height: constraints.maxHeight,
                      backgroundColor: Colors.white,
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'ارسم التوقيع داخل الإطار، ثم اضغط «حفظ التوقيع».',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              if (_errorMessage != null) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  _errorMessage!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.error,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actionsOverflowButtonSpacing: 8,
      actions: <Widget>[
        TextButton(
          onPressed: _clear,
          child: const Text('مسح'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: _save,
          style: FilledButton.styleFrom(minimumSize: const Size(132, 46)),
          child: const Text('حفظ التوقيع'),
        ),
      ],
    );
  }
}
