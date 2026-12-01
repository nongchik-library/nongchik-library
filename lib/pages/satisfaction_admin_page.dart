import 'dart:convert';
import 'dart:html' as html;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

enum AdminSurveyKind { resources, innovation }

class SatisfactionAdminPage extends StatefulWidget {
  const SatisfactionAdminPage({super.key});
  @override
  State<SatisfactionAdminPage> createState() => _SatisfactionAdminPageState();
}

class _SatisfactionAdminPageState extends State<SatisfactionAdminPage> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  @override
  void dispose() { _tabs.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF073747),
    appBar: AppBar(
      title: const Text('รายงานความพึงพอใจ'),
      flexibleSpace: const DecoratedBox(decoration: BoxDecoration(
        gradient: LinearGradient(colors: [Color(0xFF8D6E20), Color(0xFFB68B2D), Color(0xFFE4C66B)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      )),
      bottom: TabBar(
        controller: _tabs,
        indicatorColor: const Color(0xFFFFD166),
        indicatorWeight: 4,
        labelStyle: const TextStyle(fontWeight: FontWeight.w900),
        tabs: const [Tab(icon: Icon(Icons.auto_stories_rounded), text: 'แหล่งเรียนรู้'), Tab(icon: Icon(Icons.apps_rounded), text: 'นวัตกรรม Nongchik Library')],
      ),
    ),
    body: TabBarView(controller: _tabs, children: const [ _SurveyReport(kind: AdminSurveyKind.resources), _SurveyReport(kind: AdminSurveyKind.innovation) ]),
  );
}

class _SurveyReport extends StatefulWidget {
  final AdminSurveyKind kind;
  const _SurveyReport({required this.kind});
  @override
  State<_SurveyReport> createState() => _SurveyReportState();
}

class _SurveyReportState extends State<_SurveyReport> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _rows = [];
  bool get _resources => widget.kind == AdminSurveyKind.resources;
  String get _table => _resources ? 'learning_resource_satisfaction' : 'nongchik_library_satisfaction';
  List<String> get _questions => _resources
    ? ['ความเหมาะสมของสถานที่','ความสะอาดและความปลอดภัย','ความสะดวกในการใช้บริการ','คุณภาพสื่อและทรัพยากร','การให้บริการ','ประโยชน์ที่ได้รับ']
    : ['การออกแบบ','ความง่ายในการใช้งาน','ความรวดเร็ว','ความครบถ้วนของข้อมูล','การใช้งานบนอุปกรณ์','ความพึงพอใจโดยรวม'];

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await Supabase.instance.client.from(_table).select().order('created_at', ascending: false);
      if (!mounted) return;
      setState(() { _rows = List<Map<String, dynamic>>.from(data); _loading = false; });
    } catch (e) { if (mounted) setState(() { _error = e.toString(); _loading = false; }); }
  }

  Map<String, double> get _averages {
    final result = <String, double>{};
    for (var i = 0; i < _questions.length; i++) {
      final key = 'q${i + 1}'; final values = <int>[];
      for (final row in _rows) {
        final ratings = row['ratings'];
        final v = ratings is Map ? ratings[key] : null;
        if (v is num && v >= 1 && v <= 5) values.add(v.toInt());
      }
      result[_questions[i]] = values.isEmpty ? 0 : values.reduce((a,b)=>a+b) / values.length;
    }
    return result;
  }
  double get _overall { final vals = _averages.values.where((v)=>v>0).toList(); return vals.isEmpty ? 0 : vals.reduce((a,b)=>a+b)/vals.length; }
  Map<int, int> get _distribution { final counts = {1:0, 2:0, 3:0, 4:0, 5:0}; for (final row in _rows) { final ratings = row['ratings']; if (ratings is Map) { for (final value in ratings.values) { if (value is num && value >= 1 && value <= 5) counts[value.toInt()] = counts[value.toInt()]! + 1; } } } return counts; }
  Map<String, int> get _resourceCounts { final counts = <String, int>{}; if (_resources) { for (final row in _rows) { final name = (row['resource_name'] ?? 'ไม่ระบุ').toString(); counts[name] = (counts[name] ?? 0) + 1; } } return counts; }

  Map<String, int> _demographicCounts(String key) {
    final counts = <String, int>{};
    for (final row in _rows) {
      final value = (row[key] ?? '').toString().trim();
      if (value.isNotEmpty) counts[value] = (counts[value] ?? 0) + 1;
    }
    return counts;
  }
  Map<String, int> get _genderCounts => _demographicCounts('gender');
  Map<String, int> get _ageCounts => _demographicCounts('age_range');
  Map<String, int> get _educationCounts => _demographicCounts('education_level');
  String _level(double v) => v >= 4.51 ? 'มากที่สุด' : v >= 3.51 ? 'มาก' : v >= 2.51 ? 'ปานกลาง' : v >= 1.51 ? 'น้อย' : v > 0 ? 'น้อยที่สุด' : 'ยังไม่มีข้อมูล';


  String _htmlBarChart(Map<String, double> values, {String suffix = ''}) {
    final maxValue = values.values.fold<double>(0, (a, b) => a > b ? a : b);
    if (values.isEmpty || maxValue <= 0) return '<p>ยังไม่มีข้อมูล</p>';
    return '<div class="bar-chart">' + values.entries.map((e) {
      final pct = (e.value / maxValue * 100).clamp(0, 100).toStringAsFixed(1);
      return '<div class="bar-row"><div class="bar-label">${_esc(e.key)}</div><div class="bar-track"><div class="bar-fill" style="width:$pct%"></div></div><b>${e.value.toStringAsFixed(suffix.isEmpty ? 2 : 0)}$suffix</b></div>';
    }).join() + '</div>';
  }

  String _htmlPieChart(Map<String, int> values) {
    final total = values.values.fold<int>(0, (a, b) => a + b);
    if (total == 0) return '<p>ยังไม่มีข้อมูล</p>';
    const colors = ['#087f78', '#536bc7', '#e3a43b', '#d66b72', '#7b8794', '#70a5a0', '#9a7ac5', '#8aa84f'];
    var cumulative = 0.0;
    final stops = <String>[];
    final legend = <String>[];
    var i = 0;
    for (final entry in values.entries) {
      final start = cumulative;
      cumulative += entry.value / total * 100;
      final color = colors[i % colors.length];
      stops.add('$color ${start.toStringAsFixed(2)}% ${cumulative.toStringAsFixed(2)}%');
      legend.add('<div class="legend-item"><i style="background:$color"></i>${_esc(entry.key)}: ${entry.value} คน (${(entry.value / total * 100).toStringAsFixed(1)}%)</div>');
      i++;
    }
    return '<div class="pie-wrap"><div class="pie" style="background:conic-gradient(${stops.join(',')})"></div><div class="legend">${legend.join()}</div></div>';
  }

  String _htmlCountRows(Map<String, int> values) {
    final total = values.values.fold<int>(0, (a, b) => a + b);
    if (values.isEmpty) return '<tr><td colspan="3">ยังไม่มีข้อมูล</td></tr>';
    return values.entries.map((e) => '<tr><td>${_esc(e.key)}</td><td>${e.value}</td><td>${total == 0 ? '0.0' : (e.value / total * 100).toStringAsFixed(1)}%</td></tr>').join();
  }

  void _download(String ext) {
    final title = _resources ? 'รายงานความพึงพอใจต่อแหล่งเรียนรู้' : 'รายงานความพึงพอใจต่อนวัตกรรม Nongchik Library';
    final avgRows = _averages.entries.map((e)=>'<tr><td>${_esc(e.key)}</td><td>${e.value.toStringAsFixed(2)}</td><td>${_level(e.value)}</td></tr>').join();
    final commentRows = _rows.where((r)=>(r['comment']??'').toString().trim().isNotEmpty).map((r)=>'<tr><td>${_esc(r['resource_name']?.toString() ?? '-')}</td><td>${_esc(r['comment'].toString())}</td></tr>').join();
    final distributionRows = [5,4,3,2,1].map((score) {
      final count = _distribution[score] ?? 0;
      final total = _distribution.values.fold<int>(0, (a,b)=>a+b);
      final labels = {5:'มากที่สุด',4:'มาก',3:'ปานกลาง',2:'น้อย',1:'น้อยที่สุด'};
      return '<tr><td>$score - ${labels[score]}</td><td>$count</td><td>${total == 0 ? '0.0' : (count/total*100).toStringAsFixed(1)}%</td></tr>';
    }).join();
    final gender = _genderCounts, ages = _ageCounts, education = _educationCounts;
    final htmlText = '''<!doctype html><html lang="th"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>${_esc(title)}</title><style>
      *{box-sizing:border-box}body{font-family:"Sarabun","Prompt",Tahoma,Arial,sans-serif;color:#20343d;margin:28px;line-height:1.5}h1{color:#087f8c;font-size:25px;background:linear-gradient(110deg,#087f8c,#3977d5,#8063c8);color:white;padding:18px 20px;border-radius:14px}h2{font-size:18px;margin:24px 0 10px;color:#17465a}.summary{font-size:18px;font-weight:bold;margin:12px 0}table{border-collapse:collapse;width:100%;margin:12px 0;page-break-inside:avoid}th,td{border:1px solid #b8ccc8;padding:8px;text-align:left}th{background:#e7f2ff;color:#24435a}.chart-grid{display:grid;grid-template-columns:1fr 1fr;gap:18px}.chart-box{border:1px solid #d8e5f4;border-radius:14px;padding:16px;background:linear-gradient(145deg,#ffffff,#f6f9ff);page-break-inside:avoid}.bar-row{display:grid;grid-template-columns:170px 1fr 42px;gap:8px;align-items:center;margin:9px 0;font-size:12px}.bar-track{height:13px;background:#e6efed;border-radius:9px;overflow:hidden}.bar-fill{height:100%;background:linear-gradient(90deg,#087f8c,#18a999,#3977d5);border-radius:9px}.pie-wrap{display:flex;align-items:center;gap:18px;flex-wrap:wrap}.pie{width:150px;height:150px;border-radius:50%;flex:none}.legend-item{font-size:12px;margin:7px 0}.legend-item i{display:inline-block;width:11px;height:11px;border-radius:50%;margin-right:7px}.note{font-size:11px;color:#65736f}@media print{body{margin:12mm;-webkit-print-color-adjust:exact;print-color-adjust:exact}.chart-box{break-inside:avoid}.chart-grid{grid-template-columns:1fr 1fr}h2{break-after:avoid}}
      </style></head><body><h1>${_esc(title)}</h1><p>ศูนย์ส่งเสริมการเรียนรู้ระดับอำเภอหนองจิก</p><p class="summary">จำนวนผู้ตอบ: ${_rows.length} คน | คะแนนเฉลี่ยรวม: ${_overall.toStringAsFixed(2)} / 5 (${_level(_overall)})</p>
      <h2>ภาพรวมผลการประเมิน</h2><div class="chart-grid"><section class="chart-box"><h2>กราฟแท่ง: คะแนนเฉลี่ยรายด้าน</h2>${_htmlBarChart(_averages)}</section><section class="chart-box"><h2>กราฟวงกลม: ระดับความพึงพอใจ</h2>${_htmlPieChart({'มากที่สุด':_distribution[5]??0,'มาก':_distribution[4]??0,'ปานกลาง':_distribution[3]??0,'น้อย':_distribution[2]??0,'น้อยที่สุด':_distribution[1]??0})}</section></div>
      <h2>คะแนนเฉลี่ยรายด้าน</h2><table><tr><th>ด้านการประเมิน</th><th>คะแนนเฉลี่ย</th><th>ระดับ</th></tr>$avgRows</table>
      <h2>ข้อมูลทั่วไปของผู้ตอบแบบประเมิน</h2><div class="chart-grid"><section class="chart-box"><h2>กราฟวงกลมจำแนกตามเพศ</h2>${_htmlPieChart(gender)}</section><section class="chart-box"><h2>กราฟแท่งจำแนกตามช่วงอายุ</h2>${_htmlBarChart(ages.map((k,v)=>MapEntry(k,v.toDouble())), suffix:' คน')}</section></div>
      <section class="chart-box"><h2>กราฟแท่งจำแนกตามระดับการศึกษา</h2>${_htmlBarChart(education.map((k,v)=>MapEntry(k,v.toDouble())), suffix:' คน')}</section>
      <h2>ตารางสรุปข้อมูลทั่วไป</h2><h3>เพศ</h3><table><tr><th>รายการ</th><th>จำนวน</th><th>ร้อยละ</th></tr>${_htmlCountRows(gender)}</table><h3>ช่วงอายุ</h3><table><tr><th>รายการ</th><th>จำนวน</th><th>ร้อยละ</th></tr>${_htmlCountRows(ages)}</table><h3>ระดับการศึกษา</h3><table><tr><th>รายการ</th><th>จำนวน</th><th>ร้อยละ</th></tr>${_htmlCountRows(education)}</table>
      <h2>การกระจายระดับความพึงพอใจ</h2><table><tr><th>ระดับ</th><th>จำนวน</th><th>ร้อยละ</th></tr>$distributionRows</table>
      <h2>ข้อเสนอแนะ</h2><table><tr><th>${_resources ? 'แหล่งเรียนรู้' : 'รายการ'}</th><th>ความคิดเห็น</th></tr>$commentRows</table><p class="note">รายงานนี้ไม่แสดงข้อมูลระบุตัวตนของผู้ตอบแบบประเมิน ข้อมูลเพศ อายุ และการศึกษาเป็นข้อมูลสมัครใจ</p></body></html>''';
    final mime = ext == 'xls' ? 'application/vnd.ms-excel' : ext == 'doc' ? 'application/msword' : 'text/html';
    final blob = html.Blob([utf8.encode(htmlText)], mime);
    final url = html.Url.createObjectUrlFromBlob(blob);
    if (ext == 'pdf') {
      html.window.open(url, '_blank');
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('เปิดรายงานในแท็บใหม่แล้ว กด Ctrl+P และเลือกบันทึกเป็น PDF')));
    } else {
      final a = html.AnchorElement(href: url)..download = '${_resources ? 'survey_resources' : 'survey_nongchik_library'}.$ext'..style.display='none';
      html.document.body?.children.add(a); a.click(); a.remove(); html.Url.revokeObjectUrl(url);
    }
  }
  String _esc(String s) => s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;').replaceAll("'",'&#39;');

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.lock_outline, size: 42), const SizedBox(height: 10), const Text('ไม่สามารถอ่านรายงานได้ กรุณาตรวจสอบสิทธิ์ Admin และนโยบายฐานข้อมูล', textAlign: TextAlign.center), const SizedBox(height: 8), Text(_error!, style: const TextStyle(fontSize: 11, color: Color(0xFF334155))), TextButton(onPressed: _load, child: const Text('ลองอีกครั้ง'))])));
    return RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.all(16), children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: _resources
              ? const [Color(0xFF087F8C), Color(0xFF18A999), Color(0xFF7BC8A4)]
              : const [Color(0xFF536BCB), Color(0xFF8063C8), Color(0xFFE07A9A)],
            begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: (_resources ? const Color(0xFF087F8C) : const Color(0xFF8063C8)).withOpacity(.20), blurRadius: 18, offset: const Offset(0, 8))],
        ),
        child: Row(children: [
          Container(width: 54, height: 54, decoration: BoxDecoration(color: Colors.white.withOpacity(.18), borderRadius: BorderRadius.circular(17)),
            child: Icon(_resources ? Icons.menu_book_rounded : Icons.auto_awesome_rounded, color: Colors.white, size: 30)),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_resources ? 'เสียงสะท้อนจากแหล่งเรียนรู้' : 'ประสบการณ์ผู้ใช้ Nongchik Library',
              style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text('สรุปผลจากความคิดเห็นเพื่อพัฒนาการเรียนรู้ให้ดียิ่งขึ้น',
              style: TextStyle(color: Colors.white.withOpacity(.92), fontSize: 11, height: 1.4)),
          ])),
        ]),
      ),
      const SizedBox(height: 14),
      Row(children: [Expanded(child: _metric('จำนวนผู้ตอบ', '${_rows.length}', 'คน', Icons.people_alt_rounded, const [Color(0xFF087F8C), Color(0xFF18A999)])), const SizedBox(width: 10), Expanded(child: _metric('คะแนนเฉลี่ยรวม', _overall.toStringAsFixed(2), '/ 5 • ${_level(_overall)}', Icons.star_rounded, const [Color(0xFF8063C8), Color(0xFFB17BD1)]))]),
      const SizedBox(height: 18),
      _chartCard(
        title: 'กราฟแท่ง: คะแนนเฉลี่ยรายด้าน',
        child: _VerticalBarChart(values: _averages),
      ),
      const SizedBox(height: 16),
      _chartCard(
        title: 'กราฟวงกลม: สัดส่วนระดับความพึงพอใจ',
        child: _SatisfactionPieChart(values: _distribution),
      ),
      const SizedBox(height: 16),
      _chartCard(title: 'ข้อมูลทั่วไป: เพศ', child: _demographicSummary(_genderCounts)),
      const SizedBox(height: 12),
      _chartCard(title: 'ข้อมูลทั่วไป: ช่วงอายุ', child: _demographicSummary(_ageCounts)),
      const SizedBox(height: 12),
      _chartCard(title: 'ข้อมูลทั่วไป: ระดับการศึกษา', child: _demographicSummary(_educationCounts)),
      if (_resources) ...[const SizedBox(height: 16), const Text('จำนวนผู้ประเมินแยกตามแหล่งเรียนรู้', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white)), const SizedBox(height: 8), ..._resourceCounts.entries.map((e) => ListTile(dense: true, contentPadding: EdgeInsets.zero, title: Text(e.key), trailing: Text('${e.value} คน', style: const TextStyle(fontWeight: FontWeight.w900))))],
      const SizedBox(height: 16),
      const Text('ส่งออกรายงาน', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white)), const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [OutlinedButton.icon(style: OutlinedButton.styleFrom(foregroundColor: Colors.white), onPressed: ()=>_download('xls'), icon: const Icon(Icons.table_chart), label: const Text('Excel')), OutlinedButton.icon(style: OutlinedButton.styleFrom(foregroundColor: Colors.white), onPressed: ()=>_download('doc'), icon: const Icon(Icons.description), label: const Text('Word')), OutlinedButton.icon(style: OutlinedButton.styleFrom(foregroundColor: Colors.white), onPressed: ()=>_download('pdf'), icon: const Icon(Icons.picture_as_pdf), label: const Text('พิมพ์ / PDF'))]),
      const SizedBox(height: 18), const Text('ข้อเสนอแนะจากผู้ตอบ', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white)), const SizedBox(height: 8),
      ..._rows.where((r)=>(r['comment']??'').toString().trim().isNotEmpty).map((r)=>Card(child: ListTile(leading: const Icon(Icons.chat_bubble_outline), title: Text(r['comment'].toString()), subtitle: _resources ? Text('แหล่งเรียนรู้: ${r['resource_name'] ?? '-'}') : null))),
      if (_rows.every((r)=>(r['comment']??'').toString().trim().isEmpty)) const Text('ยังไม่มีข้อเสนอแนะ', style: TextStyle(color: Colors.white)),
      const SizedBox(height: 20),
    ]));
  }
  Widget _chartCard({required String title, required Widget child}) => Card(
    clipBehavior: Clip.antiAlias,
    elevation: 3,
    shadowColor: const Color(0xFF466A9B).withOpacity(.10),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: const BorderSide(color: Color(0xFFE1EAF5))),
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 5, height: 24, decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF082653), Color(0xFFD8B75A)]),
            borderRadius: BorderRadius.circular(8))),
          const SizedBox(width: 10),
          Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF24435A)))),
        ]),
        const SizedBox(height: 16),
        child,
      ]),
    ),
  );

  Widget _demographicSummary(Map<String, int> values) {
    final total = values.values.fold<int>(0, (a, b) => a + b);
    if (total == 0) return const Text('ยังไม่มีผู้ตอบระบุข้อมูลในส่วนนี้');
    return Column(children: values.entries.map((entry) {
      final ratio = entry.value / total;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.w700))),
            Text('${entry.value} คน (${(ratio * 100).toStringAsFixed(1)}%)'),
          ]),
          const SizedBox(height: 5),
          ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(
            value: ratio, minHeight: 9, backgroundColor: const Color(0xFFE6EFED), color: const Color(0xFFB68B2D),
          )),
        ]),
      );
    }).toList());
  }

  Widget _metric(String title, String value, String suffix, IconData icon, List<Color> colors) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(20),
      boxShadow: [BoxShadow(color: colors.first.withOpacity(.18), blurRadius: 14, offset: const Offset(0, 6))],
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: Colors.white, size: 24), const SizedBox(height: 8),
      Text(title, style: TextStyle(color: Colors.white.withOpacity(.9), fontSize: 12, fontWeight: FontWeight.w700)),
      Text(value, style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w900, color: Colors.white)),
      Text(suffix, style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(.9))),
    ]),
  );
  Widget _distributionBar(int score, int count) { final total = _distribution.values.fold<int>(0, (a,b)=>a+b); final pct = total == 0 ? 0.0 : count / total; final label = {5:'มากที่สุด',4:'มาก',3:'ปานกลาง',2:'น้อย',1:'น้อยที่สุด'}[score]!; return Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Expanded(child: Text('$score - $label')), Text('$count (${(pct*100).toStringAsFixed(1)}%)')]), const SizedBox(height: 4), ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: pct, minHeight: 8, backgroundColor: const Color(0xFFE6EFED), color: const Color(0xFF5265C7)))])); }
  Widget _bar(String label, double value) => Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13))), Text(value == 0 ? '—' : value.toStringAsFixed(2), style: const TextStyle(fontWeight: FontWeight.w900))]), const SizedBox(height: 5), ClipRRect(borderRadius: BorderRadius.circular(10), child: LinearProgressIndicator(value: value / 5, minHeight: 10, backgroundColor: const Color(0xFFE6EFED), color: const Color(0xFFD8B75A)))]));
}


class _VerticalBarChart extends StatelessWidget {
  final Map<String, double> values;
  const _VerticalBarChart({required this.values});

  @override
  Widget build(BuildContext context) {
    final entries = values.entries.toList();
    if (entries.isEmpty) return const Text('ยังไม่มีข้อมูลสำหรับสร้างกราฟ');
    return Column(children: [
      SizedBox(
        height: 230,
        width: double.infinity,
        child: CustomPaint(painter: _VerticalBarPainter(entries)),
      ),
      const SizedBox(height: 8),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: entries.asMap().entries.map((item) => SizedBox(
          width: 145,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 10, height: 10, margin: const EdgeInsets.only(top: 4, right: 6), decoration: BoxDecoration(color: _chartColors[item.key % _chartColors.length], borderRadius: BorderRadius.circular(2))),
            Expanded(child: Text(item.value.key, style: const TextStyle(fontSize: 11), maxLines: 2, overflow: TextOverflow.ellipsis)),
          ]),
        )).toList(),
      ),
    ]);
  }
}

class _VerticalBarPainter extends CustomPainter {
  final List<MapEntry<String, double>> entries;
  _VerticalBarPainter(this.entries);
  @override
  void paint(Canvas canvas, Size size) {
    const left = 30.0, top = 12.0, bottom = 28.0, right = 8.0;
    final chartW = size.width - left - right;
    final chartH = size.height - top - bottom;
    final axis = Paint()..color = const Color(0xFF9EAEAB)..strokeWidth = 1;
    final grid = Paint()..color = const Color(0xFFE4ECEA)..strokeWidth = 1;
    final tp = TextPainter(textDirection: TextDirection.ltr);
    for (var tick = 0; tick <= 5; tick++) {
      final y = top + chartH * (1 - tick / 5);
      canvas.drawLine(Offset(left, y), Offset(size.width-right, y), tick == 0 ? axis : grid);
      tp.text = TextSpan(text: '$tick', style: const TextStyle(fontSize: 10, color: Color(0xFF53615E)));
      tp.layout(); tp.paint(canvas, Offset(2, y - tp.height / 2));
    }
    final slot = chartW / entries.length;
    final barW = (slot * .54).clamp(8.0, 42.0).toDouble();
    for (var i = 0; i < entries.length; i++) {
      final value = entries[i].value.clamp(0.0, 5.0).toDouble();
      final h = chartH * value / 5;
      final x = left + slot * i + (slot - barW) / 2;
      final rect = RRect.fromRectAndRadius(Rect.fromLTWH(x, top + chartH - h, barW, h), const Radius.circular(5));
      canvas.drawRRect(rect, Paint()..color = _chartColors[i % _chartColors.length]);
      tp.text = TextSpan(text: value == 0 ? '—' : value.toStringAsFixed(1), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF263633)));
      tp.layout(); tp.paint(canvas, Offset(x + (barW - tp.width) / 2, (top + chartH - h - tp.height - 3).clamp(0.0, size.height - tp.height)));
    }
  }
  @override
  bool shouldRepaint(covariant _VerticalBarPainter oldDelegate) => oldDelegate.entries != entries;
}

class _SatisfactionPieChart extends StatelessWidget {
  final Map<int, int> values;
  const _SatisfactionPieChart({required this.values});
  @override
  Widget build(BuildContext context) {
    final total = values.values.fold<int>(0, (a,b) => a+b);
    final labels = {5:'มากที่สุด',4:'มาก',3:'ปานกลาง',2:'น้อย',1:'น้อยที่สุด'};
    if (total == 0) return const Text('ยังไม่มีข้อมูลสำหรับสร้างกราฟ');
    return LayoutBuilder(builder: (context, constraints) {
      final compact = constraints.maxWidth < 430;
      final pie = SizedBox(width: 190, height: 190, child: CustomPaint(painter: _PiePainter(values)));
      final legend = Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final score in [5,4,3,2,1])
          Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 12, height: 12, decoration: BoxDecoration(color: _chartColors[5-score], shape: BoxShape.circle)),
            const SizedBox(width: 8),
            Text('${labels[score]}: ${values[score] ?? 0} คน (${(((values[score] ?? 0)/total)*100).toStringAsFixed(1)}%)', style: const TextStyle(fontSize: 12)),
          ])),
      ]);
      return compact ? Column(children: [pie, const SizedBox(height: 12), legend]) : Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [pie, Flexible(child: legend)]);
    });
  }
}

class _PiePainter extends CustomPainter {
  final Map<int, int> values;
  _PiePainter(this.values);
  @override
  void paint(Canvas canvas, Size size) {
    final total = values.values.fold<int>(0, (a,b)=>a+b);
    if (total <= 0) return;
    final rect = Rect.fromLTWH(4, 4, size.width-8, size.height-8);
    var start = -1.57079632679;
    for (var score = 5; score >= 1; score--) {
      final count = values[score] ?? 0;
      if (count == 0) continue;
      final sweep = 6.28318530718 * count / total;
      canvas.drawArc(rect, start, sweep, true, Paint()..color = _chartColors[5-score]..style = PaintingStyle.fill);
      start += sweep;
    }
    canvas.drawCircle(Offset(size.width/2,size.height/2), 43, Paint()..color = Colors.white);
    final tp = TextPainter(textDirection: TextDirection.ltr, textAlign: TextAlign.center, text: TextSpan(text: '$total\nรายการ', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF263633))));
    tp.layout(); tp.paint(canvas, Offset((size.width-tp.width)/2,(size.height-tp.height)/2));
  }
  @override
  bool shouldRepaint(covariant _PiePainter oldDelegate) => oldDelegate.values != values;
}

const List<Color> _chartColors = [
  Color(0xFF087F8C), Color(0xFF3977D5), Color(0xFFF0A43A),
  Color(0xFF9367C7), Color(0xFFE47783), Color(0xFF20A486),
];
