// references_page.dart — المراجع السريعة
// ألوان الأسلاك، منحنيات MCB، جداول الأمبيرية، درجات IP و IK،
// أرقام الطوارئ الصحيحة، ومسرد المصطلحات عربي إنجليزي.
import 'package:flutter/material.dart';
import '../../app/theme.dart';
import '../../data/content.dart';

/// صفحة المراجع السريعة.
/// [embedded] = true عندما تكون تبويباً داخل الـ Shell (بلا Scaffold
/// أو AppBar خاصين بها) — false عند فتحها كصفحة مستقلة.
class ReferencesPage extends StatefulWidget {
  const ReferencesPage({super.key, this.embedded = false});
  final bool embedded;

  @override
  State<ReferencesPage> createState() => _ReferencesPageState();
}

class _ReferencesPageState extends State<ReferencesPage> {
  Map<String, dynamic>? _refs;
  String _glossaryQuery = '';

  @override
  void initState() {
    super.initState();
    ContentService.instance.loadQuickReferences().then((data) {
      if (mounted) setState(() => _refs = data);
    });
  }

  /// مسرد المصطلحات عربي إنجليزي.
  static const List<(String, String)> glossary = <(String, String)>[
    ('قاطع', 'Circuit Breaker (MCB)'),
    ('قاطع تفاضلي', 'RCD / RCCB'),
    ('أرضي', 'Earth / Ground'),
    ('تأريض', 'Earthing'),
    ('فاز', 'Phase (Live)'),
    ('نيوترال', 'Neutral'),
    ('هبوط جهد', 'Voltage Drop'),
    ('معامل القدرة', 'Power Factor'),
    ('لوحة توزيع', 'Distribution Board'),
    ('كابل', 'Cable'),
    ('ماسورة', 'Conduit'),
    ('إنفرتر', 'Inverter'),
    ('بطارية', 'Battery'),
    ('مولد', 'Generator'),
    ('أمبير', 'Ampere'),
    ('فولت', 'Volt'),
    ('واط', 'Watt'),
    ('لومن', 'Lumen'),
    ('لوكس', 'Lux'),
  ];

  @override
  Widget build(BuildContext context) {
    final refs = _refs;
    final body = refs == null
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: <Widget>[
              const Text('أرقام الطوارئ',
                  style:
                      TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
                ...(refs['emergencyNumbers'] as List).map((e) {
                  final item = e as Map<String, dynamic>;
                  final isElectric = item['number'] == '121';
                  final isAmbulance = item['number'] == '123';
                  return Card(
                    color: isAmbulance
                        ? AppColors.dangerBg(context)
                        : isElectric
                            ? AppColors.infoBg(context)
                            : null,
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: isAmbulance
                            ? AppColors.danger
                            : AppColors.primary,
                        child: Text(
                          item['number'] as String,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13),
                        ),
                      ),
                      title: Text(item['service'] as String),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(item['when'] as String? ?? ''),
                          if (item['source'] != null)
                            Text('المصدر: ${item['source']}',
                                style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                  );
                }),
                if (refs['verification'] != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      (refs['verification'] as Map)['note'] as String? ?? '',
                      style: const TextStyle(fontSize: 12, height: 1.6),
                    ),
                  ),
                const SizedBox(height: 16),
                const Text('ألوان الأسلاك',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ...(refs['wireColors'] as List).map((e) {
                  final item = e as Map<String, dynamic>;
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Color(int.parse(
                            (item['colorHex'] as String).replaceFirst('#', '0xFF'))),
                      ),
                      title: Text(item['wire'] as String),
                      subtitle: Text(item['color'] as String),
                    ),
                  );
                }),
                const SizedBox(height: 16),
                const Text('منحنيات MCB',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ...(refs['mcbCurves'] as List).map((e) {
                  final item = e as Map<String, dynamic>;
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.amber,
                        child: Text(item['curve'] as String,
                            style: const TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.bold)),
                      ),
                      title: Text(item['use'] as String),
                    ),
                  );
                }),
                const SizedBox(height: 16),
                const Text('جدول الأمبيرية والمقاطع (استرشادي)',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      '1.5 مم² ← 16 أمبير • 2.5 مم² ← 21 أمبير • 4 مم² ← 28 أمبير • 6 مم² ← 36 أمبير • 10 مم² ← 50 أمبير • 16 مم² ← 66 أمبير • 25 مم² ← 88 أمبير • 35 مم² ← 110 أمبير',
                      style: TextStyle(height: 1.8),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('درجات IP و IK',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      'IP44: مقاوم لرذاذ الماء — IP55: مقاوم لنفث الماء — IP65: مقاوم للغبار ونفث الماء — IP67: غمر مؤقت في الماء. IK08: مقاومة صدمات 5 جول — IK10: مقاومة صدمات 20 جول.',
                      style: TextStyle(height: 1.8),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  refs['safetyNote'] as String? ?? '',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.tintedText(
                      context,
                      AppColors.danger,
                      const Color(0xFFEF9A9A),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('مسرد المصطلحات',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'ابحث في المسرد...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) =>
                      setState(() => _glossaryQuery = value),
                ),
                const SizedBox(height: 8),
                ...glossary
                    .where((g) =>
                        _glossaryQuery.isEmpty ||
                        g.$1.contains(_glossaryQuery) ||
                        g.$2
                            .toLowerCase()
                            .contains(_glossaryQuery.toLowerCase()))
                    .map((g) => Card(
                          child: ListTile(
                            title: Text(g.$1),
                            subtitle: Text(g.$2),
                          ),
                        )),
              ],
            );
    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(title: const Text('مراجع سريعة')),
      body: body,
    );
  }
}
