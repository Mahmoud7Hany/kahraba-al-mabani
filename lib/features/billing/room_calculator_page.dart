// ══ room_calculator_page.dart — حاسب الغرف ══
// بيعمل إيه: إدخال الغرف والبنود وحساب التكلفة، مع وضع التسعير (عادي/قديم) وإمكانية تحويل النتيجة لفاتورة.
// أهم اللي جواه: RoomCalculatorPage و_RoomCalculatorPageState.
// تعدّل إيه فين: حقول الغرفة أو البند وشكل جدول الحساب: من هنا؛ المنطق والأسعار في calculator.dart.
// بيعتمد على: calculator.dart وapp_state.

// room_calculator_page.dart — حاسب الغرف (المرحلة 2)
// غرف ونقاط، نظاما تسعير (عادي/قديم بالمتوسط)، أسعار قابلة
// للتعديل، وفاتورة (PDF / طباعة / واتساب / نسخ).
// كل تغيير يُحفظ فوراً في AppState (محلي وأوفلاين).
// ملاحظة: نصوص أزرار الصفحة ملفوفة بـ IgnorePointer — النقر على نص
// عربي داخل زرار بيوقّع hit-test النص في محرك Flutter للويب
// (layout_fragmenter: clamp بمدى معكوس لفقرة RTL) فالضغطة بتضيع.
// الشرح الكامل في invoice_wizard_page.dart عند زرار «التالي».
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/calculator.dart';
import 'invoice_pdf.dart';
import '../../core/counts.dart';

/// صفحة حاسب الغرف (تبويب داخل صفحة الحاسب).
class RoomCalculatorPage extends StatefulWidget {
  const RoomCalculatorPage({super.key, required this.state});
  final AppState state;

  @override
  State<RoomCalculatorPage> createState() => _RoomCalculatorPageState();
}

class _RoomCalculatorPageState extends State<RoomCalculatorPage> {
  final TextEditingController _newRoomController = TextEditingController();
  final TextEditingController _newItemController = TextEditingController();
  final TextEditingController _electricianController = TextEditingController();
  final TextEditingController _customerController = TextEditingController();
  final Map<String, TextEditingController> _qtyControllers =
      <String, TextEditingController>{};
  final Map<String, TextEditingController> _priceControllers =
      <String, TextEditingController>{};
  final Map<String, TextEditingController> _oldPriceControllers =
      <String, TextEditingController>{};
  final Map<String, TextEditingController> _roomNameControllers =
      <String, TextEditingController>{};
  final Map<String, TextEditingController> _itemNameControllers =
      <String, TextEditingController>{};
  String _invoiceDate = '';
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    final meta = widget.state.calcMeta;
    _electricianController.text =
        meta['electricianName'] as String? ?? widget.state.professionalName;
    _customerController.text = meta['customerName'] as String? ?? '';
    _invoiceDate = meta['date'] as String? ?? todayIso();
  }

  @override
  void dispose() {
    _newRoomController.dispose();
    _newItemController.dispose();
    _electricianController.dispose();
    _customerController.dispose();
    for (final c in _qtyControllers.values) {
      c.dispose();
    }
    for (final c in _priceControllers.values) {
      c.dispose();
    }
    for (final c in _oldPriceControllers.values) {
      c.dispose();
    }
    for (final c in _roomNameControllers.values) {
      c.dispose();
    }
    for (final c in _itemNameControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _saveMeta() {
    widget.state.saveCalcMeta(<String, dynamic>{
      'electricianName': _electricianController.text,
      'customerName': _customerController.text,
      'date': _invoiceDate,
    });
  }

  TextEditingController _qtyController(
      String roomId, String itemId, int qty) {
    final key = '${roomId}_$itemId';
    final controller = _qtyControllers.putIfAbsent(
      key,
      () => TextEditingController(text: qty > 0 ? '$qty' : ''),
    );
    final wanted = qty > 0 ? '$qty' : '';
    // التزامن بعد الإطار: تعديل نص كنترولر جوه build بيعمل
    // markNeedsBuild أثناء البناء.
    if (controller.text != wanted && !_qtyFocusHas(key)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_qtyFocusHas(key) && controller.text != wanted) {
          controller.text = wanted;
        }
      });
    }
    return controller;
  }

  // تتبع بسيط للتركيز: لا نعيد كتابة النص أثناء تحرير المستخدم.
  final Set<String> _focusedQty = <String>{};
  bool _qtyFocusHas(String key) => _focusedQty.contains(key);

  TextEditingController _priceController(CalcItem item) {
    return _priceControllers.putIfAbsent(
      item.id,
      () => TextEditingController(
          text: item.currentPrice.toStringAsFixed(
              item.currentPrice.truncateToDouble() == item.currentPrice
                  ? 0
                  : 2)),
    );
  }

  TextEditingController _oldPriceController(CalcItem item) {
    return _oldPriceControllers.putIfAbsent(
      item.id,
      () => TextEditingController(
          text: item.oldPrice == null
              ? ''
              : item.oldPrice!.toStringAsFixed(
                  item.oldPrice!.truncateToDouble() == item.oldPrice
                      ? 0
                      : 2)),
    );
  }

  TextEditingController _roomNameController(CalcRoom room) {
    return _roomNameControllers.putIfAbsent(
      room.id,
      () => TextEditingController(text: room.name),
    );
  }

  TextEditingController _itemNameController(CalcItem item) {
    return _itemNameControllers.putIfAbsent(
      item.id,
      () => TextEditingController(text: item.name),
    );
  }

  void _setQty(CalcRoom room, String itemId, int qty) {
    final next = room.counts.map((k, v) => MapEntry(k, v));
    next[itemId] = qty.clamp(0, 9999);
    widget.state.updateCalcRoom(
      CalcRoom(id: room.id, name: room.name, counts: next),
    );
    setState(() {});
  }

  Future<void> _addRoom() async {
    final name = _newRoomController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اكتب اسم الغرفة الأول')),
      );
      return;
    }
    widget.state.addCalcRoom(name);
    _newRoomController.clear();
    setState(() {});
  }

  Future<bool> _confirmDelete(String message) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأكيد الحذف'),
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
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _sharePdf() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      final bytes = await buildCalculatorInvoicePdf(
        electricianName: _electricianController.text,
        customerName: _customerController.text,
        date: _invoiceDate,
        mode: widget.state.calcMode,
        items: widget.state.calcItems,
        rooms: widget.state.calcRooms,
        invoiceTitle: widget.state.invoiceTitle,
        currencySymbol: widget.state.currencySymbol,
        logoBytes: logoBytesFromBase64(widget.state.invoiceLogoBase64,
            widget.state.showLogoOnInvoice),
      );
      final shared = await shareInvoicePdf(
        bytes,
        invoiceFileName(_customerController.text, _invoiceDate),
      );
      if (!shared && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('تعذّرت مشاركة الـ PDF — جرّب الطباعة')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('تعذّرت مشاركة الـ PDF — جرّب الطباعة')),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _printPdf() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      final bytes = await buildCalculatorInvoicePdf(
        electricianName: _electricianController.text,
        customerName: _customerController.text,
        date: _invoiceDate,
        mode: widget.state.calcMode,
        items: widget.state.calcItems,
        rooms: widget.state.calcRooms,
        invoiceTitle: widget.state.invoiceTitle,
        currencySymbol: widget.state.currencySymbol,
        logoBytes: logoBytesFromBase64(widget.state.invoiceLogoBase64,
            widget.state.showLogoOnInvoice),
      );
      final printed = await printInvoicePdf(bytes);
      if (!printed && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذّرت الطباعة')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذّرت الطباعة')),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _shareWhatsApp() async {
    final text = buildInvoiceText(
      electricianName: _electricianController.text,
      customerName: _customerController.text,
      date: _invoiceDate,
      mode: widget.state.calcMode,
      items: widget.state.calcItems,
      rooms: widget.state.calcRooms,
      invoiceTitle: widget.state.invoiceTitle,
      currencySymbol: widget.state.currencySymbol,
    );
    final messenger = ScaffoldMessenger.of(context);
    final opened = await openWhatsAppInvoice(text);
    if (!mounted) return;
    if (!opened) {
      await Clipboard.setData(ClipboardData(text: text));
      messenger.showSnackBar(
        const SnackBar(
            content: Text('واتساب مش متاح هنا — نص الفاتورة اتنسخ')),
      );
    }
  }

  /// قوالب المثال: أعداد نقاط كل بند باسمه (المعرّف بيتجاب من بنود
  /// المستخدم الحالية). الأول «صالة» والتاني «مطبخ».
  static const List<Map<String, int>> _sampleTemplates = <Map<String, int>>[
    <String, int>{
      'نقطة إنارة': 4,
      'نقطة بريزة': 6,
      'نقطة بريزة قوى': 1,
      'نقطة مروحة سقف': 1,
      'سبوت / إضاءة مخفية': 4,
    },
    <String, int>{
      'نقطة إنارة': 2,
      'نقطة بريزة': 4,
      'نقطة بريزة قوى': 2,
      'نقطة سخان': 1,
    },
  ];

  /// تأكيد استبدال أرقام المستخدم بأرقام المثال.
  Future<bool> _confirmReplace() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('استبدال أرقام الغرف؟'),
        content: const Text(
            'فيه غرف فيها أرقام بالفعل. لو كمّلت، أرقام المثال هتستبدل الأرقام اللي كتبتها. أسماء الغرف وعددها مش هيتغيّر.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('سيبها زي ما هي'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('استبدل'),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  /// زرار «جرّب مثال جاهز».
  /// - مفيش غرف: بيضيف غرفتين مثال (صالة ومطبخ) بمعرّفات جديدة — نفس
  ///   السلوك القديم بالظبط.
  /// - فيه غرف: بيملا الغرف الموجودة بأرقام المثال بالترتيب (القالب
  ///   الأول للتانية وهكذا)، من غير ما يضيف غرفة ولا يغيّر اسم أو معرّف.
  /// - لو الغرف فيها أرقام للمستخدم بيسأل قبل الاستبدال — شغله ما
  ///   يتمسحش من غير موافقته (19/12/2026).
  Future<void> _loadSample() async {
    final state = widget.state;
    // المثال بيربط بأسماء البنود الموجودة فعلاً — لو المستخدم مسح بند
    // افتراضي ما نكتبش أعداد لمعرّف مش موجود (كانت بتختفي بصمت).
    final idByName = <String, String>{
      for (final item in state.calcItems) item.name: item.id,
    };
    final existing = state.calcRooms.toList();
    // المثال بيملا قد إيه غرف؟ بعدد القوالب بس (٢) — أي غرفة زيادة بتسيب
    // زي ما هي، عشان ما نكتبش أرقام في غرفة المستخدم ما طلبهاش (كانت
    // الغرفة التالتة بتاخد قالب أول غرفة فتتحسب في الفاتورة بالغلط).
    final fillCount = existing.length < _sampleTemplates.length
        ? existing.length
        : _sampleTemplates.length;
    final hasUserNumbers = existing
        .take(fillCount)
        .any((r) => r.counts.values.any((v) => v > 0));
    if (fillCount > 0 && hasUserNumbers) {
      final ok = await _confirmReplace();
      if (!ok || !mounted) return;
    }
    var matched = 0;
    void fill(CalcRoom room, Map<String, int> wanted) {
      final next = <String, int>{};
      wanted.forEach((name, count) {
        final id = idByName[name];
        if (id != null) {
          next[id] = count;
          matched++;
        }
      });
      state.updateCalcRoom(
          CalcRoom(id: room.id, name: room.name, counts: next));
    }

    if (existing.isEmpty) {
      final sala = state.addCalcRoom('صالة');
      final kitchen = state.addCalcRoom('مطبخ');
      fill(sala, _sampleTemplates[0]);
      fill(kitchen, _sampleTemplates[1]);
    } else {
      for (var i = 0; i < fillCount; i++) {
        fill(existing[i], _sampleTemplates[i]);
      }
    }
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(existing.isEmpty
            ? 'مثال جاهز — عدّل الأعداد والأسعار براحتك'
            : matched == 0
                ? 'مفيش بنود من المثال في القايمة — رجّع البنود الافتراضية الأول'
                : 'المثال اتملا في الغرف الموجودة — عدّل الأعداد براحتك'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final items = state.calcItems;
    final rooms = state.calcRooms;
    final mode = state.calcMode;
    final grand = grandTotal(rooms, items, mode);
    final points = grandPointsTotal(rooms);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: <Widget>[
        Card(
          color: AppColors.warningBg(context),
          child: const ListTile(
            leading: Icon(Icons.warning, color: AppColors.warning),
            title: Text(
              'كل الأسعار هنا استرشادية',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(calcPricesSource),
          ),
        ),
        const SizedBox(height: 16),
        // نظام التسعير
        const Text(
          'نظام التسعير',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        SegmentedButton<PricingMode>(
          segments: const <ButtonSegment<PricingMode>>[
            ButtonSegment<PricingMode>(
              value: PricingMode.normal,
              icon: Icon(Icons.electrical_services),
              label: Text('العادي'),
            ),
            ButtonSegment<PricingMode>(
              value: PricingMode.old,
              icon: Icon(Icons.home),
              label: Text('القديم'),
            ),
          ],
          selected: <PricingMode>{mode},
          onSelectionChanged: (selection) {
            state.setCalcMode(selection.first);
            setState(() {});
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                  content: Text(selection.first == PricingMode.old
                      ? 'النظام القديم: سعر النقطة = متوسط القديم والحالي'
                      : 'النظام العادي: سعر النقطة = السعر الحالي')),
            );
          },
        ),
        const SizedBox(height: 8),
        Text(mode.hint, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 20),
        // إضافة غرفة
        const Text(
          'الغرف والنقاط',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: TextField(
                controller: _newRoomController,
                decoration: const InputDecoration(
                  labelText: 'اسم الغرفة… مثال: صالة',
                  border: OutlineInputBorder(),
                ),
                onSubmitted: (_) => _addRoom(),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: _addRoom,
              icon: const Icon(Icons.add),
              label: const IgnorePointer(child: Text('أضف')),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: roomSuggestions
              .map((name) => ActionChip(
                    label: Text(name),
                    onPressed: () {
                      _newRoomController.text = name;
                      _addRoom();
                    },
                  ))
              .toList(),
        ),
        const SizedBox(height: 12),
        if (rooms.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: <Widget>[
                  Text('لسه مفيش غرف.',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 4),
                  Text('أضف أول غرفة من فوق، وبعدها دخل عدد النقاط لكل بند.'),
                ],
              ),
            ),
          ),
        // 19/12/2026 (عيب 2): زرار المثال بقى ظاهر دايماً — قبل كده كان
        // بيختفي بعد أول استخدام أو لو فيه غرفة، فمفيش طريقة تجرّب تاني.
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _loadSample,
              icon: const Icon(Icons.visibility),
              label: const IgnorePointer(
                  child: Text('جرّب مثال جاهز (بيستخدم الغرف الموجودة)')),
            ),
          ),
        ),
        ...rooms.map((room) => _roomCard(room, items, mode)),
        const SizedBox(height: 8),
        // الإجمالي
        Card(
          color: AppColors.primary,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'إجمالي النقاط: ${pointsPhrase(points)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'الإجمالي الكلي: ${formatMoney(grand, symbol: state.currencySymbol)} (${mode.title})',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 8),
                ExpansionTile(
                  title: const Text(
                    'تفصيل الإجمالي لكل بند',
                    style: TextStyle(color: Colors.white),
                  ),
                  iconColor: Colors.white,
                  collapsedIconColor: Colors.white,
                  children: items
                      .where((item) => itemQtyTotal(item.id, rooms) > 0)
                      .map((item) => ListTile(
                            title: Text(
                              '${item.name} — ${pointsPhrase(itemQtyTotal(item.id, rooms))}',
                              style:
                                  const TextStyle(color: Colors.white),
                            ),
                            trailing: Text(
                              formatMoney(itemTotal(item.id, rooms, items, mode),
                                  symbol: state.currencySymbol),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold),
                            ),
                          ))
                      .toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        // الأسعار
        const Text(
          'أسعار النقاط',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          calcPricesSource,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        ...items.map((item) => _priceCard(item, mode)),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: TextField(
                controller: _newItemController,
                decoration: const InputDecoration(
                  labelText: 'اسم بند جديد… مثال: نقطة كاميرا',
                  border: OutlineInputBorder(),
                ),
                onSubmitted: (_) => _addItem(),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: _addItem,
              icon: const Icon(Icons.add),
              label: const IgnorePointer(child: Text('أضف بند')),
            ),
          ],
        ),
        const SizedBox(height: 20),
        // الفاتورة
        const Text(
          'الفاتورة',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _electricianController,
          decoration: const InputDecoration(
            labelText: 'اسم الكهربائي (اسمك)',
            border: OutlineInputBorder(),
          ),
          onChanged: (_) => _saveMeta(),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _customerController,
          decoration: const InputDecoration(
            labelText: 'اسم العميل',
            border: OutlineInputBorder(),
          ),
          onChanged: (_) => _saveMeta(),
        ),
        const SizedBox(height: 8),
        ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: Theme.of(context).dividerColor),
          ),
          leading: const Icon(Icons.calendar_today),
          title: Text('التاريخ: ${formatDateIso(_invoiceDate)}'),
          trailing: const Icon(Icons.edit, size: 18),
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: DateTime.tryParse(_invoiceDate) ?? DateTime.now(),
              firstDate: DateTime(2020),
              lastDate: DateTime(2035),
            );
            if (picked != null) {
              setState(() {
                _invoiceDate =
                    '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
              });
              _saveMeta();
            }
          },
        ),
        const SizedBox(height: 12),
        Card(
          color: AppColors.infoBg(context),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'معاينة الفاتورة',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                Text(
                  buildInvoiceText(
                    electricianName: _electricianController.text,
                    customerName: _customerController.text,
                    date: _invoiceDate,
                    mode: mode,
                    items: items,
                    rooms: rooms,
                    invoiceTitle: state.invoiceTitle,
                    currencySymbol: state.currencySymbol,
                  ),
                  style: const TextStyle(height: 1.7),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _sharing ? null : _sharePdf,
            icon: const Icon(Icons.picture_as_pdf),
            label: Text(_sharing ? 'جارٍ تجهيز الـ PDF…' : 'تنزيل / مشاركة PDF'),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _sharing ? null : _printPdf,
                icon: const Icon(Icons.print),
                label: const Text('طباعة'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _shareWhatsApp,
                icon: const Icon(Icons.chat),
                label: const Text('واتساب'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final text = buildInvoiceText(
                    electricianName: _electricianController.text,
                    customerName: _customerController.text,
                    date: _invoiceDate,
                    mode: mode,
                    items: items,
                    rooms: rooms,
                    invoiceTitle: state.invoiceTitle,
                    currencySymbol: state.currencySymbol,
                  );
                  final messenger = ScaffoldMessenger.of(context);
                  await Clipboard.setData(ClipboardData(text: text));
                  if (mounted) {
                    messenger.showSnackBar(
                      const SnackBar(
                          content: Text('نص الفاتورة اتنسخ')),
                    );
                  }
                },
                icon: const Icon(Icons.copy),
                label: const Text('نسخ النص'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '«تنزيل / مشاركة PDF»: يشارك الملف عبر مشاركة المتصفح إن دعمها، وإلا ينزّله. «واتساب»: يفتح واتساب بالنص جاهزاً.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  void _addItem() {
    final name = _newItemController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اكتب اسم البند الأول')),
      );
      return;
    }
    widget.state.addCalcItem(name);
    _newItemController.clear();
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('البند اتضاف — حدد سعره الحالي من هنا')),
    );
  }

  Widget _roomCard(CalcRoom room, List<CalcItem> items, PricingMode mode) {
    final total = roomTotal(room, items, mode);
    final symbol = widget.state.currencySymbol;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _roomNameController(room),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                    ),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 17),
                    onChanged: (value) {
                      final name = value.trim();
                      if (name.isNotEmpty) {
                        widget.state.updateCalcRoom(CalcRoom(
                            id: room.id, name: name, counts: room.counts));
                      }
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.successBg(context),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    formatMoney(total, symbol: symbol),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline,
                      color: AppColors.danger),
                  tooltip: 'حذف الغرفة',
                  onPressed: () async {
                    final confirmed = await _confirmDelete(
                        'تمسح الغرفة «${room.name}» بكل نقاطها؟');
                    if (confirmed && mounted) {
                      // نسخة من الغرفة قبل المسح عشان زر «تراجع».
                      final backup = CalcRoom(
                        id: room.id,
                        name: room.name,
                        counts: Map<String, int>.from(room.counts),
                      );
                      widget.state.deleteCalcRoom(room.id);
                      setState(() {});
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('اتمسحت الغرفة «${backup.name}»'),
                          action: SnackBarAction(
                            label: 'تراجع',
                            onPressed: () {
                              widget.state.restoreCalcRoom(backup);
                              setState(() {});
                            },
                          ),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
            ...items.map((item) {
              final qty = toSafeQty(room.counts[item.id]);
              final price = effectivePrice(item, mode);
              final line = qty * price;
              final key = '${room.id}_${item.id}';
              final priceNote = mode == PricingMode.old
                  ? (item.isNew ? 'جديد · سعر حالي' : 'متوسط')
                  : '';
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(item.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold)),
                          Text(
                            '${formatMoney(price, symbol: symbol)} / نقطة'
                            '${priceNote.isNotEmpty ? ' · $priceNote' : ''}',
                            style:
                                Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      tooltip: 'تقليل',
                      onPressed: qty > 0
                          ? () => _setQty(room, item.id, qty - 1)
                          : null,
                    ),
                    SizedBox(
                      width: 64,
                      child: Focus(
                        onFocusChange: (focused) {
                          if (focused) {
                            _focusedQty.add(key);
                          } else {
                            _focusedQty.remove(key);
                          }
                        },
                        child: TextField(
                          controller: _qtyController(room.id, item.id, qty),
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          inputFormatters: <TextInputFormatter>[
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 4, vertical: 8),
                          ),
                          onChanged: (value) {
                            final parsed = int.tryParse(value);
                            if (parsed != null) {
                              _setQty(room, item.id, parsed);
                            }
                          },
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline),
                      tooltip: 'زيادة',
                      onPressed: () => _setQty(room, item.id, qty + 1),
                    ),
                    SizedBox(
                      width: 84,
                      child: Text(
                        formatMoney(line, symbol: symbol),
                        textAlign: TextAlign.left,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _priceCard(CalcItem item, PricingMode mode) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _itemNameController(item),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                    ),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    onChanged: (value) {
                      final name = value.trim();
                      if (name.isNotEmpty) {
                        widget.state
                            .updateCalcItem(item.copyWith(name: name));
                      }
                    },
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline,
                      color: AppColors.danger),
                  tooltip: 'حذف البند',
                  onPressed: () async {
                    final confirmed = await _confirmDelete(
                        'تمسح البند «${item.name}» من كل الغرف؟');
                    if (confirmed && mounted) {
                      // نسخة من البند وأعداده في الغرف قبل المسح.
                      final countsByRoom = <String, int>{
                        for (final r in widget.state.calcRooms)
                          r.id: r.counts[item.id] ?? 0,
                      };
                      final backup = item.copyWith();
                      widget.state.deleteCalcItem(item.id);
                      setState(() {});
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('اتمسح البند «${backup.name}»'),
                          action: SnackBarAction(
                            label: 'تراجع',
                            onPressed: () {
                              widget.state
                                  .restoreCalcItem(backup, countsByRoom);
                              setState(() {});
                            },
                          ),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _priceController(item),
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'السعر الحالي (جنيه / نقطة)',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) {
                      final price = double.tryParse(value);
                      if (price == null) return;
                      if (price < 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('السعر ما ينفعش يكون بالسالب')),
                        );
                        return;
                      }
                      widget.state.updateCalcItem(
                          item.copyWith(currentPrice: price));
                      setState(() {});
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _oldPriceController(item),
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'السعر القديم (جنيه / نقطة)',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) {
                      if (value.isEmpty) {
                        // السعر القديم الفارغ = بلا سعر قديم
                        // (البند يُحاسب بالسعر الحالي في النظام القديم).
                        widget.state.updateCalcItem(CalcItem(
                          id: item.id,
                          name: item.name,
                          currentPrice: item.currentPrice,
                          isNew: item.isNew,
                        ));
                      } else {
                        final price = double.tryParse(value);
                        if (price == null) return;
                        if (price < 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('السعر ما ينفعش يكون بالسالب')),
                          );
                          return;
                        }
                        widget.state.updateCalcItem(
                            item.copyWith(oldPrice: price));
                      }
                      setState(() {});
                    },
                  ),
                ),
              ],
            ),
            CheckboxListTile(
              value: item.isNew,
              title: const Text(
                  'بند جديد — يتحاسب بالسعر الحالي فقط (بدون متوسط) في النظام القديم'),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              onChanged: (value) {
                widget.state
                    .updateCalcItem(item.copyWith(isNew: value ?? false));
                setState(() {});
              },
            ),
          ],
        ),
      ),
    );
  }
}
