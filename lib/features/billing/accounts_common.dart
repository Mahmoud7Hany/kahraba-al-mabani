// ══ accounts_common.dart — حوارات الحسابات المشتركة ══
// بيعمل إيه: حوارات التأكيد: تأكيد بسيط، وتأكيد حذف بكتابة كلمة «حذف» حرفياً للحاجات اللي بتمسح بيانات.
// أهم اللي جواه: confirmSimple وconfirmDeleteWithTyping و_TypeDeleteDialog.
// تعدّل إيه فين: أي نص تأكيد أو شرط حذف في قسم الحسابات: من هنا، عشان يفضل واحد في كل الشاشات.
// بيعتمد على: app/theme.dart — وبيستخدمه accounts_page وclient_detail_page وmaterials_page وinvoices_page.

// accounts_common.dart — حوارات مشتركة لقسم الحسابات.
// قاعدة الحفظ الدائم: أي حذف بتأكيدين، وحذف العميل (يمسح
// شغلاناته ودفعاته) يتطلب كتابة كلمة «حذف» حرفياً.
import 'package:flutter/material.dart';
import '../../app/theme.dart';

/// تأكيد بسيط (إلغاء / تأكيد).
Future<bool> confirmSimple(
  BuildContext context,
  String title,
  String message, {
  String confirmLabel = 'تأكيد',
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('إلغاء'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return confirmed == true;
}

/// تأكيد حذف بخطوتين: حوار تأكيد أول، ثم حوار ثانٍ يتطلب كتابة
/// كلمة «حذف» حرفياً لتفعيل زر الحذف. يرجع true فقط بعد الخطوتين.
Future<bool> confirmDeleteWithTyping(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  final first = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('إلغاء'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.danger,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('متابعة الحذف'),
        ),
      ],
    ),
  );
  if (first != true) return false;
  if (!context.mounted) return false;
  final typed = await showDialog<bool>(
    context: context,
    builder: (context) => const _TypeDeleteDialog(),
  );
  return typed == true;
}

class _TypeDeleteDialog extends StatefulWidget {
  const _TypeDeleteDialog();

  @override
  State<_TypeDeleteDialog> createState() => _TypeDeleteDialogState();
}

class _TypeDeleteDialogState extends State<_TypeDeleteDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('تأكيد أخير — اكتب «حذف»'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'اكتب كلمة «حذف» في الخانة لتأكيد الحذف. '
            'العنصر المحذوف ينتقل لأرشيف المحذوفات 30 يوماً '
            'ويمكن استعادته من هناك.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            decoration: const InputDecoration(
              labelText: 'اكتب: حذف',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('إلغاء'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.danger,
            foregroundColor: Colors.white,
          ),
          onPressed: _controller.text.trim() == 'حذف'
              ? () => Navigator.of(context).pop(true)
              : null,
          child: const Text('حذف نهائي من القائمة'),
        ),
      ],
    );
  }
}
