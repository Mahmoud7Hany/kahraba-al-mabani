// ══ field_page.dart — الميدان ══
// بيعمل إيه: أدوات الشغل السريعة في الموقع: العدة، السلامة، جدول المقاسات، دليل الأعطال، والصيانة.
// أهم اللي جواه: FieldPage.
// تعدّل إيه فين: ترتيب الأقسام أو شكل الكروت: من هنا؛ البيانات نفسها في core/field_kit.dart.
// بيعتمد على: core/field_kit.dart وapp_state.

// field_page.dart — عدة الشغل والسلامة والأعطال
// قائمة عدة الشغل الأساسية، وقائمة سلامة قبل بدء أي شغلانة
// (تتحفظ حالتها)، وجدول مقاسات الأسلاك والقواطع السريع،
// ودليل أعطال شائعة وحلها خطوة بخطوة، وتذكير بصيانة دورية،
// وملاحظاتي للرجوع السريع.
import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/field_kit.dart';
import '../../app/ui.dart';

/// صفحة عدة الشغل والسلامة والأعطال.
class FieldPage extends StatelessWidget {
  const FieldPage({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final safety = state.checklistState('safety-prejob', safetyChecklist.length);
    final safetyDone = safety.where((e) => e).length;
    return Scaffold(
      appBar: const BrandAppBar(showBack: true, title: 'عدة وسلامة وأعطال'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: <Widget>[
          // قائمة سلامة قبل بدء أي شغلانة
          Card(
            color: AppColors.dangerBg(context),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const Icon(Icons.health_and_safety,
                          color: AppColors.danger),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'قائمة سلامة قبل بدء أي شغلانة',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      // «5 من 8» — صيغة عربية لا تتعكس.
                      Text('$safetyDone من ${safetyChecklist.length}'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: safetyChecklist.isEmpty
                        ? 0
                        : safetyDone / safetyChecklist.length,
                    color: AppColors.danger,
                    backgroundColor: AppColors.adaptive(context,
                        Colors.grey.shade300, const Color(0xFF3A3A3A)),
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 8),
                  ...safetyChecklist.asMap().entries.map((entry) {
                    final index = entry.key;
                    final item = entry.value;
                    return CheckboxListTile(
                      value: safety[index],
                      onChanged: (value) => state.setChecklistItem(
                        'safety-prejob',
                        index,
                        value ?? false,
                      ),
                      title: Text(item),
                      controlAffinity: ListTileControlAffinity.leading,
                      dense: true,
                    );
                  }),
                  TextButton.icon(
                    onPressed: () => state.resetChecklist('safety-prejob'),
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('إعادة تعيين القائمة'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // قائمة العدة
          const Text(
            'قائمة عدة الشغل الأساسية',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...toolGroups.map((group) => Card(
                child: ExpansionTile(
                  leading: const Icon(Icons.build, color: AppColors.primary),
                  title: Text(
                    group.title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  children: group.items
                      .map((item) => ListTile(
                            leading: const Icon(Icons.check,
                                color: AppColors.success, size: 18),
                            title: Text(item),
                            dense: true,
                          ))
                      .toList(),
                ),
              )),
          const SizedBox(height: 16),
          // جدول المقاسات السريع
          const Text(
            'جدول مقاسات الأسلاك والقواطع السريع (استرشادي)',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Card(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                border: TableBorder.all(
                  color: Theme.of(context).dividerColor,
                ),
                columns: const <DataColumn>[
                  DataColumn(
                    label: Text('المقطع',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  DataColumn(
                    label: Text('التيار',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  DataColumn(
                    label: Text('القاطع',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  DataColumn(
                    label: Text('الاستخدام',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
                rows: wireQuickTable
                    .map((row) => DataRow(
                          cells: <DataCell>[
                            DataCell(Text(row.section)),
                            DataCell(Text(row.amps)),
                            DataCell(Text(row.breaker)),
                            DataCell(Text(row.use)),
                          ],
                        ))
                    .toList(),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // دليل الأعطال
          const Text(
            'دليل الأعطال الشائعة وحلها',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...faultGuides.map((guide) => Card(
                child: ExpansionTile(
                  leading: const Icon(Icons.bug_report,
                      color: AppColors.warning),
                  title: Text(
                    guide.title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(guide.symptom),
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: guide.steps.asMap().entries.map((entry) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text(
                              '${entry.key + 1}. ${entry.value}',
                              style: const TextStyle(height: 1.5),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              )),
          const SizedBox(height: 16),
          // تذكيرات الصيانة الدورية
          const Text(
            'تذكير بصيانة دورية',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...maintenanceReminders.map((rem) {
            final doneDate = state.maintenanceDoneDate(rem.id);
            // تذكير قياس التأريض يتبهت ويتعطّل لما المستخدم مختار
            // من غير أرضي (بدل ما يتمسح) — باقي التذكيرات طبيعية.
            final isEarthReminder =
                !state.withEarthing && rem.id == 'earth-check';
            return Opacity(
              opacity: isEarthReminder ? 0.45 : 1.0,
              child: Card(
                child: ListTile(
                  leading: const Icon(Icons.event_repeat,
                      color: AppColors.primary),
                  title: Text(rem.title),
                  subtitle: Text(
                    '${rem.desc}\nكل ${rem.intervalMonths} ${rem.intervalMonths == 1 ? 'شهر' : 'أشهر'}${doneDate == null ? '' : ' · آخر مرة: $doneDate'}${isEarthReminder ? '\nمش منفّذ — الخطة من غير تأريض' : ''}',
                  ),
                  isThreeLine: true,
                  trailing: OutlinedButton(
                    onPressed: isEarthReminder
                        ? null
                        : () {
                            state.markMaintenanceDone(rem.id);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('تم تسجيل الصيانة اليوم'),
                              ),
                            );
                          },
                    child: const Text('تم'),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
