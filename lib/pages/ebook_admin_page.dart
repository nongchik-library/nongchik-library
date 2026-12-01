import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../services/ebook_service.dart';

class EbookAdminPage extends StatefulWidget {
  const EbookAdminPage({super.key});
  @override
  State<EbookAdminPage> createState() => _EbookAdminPageState();
}

class _EbookAdminPageState extends State<EbookAdminPage> {
  final service = EbookService();
  bool loading = true, admin = false, saving = false;
  DateTimeRange range = DateTimeRange(start: DateTime(DateTime.now().year, 1, 1), end: DateTime.now());
  String period = 'กำหนดช่วงเวลา';
  List<Map<String, dynamic>> books = [];
  List<Map<String, dynamic>> events = [];
  String error = '';

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    setState(() { loading = true; error = ''; });
    try {
      admin = await service.isAdmin();
      books = await service.getManageable(admin: admin);
      if (admin) {
        try {
          events = List<Map<String, dynamic>>.from(
            await service.db
                .from('ebook_events')
                .select('ebook_id,event_type,visitor_id,created_at')
                .gte('created_at', range.start.toUtc().toIso8601String())
                .lte('created_at', DateTime(range.end.year, range.end.month, range.end.day, 23, 59, 59).toUtc().toIso8601String())
                .order('created_at', ascending: false),
          );
        } catch (e) {
          events = [];
          error = 'อ่านสถิติ E-book ไม่สำเร็จ: $e';
        }
      }
    } catch (e) { error = e.toString(); }
    if (mounted) setState(() => loading = false);
  }

  DateTime _fiscalStart(DateTime d) => DateTime(d.month >= 10 ? d.year : d.year - 1, 10, 1);
  DateTime _fiscalEnd(DateTime d) => DateTime(d.month >= 10 ? d.year + 1 : d.year, 9, 30);

  Future<void> setPeriod(String value) async {
    final now = DateTime.now();
    DateTimeRange next;
    if (value == 'รายวัน') next = DateTimeRange(start: DateTime(now.year, now.month, now.day), end: now);
    else if (value == 'รายเดือน') next = DateTimeRange(start: DateTime(now.year, now.month, 1), end: now);
    else if (value == 'รายไตรมาส') { final month = ((now.month - 1) ~/ 3) * 3 + 1; next = DateTimeRange(start: DateTime(now.year, month, 1), end: now); }
    else if (value == 'ปีงบประมาณ') next = DateTimeRange(start: _fiscalStart(now), end: _fiscalEnd(now));
    else next = range;
    setState(() { period = value; range = next; });
    await load();
  }

  Future<void> chooseDates() async {
    final picked = await showDateRangePicker(context: context, firstDate: DateTime(2020), lastDate: DateTime.now().add(const Duration(days: 1)), initialDateRange: range);
    if (picked != null) { setState(() { range = picked; period = 'กำหนดช่วงเวลา'; }); await load(); }
  }

  Future<void> addBook() async {
    final draft = await showDialog<Map<String, dynamic>>(context: context, barrierDismissible: false, builder: (_) => const _EbookFormDialog());
    if (draft == null) return;
    setState(() => saving = true);
    try {
      String? pdfId, coverId;
      final pdf = draft['pdf'] as PlatformFile?;
      final cover = draft['cover'] as PlatformFile?;
      if (pdf != null) {
        final bytes = pdf.bytes;
        if (bytes == null) throw Exception('อ่านไฟล์ PDF ไม่ได้ กรุณาเลือกไฟล์ใหม่');
        if (bytes.length > 25 * 1024 * 1024) throw Exception('ไฟล์ PDF มีขนาดเกิน 25 MB ซึ่งเป็นขีดจำกัดของระบบอัปโหลดเว็บ');
        final uploaded = await service.drive.upload(bytes: bytes, fileName: pdf.name, mimeType: 'application/pdf', folderName: 'E-book/ไฟล์หนังสือ', category: 'other');
        pdfId = uploaded['id']?.toString();
        if (pdfId == null || pdfId.isEmpty) throw Exception('อัปโหลด PDF ไม่สำเร็จ');
      }
      if (cover != null) {
        final bytes = cover.bytes;
        if (bytes == null) throw Exception('อ่านไฟล์ปกหนังสือไม่ได้');
        if (bytes.length > 10 * 1024 * 1024) throw Exception('ไฟล์ปกหนังสือมีขนาดเกิน 10 MB');
        final ext = (cover.extension ?? '').toLowerCase();
        final mime = ext == 'png' ? 'image/png' : ext == 'webp' ? 'image/webp' : 'image/jpeg';
        final uploaded = await service.drive.upload(bytes: bytes, fileName: cover.name, mimeType: mime, folderName: 'E-book/ปกหนังสือ', category: 'other');
        coverId = uploaded['id']?.toString();
        if (coverId == null || coverId.isEmpty) throw Exception('อัปโหลดปกหนังสือไม่สำเร็จ');
      }
      await service.addBook(title: draft['title'] as String, author: draft['author'] as String, category: draft['category'] as String, description: draft['description'] as String, sourceType: draft['sourceType'] as String, externalUrl: draft['externalUrl'] as String?, pdfDriveId: pdfId, coverDriveId: coverId);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ส่งหนังสือเข้ารอตรวจสอบเรียบร้อยแล้ว')));
      await load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('เพิ่มหนังสือไม่สำเร็จ: $e'), backgroundColor: Colors.red));
    } finally { if (mounted) setState(() => saving = false); }
  }

  Future<void> review(Map<String, dynamic> book, String status) async {
    try {
      await service.setStatus(book['id'].toString(), status);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(status == 'approved' ? 'อนุมัติและเผยแพร่แล้ว' : 'เปลี่ยนสถานะเป็นไม่อนุมัติแล้ว')));
      await load();
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ดำเนินการไม่สำเร็จ: $e'))); }
  }

  Future<void> remove(Map<String, dynamic> book) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('ยืนยันการลบหนังสือ'), content: Text('ต้องการลบ “${book['title']}” ใช่หรือไม่?'), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ยกเลิก')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ลบหนังสือ'))]));
    if (ok != true) return;
    try { await service.deleteBook(book['id'].toString()); await load(); }
    catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ลบไม่สำเร็จ: $e'))); }
  }

  Map<String, Map<String, dynamic>> get stats {
    final result = <String, Map<String, dynamic>>{};
    for (final e in events) {
      final id = e['ebook_id'].toString();
      final row = result.putIfAbsent(id, () => {'views': 0, 'unique': <String>{}, 'downloads': 0, 'external': 0});
      if (e['event_type'] == 'view') { row['views'] = (row['views'] as int) + 1; (row['unique'] as Set<String>).add(e['visitor_id'].toString()); }
      if (e['event_type'] == 'download') row['downloads'] = (row['downloads'] as int) + 1;
      if (e['event_type'] == 'external_click') row['external'] = (row['external'] as int) + 1;
    }
    return result;
  }

  int _eventCount(String type) => events.where((e) => e['event_type'] == type).length;

  int get _uniqueVisitors => events
      .where((e) => e['event_type'] == 'view' && e['visitor_id'] != null)
      .map((e) => e['visitor_id'].toString())
      .toSet()
      .length;

  List<Map<String, dynamic>> get _trendRows {
    final daily = range.end.difference(range.start).inDays <= 45;
    final grouped = <String, int>{};
    for (final event in events.where((e) => e['event_type'] == 'view')) {
      final raw = event['created_at'];
      if (raw == null) continue;
      final date = DateTime.tryParse(raw.toString())?.toLocal();
      if (date == null) continue;
      final key = daily
          ? DateFormat('dd/MM').format(date)
          : DateFormat('MM/yyyy').format(DateTime(date.year, date.month));
      grouped[key] = (grouped[key] ?? 0) + 1;
    }
    return grouped.entries
        .map((e) => <String, dynamic>{'period': e.key, 'views': e.value})
        .toList();
  }

  List<Map<String, dynamic>> get _rankedBooks {
    final rows = books.map((book) {
      final value = stats[book['id'].toString()] ?? {
        'views': 0, 'unique': <String>{}, 'downloads': 0, 'external': 0,
      };
      return <String, dynamic>{
        'title': (book['title'] ?? 'ไม่ระบุชื่อ').toString(),
        'status': (book['status'] ?? 'pending').toString(),
        'views': value['views'] as int,
        'unique': (value['unique'] as Set<String>).length,
        'downloads': value['downloads'] as int,
        'external': value['external'] as int,
      };
    }).toList();
    rows.sort((a, b) => (b['views'] as int).compareTo(a['views'] as int));
    return rows;
  }

  Future<Uint8List> _makeStatisticsPdf() async {
    final doc = pw.Document();
    final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/Sarabun-Regular.ttf'));
    final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/Sarabun-Bold.ttf'));
    final theme = pw.ThemeData.withFont(base: regular, bold: bold);
    final ranked = _rankedBooks;
    final maxViews = ranked.fold<int>(1, (m, r) => (r['views'] as int) > m ? r['views'] as int : m);
    final published = books.where((b) => b['status'] == 'approved').length;
    final pending = books.where((b) => b['status'] == 'pending').length;
    final rejected = books.where((b) => b['status'] == 'rejected').length;
    final dateText = '${DateFormat('dd/MM/yyyy').format(range.start)} ถึง ${DateFormat('dd/MM/yyyy').format(range.end)}';

    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      theme: theme,
      margin: const pw.EdgeInsets.all(30),
      build: (_) => [
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.all(16),
          decoration: pw.BoxDecoration(color: PdfColor.fromHex('#123B62')),
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text('รายงานสถิติห้องสมุด E-book', style: pw.TextStyle(color: PdfColors.white, fontSize: 19, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 4),
            pw.Text('ศูนย์ส่งเสริมการเรียนรู้ระดับอำเภอหนองจิก', style: const pw.TextStyle(color: PdfColors.white, fontSize: 11)),
          ]),
        ),
        pw.SizedBox(height: 12),
        pw.Text('ช่วงเวลารายงาน: $period ($dateText)', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
        pw.Text('วันที่จัดทำรายงาน: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
        pw.SizedBox(height: 14),
        pw.Text('1. สรุปภาพรวม', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 6),
        pw.Table.fromTextArray(
          headers: ['รายการ', 'จำนวน'],
          data: [
            ['หนังสือทั้งหมด', '${books.length} เล่ม'],
            ['เผยแพร่แล้ว', '$published เล่ม'],
            ['รออนุมัติ', '$pending เล่ม'],
            ['ไม่อนุมัติ', '$rejected เล่ม'],
            ['ยอดเปิดอ่าน', '${_eventCount('view')} ครั้ง'],
            ['ผู้เข้าชมไม่ซ้ำ', '$_uniqueVisitors ราย'],
            ['ยอดดาวน์โหลด PDF', '${_eventCount('download')} ครั้ง'],
            ['คลิกลิงก์หนังสือภายนอก', '${_eventCount('external_click')} ครั้ง'],
          ],
          headerDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#DCE8F4')),
          headerStyle: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          cellStyle: const pw.TextStyle(fontSize: 9),
          cellAlignment: pw.Alignment.centerLeft,
        ),
        pw.SizedBox(height: 16),
        pw.Text('2. แนวโน้มยอดเปิดอ่าน', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 7),
        if (_trendRows.isEmpty)
          pw.Text('ยังไม่มีข้อมูลการเปิดอ่านในช่วงเวลานี้', style: const pw.TextStyle(fontSize: 9))
        else ..._trendRows.map((r) => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 2),
          child: pw.Row(children: [
            pw.SizedBox(width: 65, child: pw.Text(r['period'].toString(), style: const pw.TextStyle(fontSize: 8))),
            pw.Expanded(child: pw.Container(height: 8, alignment: pw.Alignment.centerLeft, child: pw.Container(width: 230 * (r['views'] as int) / _trendRows.fold<int>(1, (m, x) => (x['views'] as int) > m ? x['views'] as int : m), height: 8, color: PdfColor.fromHex('#B68B2D')))),
            pw.SizedBox(width: 35, child: pw.Text('${r['views']}', textAlign: pw.TextAlign.right, style: const pw.TextStyle(fontSize: 8))),
          ]),
        )),
        pw.SizedBox(height: 16),
        pw.Text('3. อันดับหนังสือตามยอดเปิดอ่าน', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 8),
        if (ranked.isEmpty) pw.Text('ยังไม่มีข้อมูลหนังสือ', style: const pw.TextStyle(fontSize: 10))
        else ...ranked.take(15).map((r) => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 3),
          child: pw.Row(children: [
            pw.SizedBox(width: 155, child: pw.Text(r['title'].toString(), maxLines: 1, style: const pw.TextStyle(fontSize: 8))),
            pw.Expanded(child: pw.Container(height: 9, alignment: pw.Alignment.centerLeft, child: pw.Container(width: 180 * (r['views'] as int) / maxViews, height: 9, color: PdfColor.fromHex('#168B9A')))),
            pw.SizedBox(width: 35, child: pw.Text('${r['views']}', textAlign: pw.TextAlign.right, style: const pw.TextStyle(fontSize: 8))),
          ]),
        )),
        pw.SizedBox(height: 12),
        pw.Table.fromTextArray(
          headers: ['ที่', 'ชื่อหนังสือ', 'เปิดอ่าน', 'ไม่ซ้ำ', 'ดาวน์โหลด', 'ลิงก์นอก'],
          data: ranked.map((r) => [
            '${ranked.indexOf(r) + 1}', r['title'], '${r['views']}', '${r['unique']}', '${r['downloads']}', '${r['external']}',
          ]).toList(),
          headerDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#DCE8F4')),
          headerStyle: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold),
          cellStyle: const pw.TextStyle(fontSize: 7),
          cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          cellAlignment: pw.Alignment.centerLeft,
          headerAlignment: pw.Alignment.center,
          columnWidths: {
            0: const pw.FixedColumnWidth(28),
            1: const pw.FlexColumnWidth(3),
            2: const pw.FixedColumnWidth(52),
            3: const pw.FixedColumnWidth(48),
            4: const pw.FixedColumnWidth(62),
            5: const pw.FixedColumnWidth(55),
          },
        ),
        pw.SizedBox(height: 12),
        pw.Text('หมายเหตุ: ผู้เข้าชมไม่ซ้ำนับจากรหัสสุ่มที่จัดเก็บในเบราว์เซอร์เดียวกัน อุปกรณ์หรือเบราว์เซอร์อื่นอาจถูกนับเป็นผู้เข้าชมคนละราย', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
        pw.Align(alignment: pw.Alignment.centerRight, child: pw.Text('Nongchik Learn Hub', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700))),
      ],
    ));
    return doc.save();
  }

  Future<void> printStatistics() async {
    try {
      final bytes = await _makeStatisticsPdf();
      await Printing.layoutPdf(onLayout: (_) async => bytes, name: 'รายงานสถิติห้องสมุด-Ebook.pdf');
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('พิมพ์รายงานไม่สำเร็จ: $e')));
    }
  }

  Future<void> downloadStatisticsPdf() async {
    try {
      final bytes = await _makeStatisticsPdf();
      await Printing.sharePdf(bytes: bytes, filename: 'รายงานสถิติห้องสมุด-Ebook.pdf');
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ดาวน์โหลด PDF ไม่สำเร็จ: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = books.where((b) => b['status'] == 'pending').length;
    return Scaffold(
      backgroundColor: const Color(0xFF071B38),
      appBar: AppBar(title: const Text('จัดการห้องสมุด E-book'), backgroundColor: const Color(0xFF082653), actions: [IconButton(onPressed: load, icon: const Icon(Icons.refresh_rounded))]),
      floatingActionButton: FloatingActionButton.extended(onPressed: saving ? null : addBook, icon: const Icon(Icons.add), label: const Text('เพิ่ม E-book')),
      body: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1200), child: loading ? const Center(child: CircularProgressIndicator(color: Color(0xFFD8B75A))) : ListView(padding: const EdgeInsets.fromLTRB(18, 18, 18, 90), children: [
        if (error.isNotEmpty) _notice(error, Colors.red),
        Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF123D70), Color(0xFF071B38)]), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFD8B75A))), child: Row(children: [const Icon(Icons.auto_stories_rounded, color: Color(0xFFFFD978), size: 38), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('NONGCHIK E-BOOK LIBRARY', style: TextStyle(color: Color(0xFFFFD978), fontWeight: FontWeight.w900)), const SizedBox(height: 4), Text(admin ? 'ผู้ดูแลระบบ • ตรวจสอบและอนุมัติหนังสือ' : 'เจ้าหน้าที่ • เพิ่มหนังสือและติดตามสถานะ', style: const TextStyle(color: Colors.white))]))])),
        const SizedBox(height: 14),
        if (admin) Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, runSpacing: 8, children: [
          DropdownButton<String>(value: period, underline: const SizedBox(), dropdownColor: Colors.white, items: const ['รายวัน','รายเดือน','รายไตรมาส','ปีงบประมาณ','กำหนดช่วงเวลา'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) { if (v != null) setPeriod(v); }),
          OutlinedButton.icon(onPressed: chooseDates, icon: const Icon(Icons.date_range), label: Text('${range.start.day}/${range.start.month}/${range.start.year} - ${range.end.day}/${range.end.month}/${range.end.year}')),
          FilledButton.icon(onPressed: printStatistics, icon: const Icon(Icons.print_rounded), label: const Text('พิมพ์รายงาน')),
          FilledButton.tonalIcon(onPressed: downloadStatisticsPdf, icon: const Icon(Icons.picture_as_pdf_rounded), label: const Text('ดาวน์โหลด PDF')),
        ]),
        Wrap(spacing: 9, runSpacing: 9, children: [ _metric('หนังสือทั้งหมด', '${books.length}', Icons.menu_book), _metric('รออนุมัติ', '$pending', Icons.pending_actions), if (admin) _metric('ยอดเปิดอ่าน', '${events.where((e) => e['event_type'] == 'view').length}', Icons.visibility), if (admin) _metric('ยอดดาวน์โหลด', '${events.where((e) => e['event_type'] == 'download').length}', Icons.download) ]),
        const SizedBox(height: 18),
        const Text('รายการหนังสือ', style: TextStyle(fontFamily: 'Kanit', fontSize: 21, color: Color(0xFFFFD978), fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        if (books.isEmpty) _notice('ยังไม่มีข้อมูล E-book กดปุ่ม “เพิ่ม E-book” เพื่อเริ่มต้น', Colors.blueGrey)
        else ...books.map((book) {
          final status = (book['status'] ?? 'pending').toString();
          final s = stats[book['id'].toString()];
          final statusColor = status == 'approved' ? Colors.green : status == 'rejected' ? Colors.red : Colors.orange;
          return Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(17), border: Border.all(color: const Color(0xFFD8B75A))), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 48, height: 60, decoration: BoxDecoration(color: const Color(0xFFF5E8C8), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.menu_book_rounded, color: Color(0xFF76521A), size: 28)),
            const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text((book['title'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF12345A), fontSize: 15)), const SizedBox(height: 3), Text('ผู้แต่ง: ${(book['author'] ?? 'ไม่ระบุ')} • ${(book['category'] ?? 'ทั่วไป')}', style: const TextStyle(fontSize: 11, color: Colors.blueGrey)), const SizedBox(height: 7), Wrap(spacing: 6, runSpacing: 5, children: [Chip(label: Text(status == 'approved' ? 'เผยแพร่แล้ว' : status == 'rejected' ? 'ไม่อนุมัติ' : 'รอตรวจสอบ'), backgroundColor: statusColor.withOpacity(.12), labelStyle: TextStyle(color: statusColor, fontWeight: FontWeight.w800, fontSize: 10)), if (admin && s != null) Chip(label: Text('อ่าน ${s['views']} • ไม่ซ้ำ ${(s['unique'] as Set).length} • ดาวน์โหลด ${s['downloads']}'), visualDensity: VisualDensity.compact)]), if (admin && status == 'pending') Wrap(spacing: 8, children: [TextButton.icon(onPressed: () => review(book, 'rejected'), icon: const Icon(Icons.close, color: Colors.red), label: const Text('ไม่อนุมัติ')), FilledButton.icon(onPressed: () => review(book, 'approved'), icon: const Icon(Icons.check), label: const Text('อนุมัติ'))]) ])),
            if (admin) IconButton(onPressed: () => remove(book), icon: const Icon(Icons.delete_outline, color: Colors.red), tooltip: 'ลบหนังสือ'),
          ]));
        }),
        if (admin) ...[
          const SizedBox(height: 18), const Text('สถิติรายเล่ม', style: TextStyle(fontFamily: 'Kanit', fontSize: 21, color: Color(0xFFFFD978), fontWeight: FontWeight.w800)), const SizedBox(height: 8),
          ...books.map((b) { final s = stats[b['id'].toString()] ?? {'views': 0, 'unique': <String>{}, 'downloads': 0, 'external': 0}; return Card(color: Colors.white, child: ListTile(title: Text((b['title'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w800)), subtitle: Text('เปิดอ่าน ${s['views']} ครั้ง • ผู้เข้าชมไม่ซ้ำ ${(s['unique'] as Set).length} • ดาวน์โหลด ${s['downloads']} • คลิกลิงก์ภายนอก ${s['external']}'))); }),
        ],
      ]))),
    );
  }

  Widget _metric(String label, String value, IconData icon) => Container(width: 170, padding: const EdgeInsets.all(13), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), border: Border.all(color: const Color(0xFFD8B75A))), child: Row(children: [Icon(icon, color: const Color(0xFFB68B2D)), const SizedBox(width: 9), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(value, style: const TextStyle(fontFamily: 'Kanit', fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF12345A))), Text(label, style: const TextStyle(fontSize: 10, color: Colors.blueGrey))]))]));
  Widget _notice(String text, Color color) => Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)), child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w600)));
}

class _EbookFormDialog extends StatefulWidget {
  const _EbookFormDialog();
  @override
  State<_EbookFormDialog> createState() => _EbookFormDialogState();
}

class _EbookFormDialogState extends State<_EbookFormDialog> {
  final form = GlobalKey<FormState>();
  final title = TextEditingController(), author = TextEditingController(), category = TextEditingController(text: 'ทั่วไป'), description = TextEditingController(), url = TextEditingController();
  String sourceType = 'upload';
  PlatformFile? pdf, cover;
  @override
  void dispose() { title.dispose(); author.dispose(); category.dispose(); description.dispose(); url.dispose(); super.dispose(); }
  Future<void> pickPdf() async { final r = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['pdf'], withData: true); if (r != null && r.files.isNotEmpty) setState(() => pdf = r.files.first); }
  Future<void> pickCover() async { final r = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['jpg','jpeg','png','webp'], withData: true); if (r != null && r.files.isNotEmpty) setState(() => cover = r.files.first); }
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('เพิ่ม E-book', style: TextStyle(fontFamily: 'Kanit', fontWeight: FontWeight.w800)),
    content: SizedBox(width: 560, child: SingleChildScrollView(child: Form(key: form, child: Column(mainAxisSize: MainAxisSize.min, children: [
      TextFormField(controller: title, decoration: const InputDecoration(labelText: 'ชื่อหนังสือ *'), validator: (v) => (v ?? '').trim().isEmpty ? 'กรุณากรอกชื่อหนังสือ' : null),
      const SizedBox(height: 10), TextFormField(controller: author, decoration: const InputDecoration(labelText: 'ผู้แต่ง / หน่วยงาน')), const SizedBox(height: 10),
      TextFormField(controller: category, decoration: const InputDecoration(labelText: 'หมวดหมู่')), const SizedBox(height: 10),
      TextFormField(controller: description, maxLines: 3, decoration: const InputDecoration(labelText: 'คำอธิบายหนังสือ')), const SizedBox(height: 12),
      DropdownButtonFormField<String>(value: sourceType, decoration: const InputDecoration(labelText: 'วิธีเพิ่ม E-book'), items: const [DropdownMenuItem(value: 'upload', child: Text('อัปโหลดไฟล์ PDF')), DropdownMenuItem(value: 'link', child: Text('ใช้ลิงก์ E-book จากเว็บไซต์อื่น'))], onChanged: (v) => setState(() => sourceType = v ?? 'upload')),
      const SizedBox(height: 10),
      if (sourceType == 'upload') Align(alignment: Alignment.centerLeft, child: OutlinedButton.icon(onPressed: pickPdf, icon: const Icon(Icons.picture_as_pdf), label: Text(pdf?.name ?? 'เลือกไฟล์ PDF *')))
      else TextFormField(controller: url, decoration: const InputDecoration(labelText: 'URL ของ E-book *', hintText: 'https://...'), validator: (v) { if (sourceType != 'link') return null; final u = Uri.tryParse((v ?? '').trim()); return u == null || !{'https', 'http'}.contains(u.scheme) || u.host.isEmpty ? 'กรุณากรอก URL ที่ถูกต้อง' : null; }),
      const SizedBox(height: 8), Align(alignment: Alignment.centerLeft, child: OutlinedButton.icon(onPressed: pickCover, icon: const Icon(Icons.image_outlined), label: Text(cover?.name ?? 'เพิ่มภาพปกหนังสือ (ถ้ามี)'))),
      const SizedBox(height: 5), const Align(alignment: Alignment.centerLeft, child: Text('หนังสือที่เพิ่มจะอยู่ในสถานะรอ Admin อนุมัติก่อนเผยแพร่', style: TextStyle(fontSize: 11, color: Colors.blueGrey))),
    ])))),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('ยกเลิก')), FilledButton.icon(onPressed: () { if (!(form.currentState?.validate() ?? false)) return; if (sourceType == 'upload' && pdf == null) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('กรุณาเลือกไฟล์ PDF'))); return; } Navigator.pop(context, {'title': title.text.trim(), 'author': author.text.trim(), 'category': category.text.trim(), 'description': description.text.trim(), 'sourceType': sourceType, 'externalUrl': url.text.trim(), 'pdf': pdf, 'cover': cover}); }, icon: const Icon(Icons.send), label: const Text('ส่งตรวจสอบ'))],
  );
}
