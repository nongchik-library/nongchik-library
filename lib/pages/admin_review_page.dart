import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminReviewPage extends StatefulWidget {
  const AdminReviewPage({super.key});

  @override
  State<AdminReviewPage> createState() => _AdminReviewPageState();
}

class _AdminReviewPageState extends State<AdminReviewPage> {
  final SupabaseClient client = Supabase.instance.client;

  final Map<String, String> tables = const {
    'learning_resources': 'แหล่งเรียนรู้',
    'local_wisdom': 'ภูมิปัญญาท้องถิ่น',
    'local_scholars': 'ปราชญ์ชาวบ้าน',
    'community_book_houses': 'บ้านหนังสือชุมชน',
    'subdistrict_learning_centers': 'ศกร.ระดับตำบล',
    'tourist_attractions': 'แหล่งท่องเที่ยวในตำบล',
    'traditional_foods': 'อาหาร/ขนมโบราณในชุมชน',
    'village_book_corners': 'มุมหนังสือหมู่บ้าน',
    'public_library_items': 'ห้องสมุดประชาชนอำเภอหนองจิก',
    'awareness_media_items': 'สารสร้างการรับรู้',
    'activity_reports': 'รายงานผลกิจกรรม',
    'community_career_projects': 'โครงการพัฒนาอาชีพชุมชน',
  };

  List<Map<String, dynamic>> items = [];
  bool loading = true;
  String loadIssues = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    if (mounted) {
      setState(() => loading = true);
    }

    final result = <Map<String, dynamic>>[];
    final issues = <String>[];

    for (final entry in tables.entries) {
      try {
        final data = await client
            .from(entry.key)
            .select()
            .eq('status', 'pending')
            .order('created_at', ascending: false);

        for (final row in List<Map<String, dynamic>>.from(data)) {
          result.add({
            ...row,
            '_table': entry.key,
            '_type': entry.value,
            '_legacy_null_status': false,
          });
        }

        // แสดงข้อมูลเดิมที่ยังไม่มีสถานะแยกจากคิว pending
        // โดยอ่านเฉพาะ 2 ตารางที่มีข้อมูลเดิม status เป็น NULL
        if (entry.key == 'activity_reports' ||
            entry.key == 'community_career_projects') {
          final legacyData = await client
              .from(entry.key)
              .select()
              .isFilter('status', null)
              .order('created_at', ascending: false);

          for (final row in List<Map<String, dynamic>>.from(legacyData)) {
            result.add({
              ...row,
              '_table': entry.key,
              '_type': entry.value,
              '_legacy_null_status': true,
            });
          }
        }
      } catch (e) {
        issues.add('${entry.value}: $e');
      }
    }

    if (!mounted) return;

    setState(() {
      items = result;
      loadIssues = issues.join('\n');
      loading = false;
    });
  }

  Future<void> act(Map<String, dynamic> row, bool approve) async {
    try {
      final table = row['_table'].toString();
      final isSpecialContent = table == 'public_library_items' ||
          table == 'awareness_media_items';

      if (!approve) {
        if (isSpecialContent) return;

        final reason = await showDialog<String>(
          context: context,
          builder: (_) => const _ReasonDialog(),
        );
        if (reason == null) return;
        if (reason.trim().isEmpty) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('กรุณาระบุสิ่งที่ต้องแก้ไข')),
          );
          return;
        }

        await client.rpc('admin_return_review_record', params: {
          'p_table_name': table,
          'p_record_id': row['id'].toString(),
          'p_message': reason.trim(),
        });
      } else {
        await client.rpc('admin_approve_review_record', params: {
          'p_table_name': table,
          'p_record_id': row['id'].toString(),
        });
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            approve ? 'อนุมัติข้อมูลแล้ว' : 'ส่งกลับแก้ไขแล้ว',
          ),
        ),
      );

      await load();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ดำเนินการไม่สำเร็จ: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(72),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF2E7D32), Color(0xFF43A047), Color(0xFF81C784)],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: const Text(
              'ศูนย์ตรวจสอบข้อมูล',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
            actions: [
              IconButton(
                onPressed: load,
                icon: const Icon(Icons.refresh_rounded),
                tooltip: 'รีเฟรช',
              ),
              const SizedBox(width: 8),
            ],
          ),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF073747), Color(0xFF0A4052), Color(0xFF062F43)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : Column(children: [
                if (loadIssues.isNotEmpty)
                  Container(width: double.infinity, margin: const EdgeInsets.fromLTRB(16, 12, 16, 0), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFFFF3E0), borderRadius: BorderRadius.circular(12)), child: Text('บางหมวดหมู่โหลดไม่สำเร็จ\n$loadIssues', style: const TextStyle(color: Color(0xFF8D4B00), fontSize: 12))),
                Expanded(child: items.isEmpty
                ? Center(
                    child: Container(
                      margin: const EdgeInsets.all(24),
                      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 46),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFFFFFF), Color(0xFFF0F7FF)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: Color(0xFFB2DFDB)),
                        boxShadow: [
                          BoxShadow(
                            color: Color(0xFF388E3C).withValues(alpha: .10),
                            blurRadius: 24,
                            offset: Offset(0, 10),
                          ),
                        ],
                      ),
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.verified_rounded, size: 72, color: Color(0xFF388E3C)),
                          SizedBox(height: 14),
                          Text(
                            'ไม่มีข้อมูลที่รอตรวจสอบ',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  )
                : RefreshIndicator(
                  onRefresh: load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final row = items[index];
                      final description =
                          row['description']?.toString() ?? '';

                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFFFFF), Color(0xFFF4FAFF)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: const Color(0xFFB2DFDB)),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF388E3C).withValues(alpha: .08),
                              blurRadius: 18,
                              offset: const Offset(0, 7),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                row['_type']?.toString() ?? '-',
                                style: const TextStyle(
                                  color: Color(0xFF008577),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (row['_legacy_null_status'] == true) ...[
                                const SizedBox(height: 5),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFF3E0),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Text(
                                    'ข้อมูลเดิม • ยังไม่กำหนดสถานะ',
                                    style: TextStyle(
                                      color: Color(0xFF8D4B00),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 6),
                              Text(
                                (row['title'] ?? row['name'] ?? row['project_title'])?.toString() ?? '-',
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'ตำบล: ${row['subdistrict'] ?? '-'}',
                              ),
                              if (description.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  description,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  if (row['_table'] != 'public_library_items' &&
                                      row['_table'] != 'awareness_media_items') ...[
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: () => act(row, false),
                                        icon: const Icon(Icons.close),
                                        label: const Text('ไม่อนุมัติ'),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                  ],
                                  Expanded(
                                    child: FilledButton.icon(
                                      onPressed: () => act(row, true),
                                      icon: const Icon(Icons.check),
                                      label: const Text('อนุมัติและเผยแพร่'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                )),
              ]),
      ),
    );
  }
}

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog();

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final TextEditingController controller = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('แจ้งรายการที่ต้องแก้ไข'),
      content: TextField(
        controller: controller,
        maxLines: 4,
        decoration: const InputDecoration(
          hintText: 'ระบุสิ่งที่ต้องแก้ไข',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('ยกเลิก'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, controller.text.trim()),
          child: const Text('ส่งกลับแก้ไข'),
        ),
      ],
    );
  }
}
