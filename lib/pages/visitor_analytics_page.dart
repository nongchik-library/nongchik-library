import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/visitor_analytics_service.dart';

class VisitorAnalyticsPage extends StatefulWidget {
  const VisitorAnalyticsPage({super.key});
  @override
  State<VisitorAnalyticsPage> createState() => _VisitorAnalyticsPageState();
}

class _VisitorAnalyticsPageState extends State<VisitorAnalyticsPage> {
  DateTimeRange _range = DateTimeRange(start: DateTime(DateTime.now().year, 1, 1), end: DateTime.now());
  String _period = 'กำหนดช่วงเวลา';
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _events = [];
  bool _admin = false;

  @override
  void initState() { super.initState(); _load(); }

  DateTime _startOfFiscalYear(DateTime date) => DateTime(date.month >= 10 ? date.year : date.year - 1, 10, 1);
  DateTime _endOfFiscalYear(DateTime date) => DateTime(date.month >= 10 ? date.year + 1 : date.year, 9, 30, 23, 59, 59);

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final client = Supabase.instance.client;
      final profile = await client.from('profiles').select('role').eq('id', client.auth.currentUser!.id).maybeSingle();
      if (profile?['role'] != 'admin') {
        if (mounted) setState(() { _admin = false; _loading = false; });
        return;
      }
      final data = await client.from('learn_hub_visit_events').select('topic_key,topic_title,item_id,item_title,visitor_id,visited_at').gte('visited_at', _range.start.toUtc().toIso8601String()).lte('visited_at', DateTime(_range.end.year, _range.end.month, _range.end.day, 23, 59, 59).toUtc().toIso8601String()).order('visited_at', ascending: false);
      if (!mounted) return;
      setState(() { _admin = true; _events = List<Map<String,dynamic>>.from(data); _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = 'ไม่สามารถโหลดรายงานได้ กรุณาตรวจสอบว่าได้ติดตั้ง SQL สำหรับระบบสถิติแล้ว\n$e'; _loading = false; });
    }
  }

  Map<String, int> _counts(Iterable<Map<String,dynamic>> rows) => {'views': rows.length, 'unique': rows.map((e) => e['visitor_id'].toString()).toSet().length};
  List<Map<String,dynamic>> get _topicRows => VisitorAnalyticsService.topics.entries.map((entry) {
    final rows = _events.where((e) => e['topic_key'] == entry.key).toList();
    final c = _counts(rows);
    return {'key': entry.key, 'title': entry.value, 'views': c['views']!, 'unique': c['unique']!};
  }).toList()..sort((a,b) => (b['views'] as int).compareTo(a['views'] as int));

  List<Map<String,dynamic>> get _itemRows {
    final groups = <String,List<Map<String,dynamic>>>{};
    for (final e in _events.where((e) => e['item_id'] != null)) {
      final k = '${e['topic_key']}::${e['item_id']}';
      groups.putIfAbsent(k, () => []).add(e);
    }
    return groups.values.map((rows) {
      final c = _counts(rows); final first = rows.first;
      return {'topic': first['topic_title'], 'title': first['item_title'] ?? 'รายการข้อมูล', 'views': c['views']!, 'unique': c['unique']!};
    }).toList()..sort((a,b) => (b['views'] as int).compareTo(a['views'] as int));
  }

  void _setPeriod(String value) {
    final now = DateTime.now();
    DateTimeRange range;
    if (value == 'รายวัน') range = DateTimeRange(start: DateTime(now.year, now.month, now.day), end: now);
    else if (value == 'รายเดือน') range = DateTimeRange(start: DateTime(now.year, now.month, 1), end: now);
    else if (value == 'รายไตรมาส') { final q = ((now.month - 1) ~/ 3) * 3 + 1; range = DateTimeRange(start: DateTime(now.year, q, 1), end: now); }
    else if (value == 'ปีงบประมาณ') range = DateTimeRange(start: _startOfFiscalYear(now), end: _endOfFiscalYear(now));
    else { setState(() => _period = value); return; }
    setState(() { _period = value; _range = range; }); _load();
  }

  Future<void> _chooseDates() async {
    final picked = await showDateRangePicker(context: context, firstDate: DateTime(2020), lastDate: DateTime.now().add(const Duration(days: 1)), initialDateRange: _range);
    if (picked != null) { setState(() { _range = picked; _period = 'กำหนดช่วงเวลา'; }); _load(); }
  }

  Future<Uint8List> _makePdf() async {
    final doc = pw.Document();
    final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/Sarabun-Regular.ttf'));
    final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/Sarabun-Bold.ttf'));
    final theme = pw.ThemeData.withFont(base: regular, bold: bold);
    final total = _counts(_events);
    final maxViews = _topicRows.fold<int>(1, (m, r) => (r['views'] as int) > m ? (r['views'] as int) : m);
    doc.addPage(pw.MultiPage(pageFormat: PdfPageFormat.a4, theme: theme, margin: const pw.EdgeInsets.all(30), build: (_) => [
      pw.Container(color: PdfColor.fromHex('#123B62'), padding: const pw.EdgeInsets.all(14), child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [pw.Text('รายงานสถิติการเข้าชม Nongchik Learn Hub', style: pw.TextStyle(color: PdfColors.white, fontSize: 18, fontWeight: pw.FontWeight.bold)), pw.SizedBox(height: 5), pw.Text('ศูนย์ส่งเสริมการเรียนรู้ระดับอำเภอหนองจิก', style: const pw.TextStyle(color: PdfColors.white, fontSize: 11))])),
      pw.SizedBox(height: 12), pw.Text('ช่วงวันที่ ${DateFormat('dd/MM/yyyy').format(_range.start)} ถึง ${DateFormat('dd/MM/yyyy').format(_range.end)}', style: const pw.TextStyle(fontSize: 11)),
      pw.SizedBox(height: 10), pw.Text('จำนวนครั้งที่เข้าชมทั้งหมด ${total['views']} ครั้ง  |  ผู้เข้าชมไม่ซ้ำ ${total['unique']} ราย', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 14), pw.Text('กราฟจำนวนครั้งที่เข้าชมรายหัวข้อ', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
      ..._topicRows.map((r) => pw.Padding(padding: const pw.EdgeInsets.symmetric(vertical: 3), child: pw.Row(children: [pw.SizedBox(width: 145, child: pw.Text(r['title'].toString(), style: const pw.TextStyle(fontSize: 8))), pw.Container(width: 220 * (r['views'] as int) / maxViews, height: 9, color: PdfColor.fromHex('#168B9A')), pw.SizedBox(width: 6), pw.Text('${r['views']}', style: const pw.TextStyle(fontSize: 8))]))),
      pw.SizedBox(height: 10), pw.Text('สถิติรายหัวข้อ', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
      pw.Table.fromTextArray(headers: ['ลำดับ','หัวข้อ','จำนวนครั้ง','ผู้เข้าชมไม่ซ้ำ'], data: _topicRows.asMap().entries.map((e) => ['${e.key+1}',e.value['title'], '${e.value['views']}', '${e.value['unique']}']).toList(), headerDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#DCE8F4')), headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10), cellStyle: const pw.TextStyle(fontSize: 9), cellAlignment: pw.Alignment.centerLeft),
      pw.SizedBox(height: 14), pw.Text('สถิติรายเนื้อหา / แหล่งเรียนรู้', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
      pw.Table.fromTextArray(headers: ['หัวข้อ','ชื่อเนื้อหา','จำนวนครั้ง','ผู้เข้าชมไม่ซ้ำ'], data: _itemRows.map((e) => [e['topic'],e['title'],'${e['views']}','${e['unique']}']).toList(), headerDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#DCE8F4')), headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9), cellStyle: const pw.TextStyle(fontSize: 8), cellAlignment: pw.Alignment.centerLeft),
      pw.SizedBox(height: 12), pw.Text('หมายเหตุ: ผู้เข้าชมไม่ซ้ำนับจากรหัสสุ่มที่จัดเก็บในเบราว์เซอร์เดียวกัน อุปกรณ์หรือเบราว์เซอร์อื่นอาจถูกนับเป็นผู้เข้าชมคนละราย', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
      pw.Align(alignment: pw.Alignment.centerRight, child: pw.Text('พิมพ์รายงาน ณ ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700))),
    ]));
    return doc.save();
  }

  Future<void> _exportPdf() async { try { await Printing.layoutPdf(onLayout: (_) => _makePdf()); } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ส่งออก PDF ไม่สำเร็จ: $e'))); } }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (!_admin) return Scaffold(appBar: AppBar(title: const Text('รายงานสถิติการเข้าชม')), body: const Center(child: Text('หน้านี้สำหรับผู้ดูแลระบบเท่านั้น')));
    final totals = _counts(_events);
    return Scaffold(backgroundColor: const Color(0xFFF1F5F9), appBar: AppBar(title: const Text('รายงานสถิติการเข้าชม'), actions: [IconButton(onPressed: _exportPdf, tooltip: 'ส่งออก PDF', icon: const Icon(Icons.picture_as_pdf_rounded)), IconButton(onPressed: _load, tooltip: 'รีเฟรช', icon: const Icon(Icons.refresh))]), body: _error != null ? Center(child: Text(_error!)) : RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.all(18), children: [
      Wrap(spacing: 8, runSpacing: 8, children: ['รายวัน','รายเดือน','รายไตรมาส','ปีงบประมาณ','กำหนดช่วงเวลา'].map((p) => ChoiceChip(label: Text(p), selected: _period == p, onSelected: (_) => p == 'กำหนดช่วงเวลา' ? _chooseDates() : _setPeriod(p))).toList()),
      const SizedBox(height: 8), OutlinedButton.icon(onPressed: _chooseDates, icon: const Icon(Icons.date_range), label: Text('${DateFormat('dd/MM/yyyy').format(_range.start)} – ${DateFormat('dd/MM/yyyy').format(_range.end)}')),
      const SizedBox(height: 14), Row(children: [Expanded(child: _metric('จำนวนครั้งที่เข้าชม','${totals['views']}','visibility')), const SizedBox(width: 10), Expanded(child: _metric('ผู้เข้าชมไม่ซ้ำ','${totals['unique']}','people_alt'))]),
      const SizedBox(height: 18), const Text('สถิติรายหัวข้อ (เรียงตามความนิยม)', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)), const SizedBox(height: 8),
      ..._topicRows.map((r) => Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(r['title'], style: const TextStyle(fontWeight: FontWeight.w800)), const SizedBox(height: 7), LinearProgressIndicator(value: _topicRows.isEmpty || (_topicRows.first['views'] as int) == 0 ? 0 : (r['views'] as int) / (_topicRows.first['views'] as int), minHeight: 7), const SizedBox(height: 5), Text('เข้าชม ${r['views']} ครั้ง  •  ผู้เข้าชมไม่ซ้ำ ${r['unique']} ราย', style: const TextStyle(fontSize: 12, color: Colors.blueGrey))])))),
      const SizedBox(height: 18), const Text('สถิติรายเนื้อหา / แหล่งเรียนรู้', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)), const SizedBox(height: 8),
      if (_itemRows.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(18), child: Text('ยังไม่มีข้อมูลการเปิดดูเนื้อหาในช่วงเวลานี้'))),
      ..._itemRows.map((r) => ListTile(tileColor: Colors.white, title: Text(r['title'].toString(), maxLines: 2, overflow: TextOverflow.ellipsis), subtitle: Text(r['topic'].toString()), trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [Text('${r['views']} ครั้ง', style: const TextStyle(fontWeight: FontWeight.w900)), Text('${r['unique']} คน', style: const TextStyle(fontSize: 11))]))),
      const SizedBox(height: 12), const Text('หมายเหตุ: รหัสผู้เข้าชมเป็นรหัสสุ่มที่เก็บในเบราว์เซอร์ ไม่เก็บชื่อหรือข้อมูลติดต่อ และอุปกรณ์/เบราว์เซอร์คนละตัวอาจนับเป็นผู้เข้าชมคนละราย', style: TextStyle(fontSize: 11, color: Colors.blueGrey)),
    ])));
  }

  Widget _metric(String title, String value, String icon) => Card(child: Padding(padding: const EdgeInsets.all(15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(icon == 'visibility' ? Icons.visibility : Icons.people_alt, color: const Color(0xFF0B7890)), const SizedBox(height: 6), Text(title, style: const TextStyle(fontSize: 11, color: Colors.blueGrey)), Text(value, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900))])));
}
