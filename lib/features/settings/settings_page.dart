// settings_page.dart — الإعدادات
// حجم الخط، الثيم، شكل الأرقام، نسخ احتياطي، مسح التقدم، عن التطبيق.
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';

/// صفحة الإعدادات.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: <Widget>[
        const Text('المظهر',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        SwitchListTile(
          title: const Text('الوضع الغامق'),
          subtitle: const Text('يعمل في كل الشاشات'),
          value: state.darkMode,
          onChanged: state.setDarkMode,
        ),
        ListTile(
          title: const Text('حجم الخط'),
          subtitle: Slider(
            value: state.fontScale,
            min: 0.85,
            max: 1.4,
            divisions: 11,
            label: '${(state.fontScale * 100).toInt()}%',
            onChanged: state.setFontScale,
          ),
        ),
        SwitchListTile(
          title: const Text('أرقام عربية هندية (١٢٣)'),
          subtitle: const Text('الافتراضي: أرقام لاتينية (123)'),
          value: state.arabicDigits,
          onChanged: state.setArabicDigits,
        ),
        const Divider(),
        const Text('البيانات',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ListTile(
          leading: const Icon(Icons.backup),
          title: const Text('نسخ احتياطي (تصدير التقدم)'),
          subtitle: const Text('ينسخ التقدم والعلامات كـ JSON'),
          onTap: () {
            final data = jsonEncode(<String, dynamic>{
              'completed': state.completedChapters.toList(),
              'bookmarks': state.bookmarks.toList(),
            });
            Clipboard.setData(ClipboardData(text: data));
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('تم نسخ النسخة الاحتياطية')),
            );
          },
        ),
        ListTile(
          leading: const Icon(Icons.delete_forever, color: Colors.red),
          title: const Text('مسح التقدم'),
          onTap: () async {
            final confirmed = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('مسح التقدم؟'),
                content: const Text(
                    'سيتم مسح كل الفصول المكتملة والعلامات والملاحظات ودرجات الاختبارات.'),
                actions: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text('إلغاء'),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: const Text('مسح'),
                  ),
                ],
              ),
            );
            if (confirmed == true) {
              await state.clearProgress();
            }
          },
        ),
        const Divider(),
        const Text('عن التطبيق',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const ListTile(
          leading: Icon(Icons.info),
          title: Text('كهرباء المباني: من الصفر للاحتراف'),
          subtitle: Text('الإصدار 1.1.0 • موسوعة تعليمية تعمل دون إنترنت'),
        ),
        Card(
          color: AppColors.warningBg(context),
          child: const ListTile(
            leading: Icon(Icons.warning, color: Colors.orange),
            title: Text('إخلاء مسؤولية'),
            subtitle: Text(
              'التطبيق تعليمي، والتنفيذ الفعلي مسؤولية الفني والمهندس، وأعمال الكهرباء خطر على الحياة. كل نتيجة حاسبة استرشادية، وكل سعر بتاريخه ومكتوب عليه "استرشادي".',
            ),
          ),
        ),
      ],
    );
  }
}
