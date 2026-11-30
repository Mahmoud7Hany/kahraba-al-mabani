// tools_page.dart — أدواتي
// المفضلة (العلامات المرجعية)، والملاحظات، وتقدمي، والمشاريع (BOQ)،
// وأقسام الشغل الجديدة: شغلي، محاسبة الزبون، عدة وسلامة.
import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../data/content.dart';
import '../billing/billing_page.dart';
import '../calculators/calculators_page.dart';
import '../field/field_page.dart';
import '../jobs/jobs_page.dart';

/// صفحة "أدواتي": العلامات والملاحظات والتقدم والمشاريع.
class ToolsPage extends StatefulWidget {
  const ToolsPage({
    super.key,
    required this.state,
    required this.onOpenChapter,
  });
  final AppState state;
  final void Function(ChapterRef ref, String volumeId) onOpenChapter;

  @override
  State<ToolsPage> createState() => _ToolsPageState();
}

class _ToolsPageState extends State<ToolsPage> {
  List<Volume> _volumes = <Volume>[];

  @override
  void initState() {
    super.initState();
    ContentService.instance.loadVolumes().then((v) {
      if (mounted) setState(() => _volumes = v);
    });
  }

  ChapterRef? _findChapter(String id) {
    for (final v in _volumes) {
      for (final c in v.chapters) {
        if (c.id == id) return c;
      }
    }
    return null;
  }

  String _volumeOf(String id) {
    for (final v in _volumes) {
      if (v.chapters.any((c) => c.id == id)) return v.id;
    }
    return '';
  }

  void _pushCalculators() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('الحاسبات')),
          body: CalculatorsPage(state: widget.state),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final total = _volumes.fold<int>(0, (s, v) => s + v.chapters.length);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: <Widget>[
        const Text('الحاسبات التقنية',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.calculate, color: AppColors.primary),
            title: const Text('الحاسبات (15 حاسبة)'),
            subtitle: const Text(
                'أحمال، أسلاك، قواطع، تأريض، إنارة، ومقايسة — مع شرح كل قانون'),
            trailing: const Icon(Icons.arrow_back_ios, size: 16),
            onTap: _pushCalculators,
          ),
        ),
        const SizedBox(height: 16),
        const Text('شغلي',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.play_lesson, color: AppColors.primary),
            title: const Text('بدء شغل جديد'),
            subtitle: Text(
              state.jobs.isEmpty
                  ? 'خطة مرتبة من الاتفاق لحد التسليم'
                  : '${state.jobs.length} شغلانة محفوظة',
            ),
            trailing: const Icon(Icons.arrow_back_ios, size: 16),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => JobsPage(state: state),
              ),
            ),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.account_balance_wallet,
                color: AppColors.primary),
            title: const Text('محاسبة الزبون'),
            subtitle: const Text('حاسبة النقط وتكلفة الشغل والاتفاق'),
            trailing: const Icon(Icons.arrow_back_ios, size: 16),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => BillingPage(state: state),
              ),
            ),
          ),
        ),
        Card(
          child: ListTile(
            leading:
                const Icon(Icons.build_circle, color: AppColors.primary),
            title: const Text('عدة وسلامة وأعطال'),
            subtitle: const Text('قائمة العدة والسلامة ودليل الأعطال'),
            trailing: const Icon(Icons.arrow_back_ios, size: 16),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => FieldPage(state: state),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text('تقدّمي',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      '${state.completedChapters.length} من $total فصل مكتمل',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text('${state.averageQuizScore.toStringAsFixed(0)}% متوسط الاختبارات'),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: total == 0
                      ? 0
                      : state.completedChapters.length / total,
                  color: AppColors.amber,
                  backgroundColor: Colors.grey.shade300,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text('المفضلة (العلامات المرجعية)',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (state.bookmarks.isEmpty)
          const Card(
            child: ListTile(
              leading: Icon(Icons.bookmark_border),
              title: Text('لا توجد علامات بعد — احفظ أي فصل من القارئ'),
            ),
          )
        else
          ...state.bookmarks.map((id) {
            final ref = _findChapter(id);
            if (ref == null) return const SizedBox.shrink();
            return Card(
              child: ListTile(
                leading: const Icon(Icons.bookmark, color: AppColors.amber),
                title: Text(ref.title),
                trailing: const Icon(Icons.arrow_back_ios, size: 16),
                onTap: () => widget.onOpenChapter(ref, _volumeOf(id)),
              ),
            );
          }),
        const SizedBox(height: 16),
        const Text('ملاحظاتي',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (state.bookmarks.isEmpty && state.completedChapters.isEmpty)
          const Card(
            child: ListTile(
              leading: Icon(Icons.note),
              title: Text('لا توجد ملاحظات بعد — أضف ملاحظة من أي فصل'),
            ),
          ),
        const SizedBox(height: 16),
        const Text('المشاريع (BOQ)',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.business_center, color: AppColors.primary),
            title: const Text('مقايسة سريعة'),
            subtitle: const Text(
                'حاسبة المقايسة (BOQ) من قسم الحاسبات التقنية بالأعلى: الكميات والتكلفة التقديرية لمشروعك'),
            trailing: const Icon(Icons.arrow_back_ios, size: 16),
            onTap: _pushCalculators,
          ),
        ),
      ],
    );
  }
}
