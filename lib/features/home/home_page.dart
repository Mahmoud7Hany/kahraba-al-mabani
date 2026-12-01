// home_page.dart — الرئيسية (Dashboard)
// كارت المشروع المختار، إحصائيات، أقسام جديدة (تأسيس، تدريب، رسوم،
// نماذج 3D، محاسبة، بدء شغل)، المسار التعليمي، حاسبة سريعة، مراجع.
// تصليحات: الأيقونة مرسومة بلا خلفية (لا مربع)، والإحصائيات باتجاه
// LTR عشان «0 / 42» ما تتعكسش، و padding سفلي عشان آخر بطاقة
// ما تتقصش عند شريط التنقل.
import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/brand.dart';
import '../../core/calculators.dart';
import '../../core/founding.dart';
import '../../data/content.dart';
import '../calculators/calculators_page.dart';
import '../diagrams/diagrams_page.dart';
import '../field/field_page.dart';
import '../founding/founding_page.dart';
import '../jobs/jobs_page.dart';
import '../laws/laws_page.dart';
import '../models/models_page.dart';
import '../projects/projects_page.dart';
import '../training/training_page.dart';

/// الصفحة الرئيسية للتطبيق.
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.state,
    required this.onOpenChapter,
    required this.onTab,
  });
  final AppState state;
  final void Function(ChapterRef ref, String volumeId) onOpenChapter;
  final void Function(int index) onTab;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Volume> _volumes = <Volume>[];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    ContentService.instance.loadVolumes().then((v) {
      if (mounted) {
        setState(() {
          _volumes = v;
          _loading = false;
        });
      }
    });
  }

  void _push(Widget page) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => page),
    );
  }

  /// الحاسبات التقنية (15 حاسبة) تُفتح كصفحة مستقلة من تبويب الأدوات،
  /// لأن تبويب «الحاسب» في الشريط السفلي هو قسم المحاسبة.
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
    final completed = state.completedChapters.length;
    final totalChapters = _volumes.fold<int>(
      0,
      (sum, v) => sum + v.chapters.length,
    );
    final lastId = state.lastReadChapter;
    final project = state.projectType.isEmpty
        ? null
        : projectTypes.firstWhere(
            (p) => p.id == state.projectType,
            orElse: () => projectTypes.first,
          );
    return ListView(
      // padding سفلي كبير عشان آخر بطاقة ما تتقصش عند شريط التنقل.
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: <Widget>[
        // تنبيه لو بعض البيانات المحفوظة كانت تالفة وأُصلحت تلقائياً
        // عند التحميل (بدل شاشة بيضاء) — يختفي بزر «فهمت».
        if (state.hadLoadIssues)
          Card(
            color: AppColors.warningBg(context),
            child: ListTile(
              leading: const Icon(Icons.warning_amber, color: Colors.orange),
              title: const Text(
                'بعض البيانات المحفوظة كانت تالفة وتمت استعادتها '
                'للقيم الافتراضية.',
              ),
              subtitle: Text('القيم المتأثرة: ${state.loadIssues.join('، ')}'),
              trailing: TextButton(
                onPressed: state.dismissLoadIssues,
                child: const Text('فهمت'),
              ),
            ),
          ),
        if (state.hadLoadIssues) const SizedBox(height: 12),
        // ترحيب + اسم التطبيق (شعار مرسوم بلا خلفية مربعة)
        Row(
          children: <Widget>[
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(8),
              child: const BoltIcon(size: 40),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'كهرباء المباني',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryText(context),
                        ),
                  ),
                  Text(
                    'من الصفر للاحتراف — موسوعة تعليمية',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // كارت المشروع المختار في معالج التأسيس
        Card(
          color: AppColors.infoBg(context),
          child: ListTile(
            leading: const Icon(Icons.home_work, color: AppColors.primary),
            title: Text(
              project == null
                  ? 'مشروعك: لم تختر بعد'
                  : 'مشروعك: ${project.title} — ${state.rooms} غرف${state.floors > 1 ? ' • ${state.floors} أدوار' : ''}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              project == null
                  ? 'اختار نوع مشروعك (شقة/بيت/فيلا/محل) عشان التطبيق يظبط الحاسبات والقوائم عليه'
                  : 'الحاسبات والقوائم وحاسبة النقط مظبوطة على مشروعك',
            ),
            trailing: const Icon(Icons.arrow_back_ios, size: 16),
            // لو مفيش مشروع مختار، الكارت يفتح معالج التأسيس مباشرة
            // على خطوة اختيار النوع (بدل «مشاريعي» الفاضية)؛
            // ولو فيه مشروع يفتح «مشاريعي» زي ما كان.
            onTap: () => _push(
              project == null
                  ? FoundingPage(state: state)
                  : ProjectsPage(state: state),
            ),
          ),
        ),
        const SizedBox(height: 16),
        // كمل من حيث وقفت
        if (lastId != null)
          Card(
            color: AppColors.primary,
            child: ListTile(
              leading: const Icon(Icons.play_circle_fill,
                  color: Colors.white, size: 36),
              title: const Text('كمّل من حيث وقفت',
                  style: TextStyle(color: Colors.white)),
              subtitle: FutureBuilder<String>(
                future: ContentService.instance.chapterTitle(lastId),
                builder: (context, snap) => Text(
                  snap.data ?? lastId,
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
              trailing: const Icon(Icons.arrow_back_ios, color: Colors.white),
              onTap: () async {
                final volumes = await ContentService.instance.loadVolumes();
                for (final v in volumes) {
                  for (final c in v.chapters) {
                    if (c.id == lastId) {
                      widget.onOpenChapter(c, v.id);
                      return;
                    }
                  }
                }
              },
            ),
          ),
        if (lastId != null) const SizedBox(height: 16),
        // إحصائيات
        Row(
          children: <Widget>[
            _StatCard(
              label: 'فصول مكتملة',
              value: '$completed / $totalChapters',
              icon: Icons.check_circle,
            ),
            const SizedBox(width: 8),
            _StatCard(
              label: 'متوسط الاختبارات',
              value: '${state.averageQuizScore.toStringAsFixed(0)}%',
              icon: Icons.quiz,
            ),
            const SizedBox(width: 8),
            _StatCard(
              label: 'علامات مرجعية',
              value: '${state.bookmarks.length}',
              icon: Icons.bookmark,
            ),
          ],
        ),
        const SizedBox(height: 20),
        // الأقسام الجديدة: تأسيس، تدريب، رسوم، نماذج، محاسبة، شغل
        _SectionTitle(
          title: 'أدوات الشغل',
          onTap: () => widget.onTab(3),
        ),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.0,
          children: <Widget>[
            _FeatureCard(
              icon: Icons.foundation,
              title: 'معالج التأسيس',
              subtitle: 'خطوات كاملة من الصفر حسب مشروعك',
              onTap: () => _push(FoundingPage(state: state)),
            ),
            _FeatureCard(
              icon: Icons.folder_copy,
              title: 'مشاريعي',
              subtitle: 'مشاريعك المفتوحة — فتح وحذف وآخر تعديل',
              onTap: () => _push(ProjectsPage(state: state)),
            ),
            _FeatureCard(
              icon: Icons.play_lesson,
              title: 'بدء شغل جديد',
              subtitle: 'خطة مرتبة من الاتفاق للتسليم',
              onTap: () => _push(JobsPage(state: state)),
            ),
            _FeatureCard(
              icon: Icons.sports_esports,
              title: 'التدريب التفاعلي',
              subtitle: 'وصّل الأسلاك بنفسك خطوة بخطوة',
              onTap: () => _push(TrainingPage(state: state)),
            ),
            _FeatureCard(
              icon: Icons.account_balance_wallet,
              title: 'محاسبة الزبون',
              subtitle: 'حاسبة النقط وتكلفة الشغل والاتفاق',
              onTap: () => widget.onTab(2),
            ),
            _FeatureCard(
              icon: Icons.schema,
              title: 'رسوم توضيحية',
              subtitle: 'مخططات توصيل بألوان الأسلاك',
              onTap: () => _push(const DiagramsPage()),
            ),
            _FeatureCard(
              icon: Icons.view_in_ar,
              title: 'نماذج 3D',
              subtitle: 'لوحة وعلبة ومأخذ — دوّرها والمس أجزاءها',
              onTap: () => _push(const ModelsPage()),
            ),
            _FeatureCard(
              icon: Icons.menu_book,
              title: 'قوانين الكهرباء',
              subtitle: 'إيه وامتى وازاي — مع مثال وجرّب الحاسبة',
              onTap: () => _push(LawsPage(state: state)),
            ),
            _FeatureCard(
              icon: Icons.build_circle,
              title: 'عدة وسلامة وأعطال',
              subtitle: 'قائمة العدة والسلامة ودليل الأعطال',
              onTap: () => _push(FieldPage(state: state)),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _SectionTitle(
          title: 'المسار التعليمي',
          onTap: () => widget.onTab(1),
        ),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else
          ..._volumes.map((v) {
            final done = v.chapters
                .where((c) => state.completedChapters.contains(c.id))
                .length;
            final progress =
                v.chapters.isEmpty ? 0.0 : done / v.chapters.length;
            return _VolumeProgressTile(
              volume: v,
              progress: progress,
              done: done,
              onTap: () => widget.onTab(1),
            );
          }),
        const SizedBox(height: 20),
        _SectionTitle(
          title: 'حاسبة سريعة — قانون أوم',
          onTap: _pushCalculators,
        ),
        const _QuickOhmCard(),
        const SizedBox(height: 20),
        _SectionTitle(
          title: 'مراجع سريعة',
          onTap: () => widget.onTab(4),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.emergency, color: AppColors.danger),
            title: const Text('أرقام الطوارئ'),
            subtitle: const Text(
                '123 إسعاف • 121 طوارئ كهرباء • 122 شرطة • 180 حماية مدنية'),
            trailing: const Icon(Icons.arrow_back_ios, size: 16),
            onTap: () => widget.onTab(4),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.calculate, color: AppColors.amber),
            title: const Text('كل الحاسبات (15 حاسبة)'),
            trailing: const Icon(Icons.arrow_back_ios, size: 16),
            onTap: _pushCalculators,
          ),
        ),
      ],
    );
  }
}

/// كارت قسم جديد في شبكة أدوات الشغل.
class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(icon, color: AppColors.primaryText(context), size: 30),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  height: 1.4,
                ),
                // سطرين عشان عنوان زي «عدة وسلامة وأعطال» ما يتقصّرش
                // (كان بيتقصّر لـ «عدة وسلامة وأعط...» بسطر واحد).
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Column(
            children: <Widget>[
              Icon(icon, color: AppColors.primaryText(context)),
              const SizedBox(height: 6),
              // الأرقام باتجاه LTR عشان «0 / 42» ما تتعكسش في RTL.
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.onTap});
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(title,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold)),
        ),
        TextButton(onPressed: onTap, child: const Text('عرض الكل')),
      ],
    );
  }
}

class _VolumeProgressTile extends StatelessWidget {
  const _VolumeProgressTile({
    required this.volume,
    required this.progress,
    required this.done,
    required this.onTap,
  });
  final Volume volume;
  final double progress;
  final int done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.primary,
          child: Text('${volume.order}',
              style: const TextStyle(color: Colors.white)),
        ),
        title: Text(
          volume.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.grey.shade300,
              color: AppColors.amber,
              minHeight: 6,
              borderRadius: BorderRadius.circular(3),
            ),
            const SizedBox(height: 6),
            // «0 من 7 فصول» — صيغة عربية لا تتعكس في RTL.
            Text('$done من ${volume.chapters.length} فصول'),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}

/// حاسبة أوم سريعة في الرئيسية مع AnimatedSwitcher للنتيجة.
class _QuickOhmCard extends StatefulWidget {
  const _QuickOhmCard();
  @override
  State<_QuickOhmCard> createState() => _QuickOhmCardState();
}

class _QuickOhmCardState extends State<_QuickOhmCard> {
  final _iController = TextEditingController(text: '10');
  final _rController = TextEditingController(text: '22');
  String _result = 'V = 220 فولت • P = 2200 واط';

  @override
  void dispose() {
    _iController.dispose();
    _rController.dispose();
    super.dispose();
  }

  void _calc() {
    final i = double.tryParse(_iController.text) ?? 0;
    final r = double.tryParse(_rController.text) ?? 0;
    final v = ohmVoltage(i, r);
    final p = ohmPower(v, i);
    setState(() {
      _result =
          'V = ${v.toStringAsFixed(0)} فولت • P = ${p.toStringAsFixed(0)} واط';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _iController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'التيار (أمبير)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _rController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'المقاومة (أوم)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _calc, child: const Text('احسب')),
            const SizedBox(height: 12),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Text(
                _result,
                key: ValueKey<String>(_result),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
