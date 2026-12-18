// ══ ui.dart — مكوّنات الواجهة المشتركة ══
// بيعمل إيه: كل الكتل اللي بتتكرر في الشاشات: البطاقات، عناوين الأقسام، مربعات الأيقونات، الأزرار، البحث، التبويبات، الشريط العلوي، وشريط التقدم.
// أهم اللي جواه: Ui (مساعدات ألوان) وAppCard وScreenHeading وSectionHeading وIconTile وPrimaryButton وSearchBox وPillTabs وFilterPill وBrandAppBar وAppBarRoundButton وTrailingChevron وTermHint وContinueCard وThinProgress وaskPruneOrphans.
// تعدّل إيه فين: لو عايز تغيّر شكل حاجة في كل الشاشات مرة واحدة (حواف البطاقة، ارتفاع الزرار، شكل «كمّل من حيث وقفت»): عدّل المكوّن هنا، مش نسخة منه في كل صفحة.
// بيعتمد على: theme.dart وcore/brand.dart (اللوجو) وcore/backup.dart، وبتستخدمه كل صفحات features.

// ui.dart — مكوّنات الواجهة المشتركة للتصميم الجديد (18/12/2026)
// التصميم المعتمد: بطاقات بحواف 18–20، أيقونات في مربعات ملوّنة
// ناعمة، عناوين أقسام صغيرة، أزرار أساسية 52px، وحقول بحث بحواف 16.
// كل المكوّنات هنا تعمل في الفاتح والليلي، ولا تحذف أي عنصر موجود.
import 'package:flutter/material.dart';
import 'theme.dart';
import '../core/backup.dart';
import '../core/brand.dart';
import '../core/counts.dart';

/// مساعدات ألوان التصميم (فاتح/ليلي) في مكان واحد.
class Ui {
  static bool isDark(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark;

  /// سطح البطاقة.
  static Color surface(BuildContext c) =>
      isDark(c) ? const Color(0xFF161B22) : Colors.white;

  /// خلفية الشريط العلوي في الوضع الليلي.
  static const Color darkBar = Color(0xFF0F1319);

  /// نص ثانوي.
  static Color muted(BuildContext c) =>
      isDark(c) ? const Color(0xFF9AA4B2) : const Color(0xFF6B7280);

  /// خط فاصل رقيق.
  static Color line(BuildContext c) =>
      isDark(c) ? const Color(0xFF232A33) : const Color(0xFFE8EDF4);

  /// خلفية ناعمة (حاوية الفلاتر والحقول).
  static Color soft(BuildContext c) =>
      isDark(c) ? const Color(0xFF1E242C) : const Color(0xFFEFF2F7);

  /// ظل البطاقة في الفاتح.
  static List<BoxShadow> shadow(BuildContext c) => isDark(c)
      ? const <BoxShadow>[]
      : <BoxShadow>[
          BoxShadow(
            color: const Color(0xFF0D47A1).withOpacity(0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ];
}

/// بطاقة التصميم الجديد: حافة 20، حشو 16، ظل ناعم.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.onTap,
    this.border,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final VoidCallback? onTap;
  final BoxBorder? border;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(20);
    final body = Container(
      decoration: BoxDecoration(
        color: color ?? Ui.surface(context),
        borderRadius: radius,
        border: border,
        boxShadow: Ui.shadow(context),
      ),
      padding: padding,
      child: child,
    );
    if (onTap == null) return body;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: body,
      ),
    );
  }
}

/// عنوان شاشة داخل المحتوى: عنوان كبير + سطر وصف.
class ScreenHeading extends StatelessWidget {
  const ScreenHeading({super.key, required this.title, this.subtitle});
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 26,
            fontWeight: FontWeight.w800,
            height: 1.2,
            color: Ui.isDark(context)
                ? Colors.white
                : const Color(0xFF0B1524),
          ),
        ),
        if (subtitle != null) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 13,
              color: Ui.muted(context),
            ),
          ),
        ],
      ],
    );
  }
}

/// عنوان قسم صغير + إجراء نصي اختياري («عرض الكل»).
class SectionHeading extends StatelessWidget {
  const SectionHeading({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Ui.isDark(context)
                  ? Colors.white
                  : const Color(0xFF0B1524),
            ),
          ),
        ),
        if (actionLabel != null && onAction != null)
          GestureDetector(
            onTap: onAction,
            child: Text(
              actionLabel!,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryText(context),
              ),
            ),
          ),
      ],
    );
  }
}

/// لون الأيقونة داخل المربع الملوّن.
enum TileTone { blue, amber, green, red }

/// مربع أيقونة ملوّن ناعم (الحافة 14).
class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    required this.icon,
    this.tone = TileTone.blue,
    this.size = 48,
  });
  final IconData icon;
  final TileTone tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dark = Ui.isDark(context);
    late final Color bg;
    late final Color fg;
    switch (tone) {
      case TileTone.blue:
        bg = dark ? const Color(0xFF1B2A44) : const Color(0xFFE8EEFA);
        fg = dark ? const Color(0xFF7FB0FF) : AppColors.primary;
        break;
      case TileTone.amber:
        bg = dark ? const Color(0xFF33280D) : const Color(0xFFFDF0D8);
        fg = dark ? const Color(0xFFFFC94D) : const Color(0xFFC8860D);
        break;
      case TileTone.green:
        bg = dark ? const Color(0xFF14301D) : const Color(0xFFE7F5EC);
        fg = dark ? const Color(0xFF6BD48C) : AppColors.success;
        break;
      case TileTone.red:
        bg = dark ? const Color(0xFF3A1A1A) : const Color(0xFFFDE8E8);
        fg = dark ? const Color(0xFFF08A8A) : AppColors.danger;
        break;
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(icon, color: fg, size: size * 0.5),
    );
  }
}

/// الزر الأساسي الكبير (52px، حافة 16).
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
  });
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final dark = Ui.isDark(context);
    final bg = onPressed == null
        ? (dark ? const Color(0xFF2A3340) : const Color(0xFFB9C3D0))
        : (dark ? const Color(0xFF2C6BE0) : AppColors.primary);
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onPressed,
        child: Container(
          height: 52,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, color: Colors.white, size: 20),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// حقل البحث الموحّد (حافة 16، خلفية ناعمة).
class SearchBox extends StatelessWidget {
  const SearchBox({
    super.key,
    required this.hint,
    this.onChanged,
    this.controller,
  });
  final String hint;
  final ValueChanged<String>? onChanged;
  final TextEditingController? controller;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      style: const TextStyle(fontFamily: 'Cairo', fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 13,
          color: Ui.muted(context),
        ),
        prefixIcon: Icon(Icons.search, color: Ui.muted(context), size: 22),
        filled: true,
        fillColor: Ui.surface(context),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Ui.line(context)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
      ),
    );
  }
}

/// شرائح تنقّل (تبويبات) على شكل كبسولة: المختار أبيض بارز.
class PillTabs extends StatelessWidget {
  const PillTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
  });
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final dark = Ui.isDark(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Ui.soft(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: <Widget>[
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(i),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  decoration: BoxDecoration(
                    color: i == index
                        ? (dark ? const Color(0xFF232A33) : Colors.white)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: i == index && !dark
                        ? <BoxShadow>[
                            BoxShadow(
                              color: Colors.black.withOpacity(0.07),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: Text(
                      labels[i],
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 14,
                        fontWeight: i == index
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: i == index
                            ? (dark ? Colors.white : AppColors.primary)
                            : Ui.muted(context),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// شريحة فلتر: المختارة زرقاء بنص أبيض، وغيرها بيضاء بحدود.
class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Ui.isDark(context);
    final bg = selected
        ? (dark ? const Color(0xFF2C6BE0) : AppColors.primary)
        : Ui.surface(context);
    final fg = selected ? Colors.white : Ui.muted(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(30),
          border: selected ? null : Border.all(color: Ui.line(context)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (selected) ...<Widget>[
              const Icon(Icons.check, size: 16, color: Colors.white),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// شريط علوي موحّد: شعار الصاعقة أو زر رجوع، عنوان، وأزرار مدوّرة.
class BrandAppBar extends StatelessWidget implements PreferredSizeWidget {
  const BrandAppBar({
    super.key,
    this.title,
    this.showBolt = false,
    this.showBack = false,
    this.actions = const <Widget>[],
    this.bottom,
  });
  final String? title;
  final bool showBolt;
  final bool showBack;
  final List<Widget> actions;

  /// شريط إضافي تحت الشريط (مثل شريط تقدّم القراءة).
  final PreferredSizeWidget? bottom;

  @override
  Size get preferredSize => const Size.fromHeight(62);

  @override
  Widget build(BuildContext context) {
    final dark = Ui.isDark(context);
    final bg = dark ? Ui.darkBar : AppColors.primary;
    return AppBar(
      backgroundColor: bg,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: showBack,
      toolbarHeight: 62,
      automaticallyImplyLeading: false,
      leadingWidth: 62,
      leading: showBack
          ? Center(
              child: AppBarRoundButton(
                icon: Icons.arrow_forward_ios,
                tooltip: 'رجوع',
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            )
          : (showBolt
              ? Center(
                  child: Container(
                    width: 40,
                    height: 40,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const BoltIcon(size: 24),
                  ),
                )
              : null),
      titleSpacing: showBack ? 0 : 4,
      // تعديل 18/12/2026 (إصلاح عيب): العنوان بيتقصّر بأناقة (سطر واحد +
      // نقاط) وبخط أصغر شوية لما يكون فيه أزرار على الشمال، عشان يبان
      // أكبر قدر من اسم الصفحة بدل ما يتقطع من نص الكلمة.
      title: Text(
        title ?? 'كهرباء المباني',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: 'Cairo',
          fontSize: actions.isEmpty ? 20 : 17.5,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
      bottom: bottom,
      actions: <Widget>[
        ...actions,
        const SizedBox(width: 8),
      ],
    );
  }
}

/// زر مدوّر شفاف داخل الشريط العلوي.
class AppBarRoundButton extends StatelessWidget {
  const AppBarRoundButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
  });
  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Tooltip(
        message: tooltip ?? '',
        child: Material(
          color: Colors.white.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onPressed,
            child: SizedBox(
              width: 40,
              height: 40,
              child: Icon(icon, size: 20, color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}

/// سهم التوجّه في اللستات العربية: بيشاور شمال دايماً (اتجاه القراءة).
/// تعديل 18/12/2026 (إصلاح عيب): Icons.arrow_back_ios بيتقلب تلقائياً في
/// RTL فيبان بيشاور يمين — يعني للخلف. هنا بنقفل الانعكاس.
class TrailingChevron extends StatelessWidget {
  const TrailingChevron({super.key, this.size = 16, this.color});
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(
      Icons.arrow_back_ios,
      size: size,
      color: color ?? Ui.muted(context),
    );
    // Icons.arrow_back_ios بيتقلب تلقائياً في RTL فيبان بيشاور يمين؛
    // القلب التاني بيرجّعه شمال زي ما المفروض.
    return Directionality.of(context) == TextDirection.rtl
        ? Transform.scale(scaleX: -1, child: icon)
        : icon;
  }
}

/// تلميح مصطلح يظهر أول مرة بس (مش نص طويل) — يتقفل ويفضل مقفول.
class TermHint extends StatefulWidget {
  const TermHint({
    super.key,
    required this.id,
    required this.text,
    required this.onSeen,
    this.alreadySeen = false,
  });
  final String id;
  final String text;
  final bool alreadySeen;
  final void Function(String id) onSeen;

  @override
  State<TermHint> createState() => _TermHintState();
}

class _TermHintState extends State<TermHint> {
  bool _hidden = false;

  @override
  Widget build(BuildContext context) {
    if (widget.alreadySeen || _hidden) return const SizedBox.shrink();
    final dark = Ui.isDark(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 4, 8),
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF1B2A44) : const Color(0xFFE8EEFA),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: <Widget>[
            Icon(Icons.lightbulb_outline,
                size: 16,
                color: dark ? const Color(0xFF7FB0FF) : AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.text,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 11.5,
                  height: 1.5,
                  color: dark ? const Color(0xFFB9C6D6) : const Color(0xFF334155),
                ),
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              iconSize: 16,
              tooltip: 'تم',
              icon: Icon(Icons.close, color: Ui.muted(context)),
              onPressed: () {
                setState(() => _hidden = true);
                widget.onSeen(widget.id);
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// شريط تقدّم رفيع (6px) بحافة كاملة.
/// كارت «كمّل من حيث وقفت» — شكل واحد في الرئيسية والموسوعة:
/// سطر صغير فوق، اسم الفصل عنوان كبير، وزرار أبيض تحته.
class ContinueCard extends StatelessWidget {
  const ContinueCard({super.key, required this.title, required this.onTap});
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Ui.isDark(context);
    final ink = dark ? const Color(0xFF1B2A44) : AppColors.primary;
    return AppCard(
      // 19/12/2026 (عيب 3ب): الكارت كله بقى قابل للضغط — قبل كده كان
      // الزرار الأبيض بس، والضغط على العنوان مايعملش حاجة.
      onTap: onTap,
      color: dark ? const Color(0xFF1B2A44) : AppColors.primary,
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
          Text(
            title,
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
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Icon(Icons.play_arrow_rounded, size: 18, color: ink),
                      const SizedBox(width: 6),
                      Text(
                        'كمّل القراءة',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: ink,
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
    );
  }
}

class ThinProgress extends StatelessWidget {
  const ThinProgress({super.key, required this.value, this.color});
  final double value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: 6,
        color: color ?? AppColors.amber,
        backgroundColor: Ui.isDark(context)
            ? const Color(0xFF232A33)
            : const Color(0xFFE6ECF5),
      ),
    );
  }
}

/// حوار «عناصر يتيمة» بعد قراءة نسخة احتياطية: بيقول للمستخدم
/// بالأرقام قد إيه عنصر بيشاور على عميل أو شغلانة مش موجودة،
/// وبيرجع true لو وافق على التنظيف، وfalse لو قال «سيبهم زي ما هم»،
/// وnull لو قفل الحوار (يعني العملية تتوقف).
Future<bool?> askPruneOrphans(BuildContext context, BackupOrphans orphans) =>
    showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('في عناصر يتيمة في الملف'),
        content: SingleChildScrollView(
          child: Text(
            'فيه ${countPhrase(orphans.total, one: 'عنصر بيتيم واحد', two: 'عنصرين بيتيم', few: 'عناصر يتيمة', many: 'عنصر بيتيم')} — بيشاور على عميل أو '
            'شغلانة مش موجودة في نفس الملف:\n'
            '· ${jobsPhrase(orphans.jobs)}\n'
            '· ${paymentsPhrase(orphans.payments)}\n'
            '· ${invoicesPhrase(orphans.invoices)}\n'
            '· ${materialsPhrase(orphans.materials)}\n\n'
            'لو نضفتهم: العنصر اللي عميله مش موجود بيتشال، واللي '
            'شغلانته بس هي المش موجودة يفضل من غير ربط، ومفيش مبلغ '
            'بيتشال إلا لو مفيش له صاحب خالص.',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('سيبهم زي ما هم'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('نضّفهم'),
          ),
        ],
      ),
    );
