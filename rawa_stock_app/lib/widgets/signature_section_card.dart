import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_strings.dart';
import '../providers/settings_provider.dart';
import 'signature_pad_dialog.dart';

/// بطاقة التوقيعات الاختيارية داخل نماذج الوارد والمنصرف.
///
/// تعرض توقيعين (المُسلِّم والمستلم) مع معاينة PNG، وزر «رسم التوقيع»،
/// وزر «مسح»، وزر «استخدام التوقيع الافتراضي» لأمين المخزن عندما يكون
/// لديه توقيع افتراضي محفوظ في الإعدادات.
///
/// التوقيع اختياري دائمًا: عند عدم التوقيع تبقى الخانة فارغة ليُوقَّع
/// السند باليد بعد الطباعة.
class SignatureSectionCard extends StatelessWidget {
  const SignatureSectionCard({
    super.key,
    required this.delivererLabel,
    required this.receiverLabel,
    this.delivererSignature,
    this.receiverSignature,
    this.onDelivererChanged,
    this.onReceiverChanged,
    this.delivererIsKeeper = false,
    this.receiverIsKeeper = false,
  });

  /// عنوان توقيع المُسلِّم.
  final String delivererLabel;

  /// عنوان توقيع المستلم.
  final String receiverLabel;

  final Uint8List? delivererSignature;
  final Uint8List? receiverSignature;

  /// يُستدعى عند تغيير توقيع المُسلِّم (أو `null` عند المسح).
  final ValueChanged<Uint8List?>? onDelivererChanged;

  /// يُستدعى عند تغيير توقيع المستلم (أو `null` عند المسح).
  final ValueChanged<Uint8List?>? onReceiverChanged;

  /// هل المُسلِّم هو أمين المخزن؟ (يظهر زر التوقيع الافتراضي)
  final bool delivererIsKeeper;

  /// هل المستلم هو أمين المخزن؟ (يظهر زر التوقيع الافتراضي)
  final bool receiverIsKeeper;

  Future<void> _draw(
    BuildContext context, {
    required String title,
    required ValueChanged<Uint8List?>? onChanged,
  }) async {
    if (onChanged == null) {
      return;
    }
    final ValueChanged<Uint8List?> callback = onChanged;
    final Uint8List? bytes = await showSignaturePadDialog(
      context,
      title: title,
    );
    if (bytes != null && bytes.isNotEmpty) {
      callback(bytes);
    }
  }

  @override
  Widget build(BuildContext context) {
    final SettingsProvider settings = context.watch<SettingsProvider>();
    final Uint8List? defaultSignature = settings.settings.defaultKeeperSignature;
    final bool hasDefault =
        settings.hasDefaultSignature && defaultSignature != null;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(
                  Icons.draw_outlined,
                  color: AppColors.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    AppStrings.signaturesOptional,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                AppStrings.signatureOptionalNote,
                style: const TextStyle(
                  fontSize: 11.5,
                  height: 1.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: 14),
            _SignatureBox(
              id: 'deliverer',
              label: delivererLabel,
              signature: delivererSignature,
              onChanged: onDelivererChanged,
              canUseDefault: hasDefault && delivererIsKeeper,
              defaultSignature: defaultSignature,
              onDraw: () => _draw(
                context,
                title: delivererLabel,
                onChanged: onDelivererChanged,
              ),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            _SignatureBox(
              id: 'receiver',
              label: receiverLabel,
              signature: receiverSignature,
              onChanged: onReceiverChanged,
              canUseDefault: hasDefault && receiverIsKeeper,
              defaultSignature: defaultSignature,
              onDraw: () => _draw(
                context,
                title: receiverLabel,
                onChanged: onReceiverChanged,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// خانة توقيع واحدة: عنوان + معاينة + أزرار.
class _SignatureBox extends StatelessWidget {
  const _SignatureBox({
    required this.id,
    required this.label,
    required this.signature,
    required this.onChanged,
    required this.onDraw,
    required this.canUseDefault,
    required this.defaultSignature,
  });

  final String id;
  final String label;
  final Uint8List? signature;
  final ValueChanged<Uint8List?>? onChanged;
  final VoidCallback onDraw;
  final bool canUseDefault;
  final Uint8List? defaultSignature;

  @override
  Widget build(BuildContext context) {
    final bool isSigned = signature != null && signature!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          key: Key('signature-preview-$id'),
          height: 96,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSigned ? AppColors.primary : AppColors.border,
            ),
          ),
          child: isSigned
              ? Padding(
                  padding: const EdgeInsets.all(6),
                  child: Image.memory(
                    signature!,
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                  ),
                )
              : const Center(
                  child: Text(
                    AppStrings.unsignedBox,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            OutlinedButton.icon(
              key: Key('signature-draw-$id'),
              onPressed: onChanged == null ? null : onDraw,
              icon: const Icon(Icons.gesture, size: 18),
              label: const Text(AppStrings.drawSignatureAction),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
            ),
            TextButton(
              key: Key('signature-clear-$id'),
              onPressed:
                  isSigned && onChanged != null ? () => onChanged!(null) : null,
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: const Text(AppStrings.clearSignatureAction),
            ),
            if (canUseDefault && !isSigned)
              TextButton.icon(
                key: Key('signature-default-$id'),
                onPressed: () => onChanged?.call(defaultSignature),
                icon: const Icon(Icons.verified_outlined, size: 16),
                label: const Text(AppStrings.useDefaultSignature),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
