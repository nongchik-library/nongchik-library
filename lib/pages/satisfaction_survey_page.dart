import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

enum SurveyKind { learningResources, innovation }

class SatisfactionSurveyPage extends StatefulWidget {
  final SurveyKind kind;
  const SatisfactionSurveyPage({super.key, required this.kind});

  @override
  State<SatisfactionSurveyPage> createState() => _SatisfactionSurveyPageState();
}

class _SatisfactionSurveyPageState extends State<SatisfactionSurveyPage> {
  final _formKey = GlobalKey<FormState>();
  final _resourceController = TextEditingController();
  final _commentController = TextEditingController();
  final Map<String, int> _ratings = {};
  String? _gender;
  String? _ageRange;
  String? _educationLevel;
  bool _sending = false;

  static const _genderOptions = ['ชาย', 'หญิง', 'อื่น ๆ', 'ไม่ประสงค์ระบุ'];
  static const _ageOptions = ['ต่ำกว่า 15 ปี', '15–19 ปี', '20–29 ปี', '30–39 ปี', '40–49 ปี', '50–59 ปี', '60 ปีขึ้นไป'];
  static const _educationOptions = ['ต่ำกว่าประถมศึกษา', 'ประถมศึกษา', 'มัธยมศึกษาตอนต้น', 'มัธยมศึกษาตอนปลาย / ปวช.', 'อนุปริญญา / ปวส.', 'ปริญญาตรี', 'สูงกว่าปริญญาตรี', 'ไม่ประสงค์ระบุ'];

  bool get _isResource => widget.kind == SurveyKind.learningResources;
  String get _table => _isResource ? 'learning_resource_satisfaction' : 'nongchik_library_satisfaction';
  String get _title => _isResource ? 'ประเมินความพึงพอใจต่อแหล่งเรียนรู้' : 'ประเมินความพึงพอใจต่อนวัตกรรม Nongchik Library';
  List<String> get _questions => _isResource
      ? ['ความเหมาะสมและความพร้อมของสถานที่', 'ความสะอาดและความปลอดภัย', 'ความสะดวกในการเข้าถึงและใช้บริการ', 'คุณภาพของสื่อและทรัพยากรการเรียนรู้', 'การให้บริการและการอำนวยความสะดวก', 'ประโยชน์ที่ได้รับจากแหล่งเรียนรู้']
      : ['ความสวยงามและความเหมาะสมของการออกแบบ', 'ความง่ายและสะดวกในการใช้งาน', 'ความรวดเร็วในการเข้าถึงระบบ', 'ความครบถ้วนและเป็นประโยชน์ของข้อมูล', 'ความเหมาะสมกับการใช้งานบนโทรศัพท์และแท็บเล็ต', 'ความพึงพอใจโดยรวมต่อนวัตกรรม'];

  @override
  void dispose() {
    _resourceController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_ratings.length != _questions.length) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('กรุณาประเมินให้ครบทุกข้อ')));
      return;
    }
    setState(() => _sending = true);
    try {
      final payload = <String, dynamic>{
        'ratings': _ratings,
        'comment': _commentController.text.trim().isEmpty ? null : _commentController.text.trim(),
        'gender': _gender,
        'age_range': _ageRange,
        'education_level': _educationLevel,
      };
      if (_isResource) payload['resource_name'] = _resourceController.text.trim();
      await Supabase.instance.client.from(_table).insert(payload);
      if (!mounted) return;
      await showDialog<void>(context: context, barrierDismissible: false, builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.check_circle_rounded, color: Colors.green, size: 48),
        title: const Text('ส่งแบบประเมินเรียบร้อยแล้ว'),
        content: const Text('ขอบคุณที่ร่วมแสดงความคิดเห็น ข้อมูลของท่านจะถูกนำไปใช้พัฒนาการให้บริการ'),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('ตกลง'))],
      ));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ส่งแบบประเมินไม่สำเร็จ กรุณาลองใหม่ (${e.toString()})')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF073747),
    appBar: AppBar(
      title: Text(_isResource ? 'ประเมินแหล่งเรียนรู้' : 'ประเมิน Nongchik Library'),
      flexibleSpace: const DecoratedBox(decoration: BoxDecoration(
        gradient: LinearGradient(colors: [Color(0xFF082653), Color(0xFF123C70), Color(0xFFD8B75A)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      )),
    ),
    body: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 850), child: Form(key: _formKey, child: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF071B38), Color(0xFFD8B75A)]), borderRadius: BorderRadius.circular(22)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.volunteer_activism_rounded, color: Colors.white, size: 34), const SizedBox(height: 10),
          Text(_title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 21)),
          const SizedBox(height: 7), const Text('แบบประเมินนี้ไม่ระบุตัวตน ไม่ต้องเข้าสู่ระบบ และไม่เก็บชื่อ อีเมล หรือหมายเลขโทรศัพท์', style: TextStyle(color: Colors.white, height: 1.5)),
        ])),
        const SizedBox(height: 16),
        if (_isResource) ...[
          _section('แหล่งเรียนรู้ที่ท่านเข้าใช้บริการ'),
          TextFormField(controller: _resourceController, style: const TextStyle(color: Color(0xFF172B45), fontSize: 16, fontWeight: FontWeight.w600), decoration: const InputDecoration(labelText: 'ชื่อแหล่งเรียนรู้ / สถานที่ที่เข้าใช้บริการ', labelStyle: TextStyle(color: Color(0xFF9A6B12), fontWeight: FontWeight.w800), floatingLabelStyle: TextStyle(color: Color(0xFF9A6B12), fontWeight: FontWeight.w900), hintText: 'เช่น ห้องสมุดประชาชนอำเภอหนองจิก หรือ ศกร.ตำบล...'), validator: (v) => (v == null || v.trim().isEmpty) ? 'กรุณาระบุชื่อแหล่งเรียนรู้' : null),
          const SizedBox(height: 18),
        ],
        _section('ข้อมูลทั่วไปของผู้ตอบแบบประเมิน (ไม่บังคับ)'),
        const Text('ข้อมูลส่วนนี้ใช้เพื่อสรุปผลภาพรวมเท่านั้น ไม่สามารถระบุตัวบุคคลได้', style: TextStyle(color: Color(0xFFE2E8F0), fontSize: 13, height: 1.5, fontWeight: FontWeight.w500)),
        const SizedBox(height: 14),
        _demographicDropdown('เพศ', _gender, _genderOptions, (v) => setState(() => _gender = v)),
        const SizedBox(height: 14),
        _demographicDropdown('อายุระหว่าง', _ageRange, _ageOptions, (v) => setState(() => _ageRange = v)),
        const SizedBox(height: 10),
        _demographicDropdown('ระดับการศึกษา', _educationLevel, _educationOptions, (v) => setState(() => _educationLevel = v)),
        const SizedBox(height: 20),
        _section('ระดับความพึงพอใจ'),
        const Text('5 = มากที่สุด  •  4 = มาก  •  3 = ปานกลาง  •  2 = น้อย  •  1 = น้อยที่สุด', style: TextStyle(color: Color(0xFFFFE7A3), fontSize: 13, fontWeight: FontWeight.w700, height: 1.5)),
        const SizedBox(height: 10),
        ..._questions.asMap().entries.map((entry) => _ratingCard(entry.key, entry.value)),
        const SizedBox(height: 10), _section('ข้อเสนอแนะเพิ่มเติม (ไม่บังคับ)'),
        TextFormField(controller: _commentController, maxLines: 4, maxLength: 1000, style: const TextStyle(color: Color(0xFF172B45), fontSize: 15, height: 1.5), decoration: const InputDecoration(hintText: 'โปรดอย่าระบุชื่อ เบอร์โทรศัพท์ หรือข้อมูลส่วนบุคคล', alignLabelWithHint: true)),
        const SizedBox(height: 18),
        Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF082653), Color(0xFF123C70), Color(0xFFD8B75A)]),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: const Color(0xFF3977D5).withOpacity(.20), blurRadius: 14, offset: const Offset(0, 6))],
          ),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, minimumSize: const Size.fromHeight(54), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
            onPressed: _sending ? null : _submit,
            icon: _sending ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.send_rounded),
            label: Text(_sending ? 'กำลังส่ง...' : 'ส่งแบบประเมิน', style: const TextStyle(fontWeight: FontWeight.w900)),
          ),
        ),
        const SizedBox(height: 24),
      ],
    )))),
  );

  Widget _demographicDropdown(String label, String? value, List<String> options, ValueChanged<String?> onChanged) =>
      DropdownButtonFormField<String>(
        value: value,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          floatingLabelBehavior: FloatingLabelBehavior.always,
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 19),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE3BD58), width: 1.4)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE3BD58), width: 1.4)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFCEA43D), width: 2)),
          labelStyle: const TextStyle(color: Color(0xFF9A6B12), fontWeight: FontWeight.w800),
          floatingLabelStyle: const TextStyle(color: Color(0xFF9A6B12), fontWeight: FontWeight.w900),
          filled: true, fillColor: Colors.white),
        hint: const Text('เลือกข้อมูล (ไม่บังคับ)', style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w500)),
        style: const TextStyle(color: Color(0xFF172B45), fontSize: 15, fontWeight: FontWeight.w600),
        items: options.map((item) => DropdownMenuItem(value: item, child: Text(item, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF172B45), fontWeight: FontWeight.w600)))).toList(),
        onChanged: onChanged,
      );

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Row(children: [
      Container(width: 5, height: 22, decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFFFFD978), Color(0xFFD8B75A)]),
        borderRadius: BorderRadius.circular(8))),
      const SizedBox(width: 9),
      Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFFFFD978)))),
    ]),
  );

  Widget _ratingCard(int index, String question) {
    const accents = [Color(0xFF071B38), Color(0xFF3977D5), Color(0xFF8063C8), Color(0xFFE39A35), Color(0xFFE47783), Color(0xFF20A486)];
    final accent = accents[index % accents.length];
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shadowColor: accent.withOpacity(.10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: accent.withOpacity(.18))),
      child: Padding(padding: const EdgeInsets.all(15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(width: 30, height: 30, alignment: Alignment.center,
            decoration: BoxDecoration(color: accent.withOpacity(.12), borderRadius: BorderRadius.circular(10)),
            child: Text('${index + 1}', style: TextStyle(color: accent, fontWeight: FontWeight.w900))),
          const SizedBox(width: 10),
          Expanded(child: Text(question, style: const TextStyle(color: Color(0xFF172B45), fontWeight: FontWeight.w800, fontSize: 14, height: 1.45))),
        ]),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 7, children: List.generate(5, (i) {
          final value = 5 - i;
          final selected = _ratings['q${index + 1}'] == value;
          final chipColor = const [Color(0xFF071B38), Color(0xFF3977D5), Color(0xFFE39A35), Color(0xFFE47783), Color(0xFF9B70C8)][i];
          return ChoiceChip(
            label: Text('$value${value == 5 ? ' มากที่สุด' : value == 4 ? ' มาก' : value == 3 ? ' ปานกลาง' : value == 2 ? ' น้อย' : ' น้อยที่สุด'}'),
            selected: selected,
            selectedColor: chipColor.withOpacity(.18),
            side: BorderSide(color: selected ? chipColor : const Color(0xFFDCE6F1), width: selected ? 1.5 : 1),
            labelStyle: TextStyle(color: selected ? chipColor : const Color(0xFF334155), fontWeight: selected ? FontWeight.w900 : FontWeight.w700),
            onSelected: (_) => setState(() => _ratings['q${index + 1}'] = value),
          );
        })),
      ])),
    );
  }
}
