// ══ projects_page.dart — مشاريعي ══
// بيعمل إيه: قائمة المشاريع المحفوظة، وفتح مشروع يكمل عليه، وإضافة مشروع جديد من معالج التأسيس.
// أهم اللي جواه: ProjectsPage و_ProjectCard.
// تعدّل إيه فين: بيانات كارت المشروع أو ترتيب القائمة: من هنا؛ الموديل في core/projects.dart.
// بيعتمد على: projects.dart وfounding_page وapp_state.

// projects_page.dart — صفحة «مشاريعي»
// تعرض المشاريع المحفوظة من معالج التأسيس: فتح مشروع (يحمّله
// وينشّطه في المعالج) أو حذفه بعد تأكيد. القائمة تتحدث فوراً
// مع أي تغيير لأنها تستمع لحالة التطبيق (ListenableBuilder).
import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/projects.dart';
import '../founding/founding_page.dart';
import '../../app/ui.dart';
import '../../core/counts.dart';

/// صفحة قائمة المشاريع المحفوظة.
class ProjectsPage extends StatelessWidget {
  const ProjectsPage({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BrandAppBar(showBack: true, title: 'مشاريعي'),
      // ListenableBuilder: القائمة تتحدث فوراً بعد الحذف/الفتح
      // (أي notifyListeners من الحالة يعيد بناء الجسم).
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final projects = state.savedProjects;
          if (projects.isEmpty) {
            // الحالة الفاضية: رسالة + زر يفتح معالج التأسيس.
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Icon(
                      Icons.folder_copy_outlined,
                      size: 64,
                      color: AppColors.primary,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'مفيش مشاريع محفوظة لسه — احفظ مشروع من معالج التأسيس',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => FoundingPage(state: state),
                        ),
                      ),
                      icon: const Icon(Icons.foundation),
                      label: const Text('افتح معالج التأسيس'),
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: projects.length,
            itemBuilder: (context, index) {
              final project = projects[index];
              final isActive = project.id == state.activeProjectId;
              return _ProjectCard(
                state: state,
                project: project,
                isActive: isActive,
              );
            },
          );
        },
      ),
    );
  }
}

/// كارت مشروع واحد: الاسم + التفاصيل + شارة «نشط» + زرارا فتح وحذف.
class _ProjectCard extends StatelessWidget {
  const _ProjectCard({
    required this.state,
    required this.project,
    required this.isActive,
  });
  final AppState state;
  final SavedProject project;
  final bool isActive;

  /// سطر التفاصيل: النوع + الغرف + الأدوار لو أكتر من دور
  /// + آخر تعديل (التاريخ باتجاه LTR عشان ميتعكسش).
  String _detailsLine() {
    final parts = <String>[
      project.typeTitle,
      roomsPhrase(project.rooms),
    ];
    if (project.floors > 1) parts.add(floorsPhrase(project.floors));
    final d = project.lastModified;
    parts.add('آخر تعديل: ${d.day}/${d.month}/${d.year}');
    return parts.join(' · ');
  }

  void _open(BuildContext context) {
    // فتح المشروع: يحمّله وينشّطه في المعالج، وبعدين يفتح المعالج.
    if (state.openProject(project.id)) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => FoundingPage(state: state),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذّر فتح المشروع — مش موجود')),
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('احذف مشروع «${project.name}»؟'),
        content: const Text('سيُحذف المشروع نهائياً من قائمة مشاريعك.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.dangerText(dialogContext),
            ),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    state.deleteProject(project.id);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم حذف المشروع')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    project.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                // شارة «نشط» للمشروع المحمّل حالياً في المعالج.
                if (isActive)
                  const Chip(
                    label: Text('نشط'),
                    backgroundColor: AppColors.amber,
                    labelStyle: TextStyle(color: Colors.white),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 6),
            // التاريخ باتجاه LTR عشان «30/11/2026» ميتعكسش في RTL.
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                _detailsLine(),
                textAlign: TextAlign.right,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                ElevatedButton.icon(
                  onPressed: () => _open(context),
                  icon: const Icon(Icons.folder_open),
                  label: const Text('فتح'),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () => _confirmDelete(context),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('حذف'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.dangerText(context),
                    side: BorderSide(color: AppColors.dangerText(context)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
