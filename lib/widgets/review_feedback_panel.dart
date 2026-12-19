import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Shared red correction notices shown to the owner of a submitted record.
class ReviewFeedbackPanel extends StatefulWidget {
  final String tableName;
  final String recordId;
  const ReviewFeedbackPanel({super.key, required this.tableName, required this.recordId});

  @override
  State<ReviewFeedbackPanel> createState() => _ReviewFeedbackPanelState();
}

class _ReviewFeedbackPanelState extends State<ReviewFeedbackPanel> {
  bool loading = true;
  String? error;
  List<Map<String, dynamic>> messages = [];

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final rows = await Supabase.instance.client
          .from('review_feedback').select('id,message,created_at,admin_id,resolved_at')
          .eq('table_name', widget.tableName)
          .eq('record_id', widget.recordId)
          .order('created_at', ascending: false);
      if (!mounted) return;
      setState(() { messages = List<Map<String, dynamic>>.from(rows); loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { error = e.toString(); loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Padding(padding: EdgeInsets.all(8), child: LinearProgressIndicator());
    if (error != null) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF1F0),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE57373)),
        ),
        child: const Text(
          'ไม่สามารถโหลดข้อเสนอแนะจากแอดมินได้ กรุณาลองรีเฟรชหรือติดต่อผู้ดูแลระบบ',
          style: TextStyle(color: Color(0xFFC62828), fontWeight: FontWeight.w600),
        ),
      );
    }
    if (messages.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: const Color(0xFFFFF1F0), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE57373))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [Icon(Icons.notification_important_outlined, color: Color(0xFFC62828)), SizedBox(width: 8), Expanded(child: Text('ข้อเสนอแนะจากแอดมิน / รายการที่ต้องแก้ไข', style: TextStyle(color: Color(0xFFC62828), fontWeight: FontWeight.w900))) ]),
        const SizedBox(height: 8),
        for (final item in messages) Padding(
          padding: const EdgeInsets.only(top: 7),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item['message']?.toString() ?? '', style: const TextStyle(color: Color(0xFFC62828), fontSize: 14, fontWeight: FontWeight.w600)),
            if (item['resolved_at'] != null) const Text('รายการนี้ได้รับการดำเนินการแล้ว', style: TextStyle(color: Color(0xFF2E7D32), fontSize: 11, fontWeight: FontWeight.bold)),
          ]),
        ),
      ]),
    );
  }
}
