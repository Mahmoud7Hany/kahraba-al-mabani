// home_page.dart — الرئيسية (تنظيم القوائم 18/12/2026)
// كانت الرئيسية بتعمل شغل شاشة تنقّل تانية: كارت ترحيب + 9 كروت «أدوات
// الشغل» + 8 مجلدات الموسوعة + حاسبة أوم سريعة + كروت مراجع = أكتر من
// 20 عنصر، ونفس البنود موجودة في التبويبات. دلوقتي الرئيسية لوحة:
// مشروعك، 3 أزرار للشغل اليومي، كمّل من حيث وقفت، تقدمك، شغلك،
// واختصارات الميدان. كل بلوك له وظيفة واحدة، ومفيش كارت بيفتح تبويب
// تاني بالتكرار — الأقسام مكانها التبويبات.
import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../core/founding.dart';
import '../../core/jobs.dart';
import '../../data/content.dart';
import '../billing/invoice_wizard_page.dart';
import '../billing/payment_sheet.dart';
import '../diagrams/diagrams_page.dart';
import '../field/field_page.dart';
import '../founding/founding_page.dart';
import '../jobs/jobs_page.dart';
import '../laws/laws_page.dart';
import '../models/models_page.dart';
import '../projects/projects_page.dart';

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

  /// يفتح الفصل اللي المستخدم وقف عنده.
  Future<void> _continueFrom(String chapterId) async {
    final volumes = await ContentService.instance.loadVolumes();
    for (final v in volumes) {
      for (final c in v.chapters) {
        if (c.id == chapterId) {
          widget.onOpenChapter(c, v.id);
          return;
        }
      }
    }
  }

  void _push(Widget page) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => page),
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
    final activeJobs = state.jobs.take(3).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: <Widget>[
        if (state.hadLoadIssues) ...<Widget>[
          AppCard(
            color: AppColors.warningBg(context),
            child: Row(
              children: <Widget>[
                const IconTile(
                  icon: Icons.warning_amber_rounded,
                  tone: TileTone.amber,
                  size: 38,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'فيه بيانات قديمة اتصلحت',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'القيم المتأثرة: ${state.loadIssues.join('، ')}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 11.5,
                          color: Ui.muted(context),
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: state.dismissLoadIssues,
                  child: const Text('فهمت'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],

        // 1) مشروعك — الإعداد اللي بيظبط كل الحاسبات عليه.
        AppCard(
          onTap: () => _push(
            project == null
                ? FoundingPage(state: state)
                : ProjectsPage(state: state),
          ),
          border: Border(
            right: BorderSide(
                color: AppColors.amber.withOpacity(0.9), width: 3),
          ),
          child: Row(
            children: <Widget>[
              const IconTile(icon: Icons.home_work, tone: TileTone.amber),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'مشروعك',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11.5,
                        color: Ui.muted(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      project == null
                          ? 'لم تختر نوع المشروع بعد'
                          : '${project.title}${state.rooms > 0 ? ' — ${state.rooms} غرف' : ''}${state.floors > 1 ? ' • ${state.floors} أدوار' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: Ui.isDark(context)
                            ? Colors.white
                            : const Color(0xFF0B1524),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      project == null
                          ? 'اختار (شقة/بيت/فيلا/محل) والحاسبات تتظبط عليه'
                          : 'الحاسبات والقوائم مظبوطة على مشروعك',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11.5,
                        height: 1.4,
                        color: Ui.muted(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const TrailingChevron(size: 14),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 2) أهم 3 حاجات في اليوم — كل واحدة بضغطة.
        Row(
          children: <Widget>[
            Expanded(
              child: _actionButton(
                context,
                label: 'فاتورة جديدة',
                icon: Icons.receipt_long,
                primary: true,
                onTap: () => _push(
                  InvoiceWizardPage(state: state, initialKind: 'points'),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _actionButton(
                context,
                label: 'تسجيل دفعة',
                icon: Icons.payments,
                onTap: () async {
                  await showRecordPaymentSheet(context, state);
                  if (mounted) setState(() {});
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _actionButton(
                context,
                label: 'حاسبة',
                icon: Icons.calculate,
                onTap: () => widget.onTab(3),
              ),
            ),
          ],
        ),

        // 3) كمّل من حيث وقفت — اسم الفصل هو العنوان (المستخدم يعرف
        // بيكمّل إيه قبل ما يدوس)، والزرار تحته.
        if (lastId != null) ...<Widget>[
          const SizedBox(height: 12),
          AppCard(
            color: Ui.isDark(context)
                ? const Color(0xFF1B2A44)
                : AppColors.primary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'كمّل من حيث وقفت',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    color: Colors.white70,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                FutureBuilder<String>(
                  future: ContentService.instance.chapterTitle(lastId),
                  builder: (context, snap) => Text(
                    snap.data ?? lastId,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _continueFrom(lastId),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Icon(Icons.play_arrow_rounded,
                                size: 18,
                                color: Ui.isDark(context)
                                    ? const Color(0xFF1B2A44)
                                    : AppColors.primary),
                            const SizedBox(width: 6),
                            Text(
                              'كمّل القراءة',
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Ui.isDark(context)
                                    ? const Color(0xFF1B2A44)
                                    : AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        // 4) تقدمك
        const SizedBox(height: 20),
        SectionHeading(
          title: 'تقدمك',
          actionLabel: 'الموسوعة',
          onAction: () => widget.onTab(1),
        ),
        const SizedBox(height: 10),
        AppCard(
          onTap: () => widget.onTab(1),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const IconTile(
                      icon: Icons.insights, tone: TileTone.blue, size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _loading
                          ? 'من الصفر للاحتراف'
                          : '$completed من $totalChapters فصل مكتمل',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: Ui.isDark(context)
                            ? Colors.white
                            : const Color(0xFF0B1524),
                      ),
                    ),
                  ),
                  Text(
                    '${totalChapters == 0 ? 0 : (completed / totalChapters * 100).round()}%',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.amber,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ThinProgress(
                value: totalChapters == 0 ? 0 : completed / totalChapters,
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  _miniStat(
                    context,
                    'متوسط الاختبارات',
                    '${state.averageQuizScore.toStringAsFixed(0)}%',
                  ),
                  const SizedBox(width: 10),
                  _miniStat(
                    context,
                    'المفضلة',
                    '${state.bookmarks.length}',
                  ),
                  const SizedBox(width: 10),
                  _miniStat(
                    context,
                    'ملاحظات',
                    '${state.freeNotes.length + state.chapterNotes.length}',
                  ),
                ],
              ),
            ],
          ),
        ),

        // 5) شغلك
        const SizedBox(height: 20),
        SectionHeading(
          title: 'شغلك',
          actionLabel: 'كل الشغل',
          onAction: () => widget.onTab(2),
        ),
        const SizedBox(height: 10),
        if (activeJobs.isEmpty)
          AppCard(
            onTap: () => _push(JobsPage(state: state)),
            child: Row(
              children: <Widget>[
                const IconTile(
                    icon: Icons.play_lesson, tone: TileTone.green, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'مفيش شغل مسجّل',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: Ui.isDark(context)
                              ? Colors.white
                              : const Color(0xFF0B1524),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'ابدأ شغل جديد — خطة مرتبة من الاتفاق للتسليم',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 11.5,
                          color: Ui.muted(context),
                        ),
                      ),
                    ],
                  ),
                ),
                const TrailingChevron(size: 14),
              ],
            ),
          )
        else
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: Column(
              children: <Widget>[
                for (var i = 0; i < activeJobs.length; i++)
                  _jobRow(context, activeJobs[i],
                      divider: i != activeJobs.length - 1),
              ],
            ),
          ),

        // 6) اختصارات الميدان — اللي بيتستخدم وانت واقف على الشغل.
        const SizedBox(height: 20),
        const SectionHeading(title: 'اختصارات الميدان'),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            Expanded(
              child: _fieldTile(
                context,
                icon: Icons.build_circle,
                label: 'عدة وأعطال',
                onTap: () => _push(FieldPage(state: state)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _fieldTile(
                context,
                icon: Icons.schema,
                label: 'رسوم',
                onTap: () => _push(const DiagramsPage()),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _fieldTile(
                context,
                icon: Icons.view_in_ar,
                label: 'نماذج 3D',
                onTap: () => _push(const ModelsPage()),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _fieldTile(
                context,
                icon: Icons.emergency,
                label: 'طوارئ',
                onTap: () => widget.onTab(4),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        AppCard(
          onTap: () => _push(LawsPage(state: state)),
          child: Row(
            children: <Widget>[
              const IconTile(
                  icon: Icons.menu_book, tone: TileTone.amber, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'قوانين الكهرباء بشرح بسيط',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: Ui.isDark(context)
                        ? Colors.white
                        : const Color(0xFF0B1524),
                  ),
                ),
              ),
              const TrailingChevron(size: 14),
            ],
          ),
        ),
      ],
    );
  }

  Widget _actionButton(
    BuildContext context, {
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    bool primary = false,
  }) {
    final dark = Ui.isDark(context);
    final bg = primary
        ? (dark ? const Color(0xFF2C6BE0) : AppColors.primary)
        : Ui.surface(context);
    final fg = primary
        ? Colors.white
        : (dark ? Colors.white : const Color(0xFF0B1524));
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          height: 92,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(icon,
                  size: 24,
                  color: primary ? Colors.white : AppColors.primaryText(context)),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniStat(BuildContext context, String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Ui.soft(context),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 10.5,
                color: Ui.muted(context),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: Ui.isDark(context)
                    ? Colors.white
                    : const Color(0xFF0B1524),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _jobRow(BuildContext context, JobPlan job,
      {required bool divider}) {
    final dark = Ui.isDark(context);
    final done = job.stageDone.where((e) => e).length;
    final total = job.stageDone.length;
    final pct = job.percent;
    return Column(
      children: <Widget>[
        InkWell(
          onTap: () => _push(JobsPage(state: widget.state)),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: <Widget>[
                const IconTile(
                    icon: Icons.work_outline, tone: TileTone.blue, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              job.customerName.isEmpty
                                  ? 'شغلانة بدون اسم'
                                  : job.customerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: dark
                                    ? Colors.white
                                    : const Color(0xFF0B1524),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            job.remaining == null
                                ? 'الحساب مش محدد'
                                : 'متبقي ${job.remainingText}',
                            maxLines: 1,
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: job.remaining == null
                                  ? Ui.muted(context)
                                  : (dark
                                      ? const Color(0xFFFFC44D)
                                      : const Color(0xFFB07A00)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        total == 0
                            ? job.typeTitle
                            : '${job.typeTitle} · خلّص $done من $total '
                                '${total == 1 ? 'مرحلة' : 'مراحل'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 11.5,
                          color: Ui.muted(context),
                        ),
                      ),
                      const SizedBox(height: 7),
                      Row(
                        children: <Widget>[
                          Expanded(child: ThinProgress(value: job.progress)),
                          const SizedBox(width: 8),
                          Text(
                            '$pct%',
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Ui.muted(context),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 2),
                const TrailingChevron(size: 13),
              ],
            ),
          ),
        ),
        if (divider) Divider(height: 1, color: Ui.line(context)),
      ],
    );
  }

  Widget _fieldTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Ui.surface(context),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          height: 82,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(icon, size: 22, color: AppColors.primaryText(context)),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: Ui.isDark(context)
                      ? Colors.white
                      : const Color(0xFF0B1524),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
