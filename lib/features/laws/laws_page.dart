// ══ laws_page.dart — القوانين ══
// بيعمل إيه: كل قانون في كارت: المعادلة، وامتى تستخدمه، وخطواته، ومثال بأرقام، وزرار «جرّب الحاسبة» بقيم جاهزة.
// أهم اللي جواه: LawsPage و_LawCard و_LawSection.
// تعدّل إيه فين: شكل كارت القانون وأقسامه: من هنا؛ نصوص القوانين والأمثلة في core/laws.dart.
// بيعتمد على: core/laws.dart وcalculators.dart وcalculators_page.

// laws_page.dart — قوانين الكهرباء بشرح بسيط
// في الأعلى قائمة تشرح كل قانون: الحسبة (المعادلة)، وامتى تستخدمه،
// وإزاي تستخدمه بالترتيب، ومثال بسيط بأرقام حقيقية — وبطاقة لكل
// قانون مع زرار «جرّب الحاسبة» يفتح الحاسبة بالقيم الجاهزة.
import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/calculators.dart';
import '../../core/laws.dart';
import '../calculators/calculators_page.dart';
import '../../app/ui.dart';

/// صفحة قائمة القوانين.
class LawsPage extends StatelessWidget {
  const LawsPage({super.key, this.state});

  /// الحالة (لتمريرها للحاسبة — تعبئة مدخل الأرضي من اختيار
  /// المستخدم). قد تكون null عند الفتح من سياق بلا حالة.
  final AppState? state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BrandAppBar(showBack: true, title: 'قوانين الكهرباء'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: <Widget>[
          Card(
            color: AppColors.infoBg(context),
            child: const ListTile(
              leading: Icon(Icons.menu_book, color: AppColors.primary),
              title: Text('كل قانون: إيه؟ امتى؟ إزاي؟ مثال؟'),
              subtitle: Text(
                'شرح بسيط لكل قانون مستخدم في الحاسبات، مع مثال بأرقام حقيقية وزرار يفتح الحاسبة بالقيم الجاهزة',
              ),
            ),
          ),
          const SizedBox(height: 8),
          ...allLaws.map((law) => _LawCard(law: law, state: state)),
        ],
      ),
    );
  }
}

/// بطاقة شرح قانون واحد.
class _LawCard extends StatelessWidget {
  const _LawCard({required this.law, this.state});
  final LawInfo law;

  /// الحالة (تُمرَّر للحاسبة — تعبئة مدخل الأرضي من اختيار المستخدم).
  final AppState? state;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              law.title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            // المعادلة — اتجاه LTR عشان الرموز ما تتعكسش.
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.infoBg(context),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  law.equation,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.primaryText(context),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _LawSection(title: 'إيه هو؟', text: law.what),
            _LawSection(title: 'امتى تستخدمه؟', text: law.when),
            const Text(
              'إزاي تستخدمه؟',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            ...law.how.asMap().entries.map((entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '${entry.key + 1}. ${entry.value}',
                    style: const TextStyle(height: 1.5),
                  ),
                )),
            const SizedBox(height: 8),
            Card(
              color: AppColors.successBg(context),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'مثال بسيط',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(law.example),
                    const SizedBox(height: 4),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        law.exampleResult,
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  final def = allCalculators.firstWhere(
                    (c) => c.id == law.calculatorId,
                    orElse: () => allCalculators.first,
                  );
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CalculatorScreen(
                        def: def,
                        initialValues: law.presets,
                        state: state,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.calculate),
                label: const Text('جرّب الحاسبة بالقيم دي'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// قسم شرح صغير (عنوان + نص).
class _LawSection extends StatelessWidget {
  const _LawSection({required this.title, required this.text});
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: RichText(
        text: TextSpan(
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                height: 1.6,
              ),
          children: <TextSpan>[
            TextSpan(
              text: '$title ',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            TextSpan(text: text),
          ],
        ),
      ),
    );
  }
}
