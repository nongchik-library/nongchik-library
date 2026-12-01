import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../services/public_export_service.dart';
import 'satisfaction_survey_page.dart';
import 'map_page.dart';
import 'ebook_library_page.dart';
import '../services/visitor_analytics_service.dart';

const _publicSupabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY', defaultValue: '');
const _publicSupabaseUrl = String.fromEnvironment('SUPABASE_URL', defaultValue: 'https://ddldegnsupfeqfzbjjcr.supabase.co');


/// เปิดหน้าสาธารณะจากลิงก์ที่แชร์ โดยไม่ต้องผ่านหน้าเข้าสู่ระบบ
class PublicShareLandingPage extends StatelessWidget {
  const PublicShareLandingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final query = Uri.base.queryParameters;
    final table = query['share_table'] ?? '';
    final recordId = query['share_record'];
    final category = query['share_category'];
    final matches = _PublicPortalPageState.items.where((e) => e.$1 == table).toList();
    if (matches.isEmpty) {
      return const PublicPortalPage();
    }
    final item = matches.first;
    if (table == 'awareness_media_items') {
      return AwarenessPublicPage(
        initialCategory: category,
        initialRecordId: recordId,
      );
    }
    return PublicRecordsPage(
      table: table,
      title: item.$2,
      accent: item.$4,
      icon: item.$3,
      initialCategory: category,
      initialRecordId: recordId,
    );
  }
}

String _publicShareUrl({required String table, String? category, String? recordId}) {
  final base = Uri.base;
  return base.replace(
    queryParameters: {
      'share_table': table,
      if (category != null && category.isNotEmpty) 'share_category': category,
      if (recordId != null && recordId.isNotEmpty) 'share_record': recordId,
    },
  ).toString();
}

Future<void> _copyPublicShareLink(BuildContext context, String url) async {
  await Clipboard.setData(ClipboardData(text: url));
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('คัดลอกลิงก์สำหรับแชร์แล้ว')),
    );
  }
}

class PublicPortalPage extends StatefulWidget {
  const PublicPortalPage({super.key});

  @override
  State<PublicPortalPage> createState() => _PublicPortalPageState();
}

class _PublicPortalPageState extends State<PublicPortalPage> {
  int? visitCount;
  bool visitCountLoading = true;

  @override
  void initState() {
    super.initState();
    _recordVisitAndLoadCount();
  }

  Future<void> _recordVisitAndLoadCount() async {
    try {
      final result = await Supabase.instance.client.rpc('record_public_portal_visit');
      if (!mounted) return;
      setState(() {
        visitCount = (result as num).toInt();
        visitCountLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => visitCountLoading = false);
    }
  }

  static const items = <(String, String, IconData, Color)>[
    ('learning_resources', 'แหล่งเรียนรู้', Icons.menu_book_rounded, Color(0xFF16A765)),
    ('local_wisdom', 'ภูมิปัญญาท้องถิ่น', Icons.eco_rounded, Color(0xFF00A6A0)),
    ('local_scholars', 'ประวัติชาวบ้าน', Icons.person_rounded, Color(0xFF7652C8)),
    ('community_book_houses', 'บ้านหนังสือชุมชน', Icons.home_work_rounded, Color(0xFF2789D8)),
    ('subdistrict_learning_centers', 'ศกร.ระดับตำบล', Icons.location_city_rounded, Color(0xFF5365C9)),
    ('tourist_attractions', 'แหล่งท่องเที่ยวในตำบล', Icons.photo_camera_rounded, Color(0xFFE94D83)),
    ('traditional_foods', 'อาหาร/ขนมโบราณในชุมชน', Icons.restaurant_rounded, Color(0xFFE99A27)),
    ('village_book_corners', 'มุมหนังสือหมู่บ้าน', Icons.local_library_rounded, Color(0xFF8752C7)),
    ('public_library_items', 'ห้องสมุดประชาชนอำเภอหนองจิก', Icons.local_library_rounded, Color(0xFF168B9A)),
    ('mobile_market_libraries', 'ห้องสมุดเคลื่อนที่สำหรับชาวตลาด', Icons.storefront_rounded, Color(0xFFB7791F)),
    ('awareness_media_items', 'สารสร้างการรับรู้', Icons.campaign_rounded, Color(0xFF9B55D4)),
    ('community_career_projects', 'โครงการพัฒนาอาชีพชุมชน', Icons.handyman_rounded, Color(0xFF008F87)),
    ('activity_reports', 'รายงานผลกิจกรรม', Icons.assessment_rounded, Color(0xFFB34CC4)),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF073747),
    appBar: AppBar(
      title: const Text('คลังความรู้สำหรับประชาชนและผู้เรียน', style: TextStyle(fontWeight: FontWeight.w900)),
      backgroundColor: const Color(0xFF082653), foregroundColor: Colors.white,
      elevation: 0,
      leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => Navigator.pop(context)),
      actions: [
        if (!visitCountLoading && visitCount != null)
          Padding(padding: const EdgeInsets.only(right: 16), child: Center(child: Text('ผู้เข้าชม ${visitCount!} ครั้ง', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)))),
      ],
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1500),
        child: LayoutBuilder(builder: (context, constraints) {
          final desktop = constraints.maxWidth >= 1000;
          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF061A38), Color(0xFF0B356B), Color(0xFF174B83)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFD8B75A), width: 1.4),
                  boxShadow: [BoxShadow(color: const Color(0xFF071B38).withOpacity(.35), blurRadius: 20, offset: const Offset(0, 8))],
                ),
                child: Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5), decoration: BoxDecoration(color: Colors.white.withOpacity(.17), borderRadius: BorderRadius.circular(30)), child: const Text('NONGCHIK LEARNING HUB', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1))),
                    const SizedBox(height: 10),
                    Stack(
                      children: [
                        Text(
                          'ยินดีต้อนรับสู่คลังความรู้และแหล่งเรียนรู้หนองจิก\nศูนย์ส่งเสริมการเรียนรู้ระดับอำเภอหนองจิก',
                          style: TextStyle(
                            foreground: Paint()
                              ..style = PaintingStyle.stroke
                              ..strokeWidth = 1.35
                              ..strokeJoin = StrokeJoin.round
                              ..color = const Color(0xFFE7C77A),
                            fontSize: 24,
                            height: 1.2,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const Text(
                          'ยินดีต้อนรับสู่คลังความรู้และแหล่งเรียนรู้หนองจิก\nศูนย์ส่งเสริมการเรียนรู้ระดับอำเภอหนองจิก',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            height: 1.2,
                            fontWeight: FontWeight.w900,
                            shadows: [
                              Shadow(
                                color: Color(0x665B3A00),
                                blurRadius: 5,
                                offset: Offset(1, 2),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text('แหล่งเรียนรู้ ข่าวสาร และเรื่องราวดี ๆ เพื่อทุกคนในชุมชน', style: TextStyle(color: Colors.white.withOpacity(.93), fontSize: 12, height: 1.4)),
                  ])),
                  const SizedBox(width: 12),
                  Container(width: 72, height: 72, decoration: BoxDecoration(color: Colors.white.withOpacity(.16), shape: BoxShape.circle, border: Border.all(color: Colors.white.withOpacity(.3))), child: const Icon(Icons.auto_stories_rounded, color: Colors.white, size: 39)),
                ]),
              ),
              const SizedBox(height: 18),
              if (desktop)
                SizedBox(
                  height: 690,
                  child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Expanded(child: _AwarenessDashboardFeed()),
                    const SizedBox(width: 16),
                    Expanded(child: _YoutubeDashboardFeed()),
                  ]),
                )
              else ...[
                SizedBox(height: 620, child: _AwarenessDashboardFeed()),
                const SizedBox(height: 18),
                SizedBox(height: 620, child: _YoutubeDashboardFeed()),
              ],
              const SizedBox(height: 18),
              _publicEbookEntry(context),
              const SizedBox(height: 18),
              _publicMapEntry(context),
              const SizedBox(height: 18),
              SizedBox(height: desktop ? 390 : 850, child: _menuPanel()),
              const SizedBox(height: 22),
              const Text('ร่วมประเมินและพัฒนาการเรียนรู้', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Color(0xFFFFD978))),
              const SizedBox(height: 5),
              const Text('แบบประเมินไม่ระบุตัวตน ไม่ต้องเข้าสู่ระบบ', style: TextStyle(fontSize: 12, color: Color(0xFFB9C9DE))),
              const SizedBox(height: 12),
              LayoutBuilder(builder: (context, box) {
                final vertical = box.maxWidth < 620;
                final cards = [
                  _surveyEntry(context, icon: Icons.place_rounded, title: 'ความพึงพอใจต่อแหล่งเรียนรู้', subtitle: 'ประเมินสถานที่ สื่อ ทรัพยากร และการให้บริการ', color: const Color(0xFF168B69), kind: SurveyKind.learningResources),
                  _surveyEntry(context, icon: Icons.apps_rounded, title: 'ความพึงพอใจต่อนวัตกรรม Nongchik Library', subtitle: 'ประเมินการออกแบบ ความง่าย ความเร็ว และประโยชน์ของแอป', color: const Color(0xFF5265C7), kind: SurveyKind.innovation),
                ];
                return vertical ? Column(children: [cards[0], const SizedBox(height: 10), cards[1]]) : Row(children: [Expanded(child: cards[0]), const SizedBox(width: 12), Expanded(child: cards[1])]);
              }),
              const SizedBox(height: 18),
              _buildPortalFooter(),
            ],
          );
        }),
      ),
    ),
  );

  Widget _publicEbookEntry(BuildContext context) => Material(
    color: Colors.transparent,
    borderRadius: BorderRadius.circular(22),
    child: InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const EbookLibraryPage()),
      ),
      child: Ink(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF75451F), Color(0xFFB77A32), Color(0xFFE0B34E)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFFFD978), width: 1.3),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFB78332).withOpacity(.22),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(.18),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withOpacity(.32)),
              ),
              child: const Icon(Icons.auto_stories_rounded, color: Colors.white, size: 31),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ห้องสมุด E-book',
                    style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'เลือกอ่านหนังสืออิเล็กทรอนิกส์ เรียนรู้ได้ทุกที่ ทุกเวลา',
                    style: TextStyle(color: Colors.white, fontSize: 11, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 19),
          ],
        ),
      ),
    ),
  );

  Widget _publicMapEntry(BuildContext context) => Material(
    color: Colors.transparent,
    borderRadius: BorderRadius.circular(22),
    child: InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const MapPage()),
      ),
      child: Ink(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFB91C1C), Color(0xFFE53935), Color(0xFFFF8A80)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFFFD978), width: 1.3),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFE53935).withOpacity(.22),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(.18),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withOpacity(.32)),
              ),
              child: const Icon(Icons.map_rounded, color: Colors.white, size: 31),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'แผนที่แหล่งเรียนรู้และนำทาง',
                    style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'ค้นหาพิกัดสถานที่เรียนรู้ในชุมชน แตะหมุดเพื่อดูรายละเอียดและนำทาง',
                    style: TextStyle(color: Colors.white, fontSize: 11, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 19),
          ],
        ),
      ),
    ),
  );

  Widget _menuPanel() => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Color(0xFF0B2A55), Color(0xFF071B38)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(23),
      border: Border.all(color: const Color(0xFFD8B75A), width: 1.2),
      boxShadow: [BoxShadow(color: const Color(0xFF000000).withOpacity(.24), blurRadius: 18, offset: const Offset(0, 7))]),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(width: 5, height: 27, decoration: BoxDecoration(color: const Color(0xFFD8B75A), borderRadius: BorderRadius.circular(8))),
        const SizedBox(width: 9),
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('หมวดหมู่การเรียนรู้', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFFFFD978))),
          Text('เลือกหัวข้อที่สนใจ', style: TextStyle(fontSize: 11, color: Color(0xFFB9C9DE))),
        ])),
        Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: const Color(0xFF173C68), borderRadius: BorderRadius.circular(20)), child: Text('${items.length} เมนู', style: const TextStyle(color: Color(0xFFFFD978), fontSize: 11, fontWeight: FontWeight.w900))),
      ]),
      const SizedBox(height: 13),
      Expanded(child: LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1000 ? 3 : 2;
        return GridView.builder(
          padding: EdgeInsets.zero,
          physics: const ClampingScrollPhysics(),
          itemCount: items.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 9,
            mainAxisSpacing: 9,
            childAspectRatio: columns == 3 ? 3.05 : 2.85,
          ),
          itemBuilder: (context, index) => _PublicMenuCard(item: items[index], compact: true),
        );
      })),
    ]),
  );

  Widget _surveyEntry(BuildContext context, {required IconData icon, required String title, required String subtitle, required Color color, required SurveyKind kind}) =>
    Material(
      color: const Color(0xFF102F59),
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SatisfactionSurveyPage(kind: kind))),
        child: Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(colors: [const Color(0xFF153D70), const Color(0xFF0B2A55), color.withOpacity(.18)], begin: Alignment.topLeft, end: Alignment.bottomRight),
            border: Border.all(color: const Color(0xFFD8B75A), width: 1.1),
            boxShadow: [BoxShadow(color: color.withOpacity(.10), blurRadius: 16, offset: const Offset(0, 7))],
          ),
          child: Row(children: [
            Container(width: 54, height: 54, decoration: BoxDecoration(
              gradient: LinearGradient(colors: [color, color.withOpacity(.72)], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(17),
              boxShadow: [BoxShadow(color: color.withOpacity(.22), blurRadius: 10, offset: const Offset(0, 4))],
            ), child: Icon(icon, color: Colors.white, size: 28)),
            const SizedBox(width: 13),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: TextStyle(fontWeight: FontWeight.w900, color: const Color(0xFFFFD978), fontSize: 14)),
              const SizedBox(height: 5),
              Text(subtitle, style: const TextStyle(fontSize: 11, color: Color(0xFFD5E2F2), height: 1.4)),
              const SizedBox(height: 7),
              Text('เริ่มทำแบบประเมิน  ›', style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w900)),
            ])),
          ]),
        ),
      ),
    );

  Widget _buildPortalFooter() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 22),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF061A38), Color(0xFF0B356B), Color(0xFF173F75)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(24),
      boxShadow: [BoxShadow(color: const Color(0xFFFFD978).withOpacity(.16), blurRadius: 20, offset: const Offset(0, 8))],
    ),
    child: Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.groups_rounded, color: Colors.white, size: 27),
        const SizedBox(width: 10),
        const Text('สถิติการเข้าชมคลังความรู้', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
      ]),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(color: Colors.white.withOpacity(.14), borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white.withOpacity(.22))),
        child: Column(children: [
          Text(visitCountLoading ? 'กำลังโหลด' : (visitCount == null ? '—' : visitCount!.toString()), style: const TextStyle(color: Colors.white, fontSize: 34, height: 1.1, fontWeight: FontWeight.w900, letterSpacing: 1)),
          const SizedBox(height: 3),
          Text('จำนวนครั้งที่เข้าชมเว็บไซต์', style: TextStyle(color: Colors.white.withOpacity(.9), fontSize: 12, fontWeight: FontWeight.w600)),
        ]),
      ),
      const SizedBox(height: 18),
      Container(height: 1, color: Colors.white.withOpacity(.22)),
      const SizedBox(height: 14),
      const Text('ผู้พัฒนาระบบ', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
      const SizedBox(height: 4),
      const Text('นายหับดี ยูโซะ', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
      const SizedBox(height: 3),
      const Text('ตำแหน่ง ครู', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
      const SizedBox(height: 5),
      const Text('นางสาวลัดดาวัลย์ มีชนะ', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
      const Text('ตำแหน่ง บรรณารักษ์ชำนาญการพิเศษ', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500)),
      const SizedBox(height: 4),
      const Text('นางสาวไซเราะ จะปะกิยา', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
      const Text('ตำแหน่ง ผู้อำนวยการชำนาญการพิเศษ', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500)),
      const SizedBox(height: 8),
      Text('คลังความรู้เพื่อการเรียนรู้ตลอดชีวิตของชุมชน', textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withOpacity(.72), fontSize: 10)),
    ]),
  );

  static Widget _heroPill(IconData icon, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(color: Colors.white.withOpacity(.16), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withOpacity(.22))),
    child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, color: Colors.white, size: 14), const SizedBox(width: 5), Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700))]),
  );
}

class _PublicMenuCard extends StatelessWidget {
  final (String, String, IconData, Color) item;
  final bool compact;
  const _PublicMenuCard({required this.item, this.compact = false});
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    borderRadius: BorderRadius.circular(22),
    elevation: 0,
    child: InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => item.$1 == 'ebooks' ? const EbookLibraryPage() : item.$1 == 'awareness_media_items' ? const AwarenessPublicPage() : PublicRecordsPage(table: item.$1, title: item.$2, accent: item.$4, icon: item.$3))),
      child: Ink(
        padding: EdgeInsets.all(compact ? 6 : 9),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [item.$4, Color.lerp(item.$4, const Color(0xFF172B4D), .16)!],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white.withOpacity(.72), width: 1.2),
          boxShadow: [
            BoxShadow(color: item.$4.withOpacity(.24), blurRadius: 15, offset: const Offset(0, 6)),
            BoxShadow(color: Colors.white.withOpacity(.28), blurRadius: 1, offset: const Offset(-1, -1)),
          ],
        ),
        child: Row(children: [
          Container(
            width: compact ? 34 : 42, height: compact ? 34 : 42,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.22),
              borderRadius: BorderRadius.circular(compact ? 11 : 14),
              border: Border.all(color: Colors.white.withOpacity(.30)),
            ),
            child: Icon(item.$3, color: Colors.white, size: compact ? 19 : 23),
          ),
          SizedBox(width: compact ? 6 : 8),
          Expanded(child: Text(item.$2, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w900, fontSize: compact ? 10.5 : 12, height: 1.12, color: Colors.white, shadows: const [Shadow(color: Color(0x33000000), blurRadius: 5, offset: Offset(0, 1))]))),
          Container(
            width: compact ? 20 : 24, height: compact ? 20 : 24,
            decoration: BoxDecoration(color: Colors.white.withOpacity(.22), shape: BoxShape.circle, border: Border.all(color: Colors.white.withOpacity(.24))),
            child: Icon(Icons.arrow_forward_rounded, color: Colors.white, size: compact ? 12 : 14),
          ),
        ]),
      ),
    ),
  );
}


/// หน้าสารสร้างการรับรู้สำหรับประชาชน: แสดงเนื้อหา 7 วันล่าสุด
/// และแยกเนื้อหาเก่าไว้ในคลังย้อนหลัง โดยไม่ลบข้อมูลจากฐานข้อมูล
class AwarenessPublicPage extends StatefulWidget {
  final String? initialCategory;
  final String? initialRecordId;
  const AwarenessPublicPage({super.key, this.initialCategory, this.initialRecordId});
  @override
  State<AwarenessPublicPage> createState() => _AwarenessPublicPageState();
}

class _AwarenessPublicPageState extends State<AwarenessPublicPage> {
  final SupabaseClient _client = Supabase.instance.client;
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];
  String _selectedCategory = 'ทั้งหมด';
  bool _showArchive = false;
  bool _openedSharedRecord = false;

  static const Color _accent = Color(0xFFE0B84F);

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory ?? 'ทั้งหมด';
    VisitorAnalyticsService.recordTopic('awareness_media_items');
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final result = await _client.from('public_awareness_media_items')
          .select('id,data').order('created_at', ascending: false);
      final parsed = <Map<String, dynamic>>[];
      for (final row in result) {
        final raw = row['data'];
        if (raw is Map) {
          parsed.add({...Map<String, dynamic>.from(raw), 'id': row['id']});
        }
      }
      if (!mounted) return;
      setState(() { _items = parsed; _loading = false; });
      _openSharedAwarenessRecord();
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  void _openSharedAwarenessRecord() {
    final id = widget.initialRecordId;
    if (_openedSharedRecord || id == null || id.isEmpty || !mounted) return;
    final matches = _items.where((e) => e['id']?.toString() == id);
    if (matches.isEmpty) return;
    _openedSharedRecord = true;
    final row = matches.first;
    final title = row['title']?.toString().trim().isNotEmpty == true
        ? row['title'].toString() : 'สารสร้างการรับรู้';
    VisitorAnalyticsService.recordItem(topicKey: 'awareness_media_items', itemId: id, itemTitle: title);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) showDialog<void>(
        context: context,
        builder: (_) => _PublicRecordDialog(
          title: title, menuTitle: 'สารสร้างการรับรู้', row: row,
          accent: _accent, shareTable: 'awareness_media_items',
        ),
      );
    });
  }

  DateTime _dateOf(Map<String, dynamic> item) {
    final value = DateTime.tryParse(item['created_at']?.toString() ?? '');
    return (value ?? DateTime.now()).toLocal();
  }

  bool _isRecent(Map<String, dynamic> item) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = today.subtract(const Duration(days: 6));
    final date = _dateOf(item);
    final day = DateTime(date.year, date.month, date.day);
    return !day.isBefore(start) && !day.isAfter(today);
  }

  List<String> get _categories {
    final values = _items.map((e) => e['category']?.toString().trim() ?? '')
        .where((e) => e.isNotEmpty).toSet().toList()..sort();
    return ['ทั้งหมด', ...values];
  }

  String _dateLabel(DateTime date) {
    const months = ['ม.ค.','ก.พ.','มี.ค.','เม.ย.','พ.ค.','มิ.ย.','ก.ค.','ส.ค.','ก.ย.','ต.ค.','พ.ย.','ธ.ค.'];
    return '${date.day} ${months[date.month - 1]} ${date.year + 543}';
  }

  @override
  Widget build(BuildContext context) {
    final source = _items.where((e) => _showArchive ? !_isRecent(e) : _isRecent(e)).where((e) => _selectedCategory == 'ทั้งหมด' || (e['category']?.toString() ?? '') == _selectedCategory).toList();
    final wide = MediaQuery.sizeOf(context).width >= 760;
    return Scaffold(
      backgroundColor: const Color(0xFF073747),
      appBar: AppBar(
        title: const Text('สารสร้างการรับรู้', style: TextStyle(fontWeight: FontWeight.w900)),
        foregroundColor: Colors.white, elevation: 0,
        flexibleSpace: Container(decoration: const BoxDecoration(gradient: LinearGradient(colors: [_accent, Color(0xFF6554C9)]))),
        actions: [
          IconButton(
            onPressed: () => _copyPublicShareLink(
              context,
              _publicShareUrl(table: 'awareness_media_items', category: _selectedCategory == 'ทั้งหมด' ? null : _selectedCategory),
            ),
            tooltip: 'แชร์หมวดหมู่นี้',
            icon: const Icon(Icons.share_rounded),
          ),
          IconButton(onPressed: _load, tooltip: 'รีเฟรช', icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: _loading ? const Center(child: CircularProgressIndicator()) : _error != null
        ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('ไม่สามารถโหลดสารสร้างการรับรู้ได้\n$_error', textAlign: TextAlign.center)))
        : wide
          ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 250, child: _sidebar()),
              Expanded(child: _content(source)),
            ])
          : Column(children: [
              SizedBox(height: 116, child: _sidebar(horizontal: true)),
              Expanded(child: _content(source)),
            ]),
    );
  }

  Widget _sidebar({bool horizontal = false}) {
    final children = [
      const Padding(padding: EdgeInsets.fromLTRB(16, 18, 12, 10), child: Text('หมวดหมู่สารสร้างการรับรู้', style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF35445B), fontSize: 14))),
      ..._categories.map((category) {
        final selected = category == _selectedCategory;
        final count = _items.where((e) => category == 'ทั้งหมด' || (e['category']?.toString() ?? '') == category).length;
        return Padding(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3), child: Material(
          color: selected ? _accent.withOpacity(.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(borderRadius: BorderRadius.circular(12), onTap: () => setState(() => _selectedCategory = category),
            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 12), child: Row(children: [
              Icon(category == 'ทั้งหมด' ? Icons.grid_view_rounded : Icons.folder_open_rounded, size: 18, color: selected ? _accent : Colors.blueGrey),
              const SizedBox(width: 9), Expanded(child: Text(category, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: selected ? FontWeight.w900 : FontWeight.w600, color: selected ? _accent : const Color(0xFF48566A), fontSize: 12))),
              Text('$count', style: TextStyle(fontSize: 11, color: selected ? _accent : Colors.blueGrey)),
            ])),
          ),
        ));
      }),
    ];
    if (horizontal) return Container(color: Colors.white, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8), children: [
      ..._categories.map((category) {
        final selected = category == _selectedCategory;
        return Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: ChoiceChip(label: Text(category), selected: selected, onSelected: (_) => setState(() => _selectedCategory = category), selectedColor: _accent.withOpacity(.16), labelStyle: TextStyle(color: selected ? _accent : const Color(0xFF48566A), fontWeight: FontWeight.w700)));
      }),
    ]));
    return Container(color: Colors.white, child: ListView(padding: EdgeInsets.zero, children: children));
  }

  void _showAwarenessImage(BuildContext context, String photoId) {
    final imageUrl = '$_publicSupabaseUrl/functions/v1/drive-image?file_id=${Uri.encodeQueryComponent(photoId)}';
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 0.7,
                maxScale: 5,
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  headers: {'apikey': _publicSupabaseKey, 'Authorization': 'Bearer $_publicSupabaseKey'},
                  errorBuilder: (_, __, ___) => const Padding(
                    padding: EdgeInsets.all(30),
                    child: Icon(Icons.broken_image_outlined, color: Colors.white, size: 56),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              right: 0,
              child: IconButton(
                tooltip: 'ปิดภาพ',
                onPressed: () => Navigator.of(dialogContext).pop(),
                icon: const Icon(Icons.close_rounded, color: Colors.white, size: 30),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(List<Map<String, dynamic>> records) {
    final recentCount = _items.where(_isRecent).length;
    final archiveCount = _items.length - recentCount;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.fromLTRB(20, 18, 20, 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(_showArchive ? 'คลังสารสร้างการรับรู้ย้อนหลัง' : 'สารสร้างการรับรู้ 7 วันล่าสุด', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: Color(0xFF26364C))),
        const SizedBox(height: 5),
        Text(_showArchive ? 'รายการที่เผยแพร่ก่อนช่วง 7 วันล่าสุด • $archiveCount รายการ' : 'แสดงรายการตั้งแต่วันนี้ย้อนหลัง 6 วัน • $recentCount รายการ', style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 12)),
        const SizedBox(height: 12),
        Wrap(spacing: 8, children: [
          ChoiceChip(label: Text('7 วันล่าสุด ($recentCount)'), selected: !_showArchive, onSelected: (_) => setState(() => _showArchive = false), selectedColor: _accent.withOpacity(.16)),
          ChoiceChip(label: Text('ดูย้อนหลัง ($archiveCount)'), selected: _showArchive, onSelected: (_) => setState(() => _showArchive = true), selectedColor: _accent.withOpacity(.16)),
        ]),
      ])),
      Expanded(child: records.isEmpty
        ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_showArchive ? 'ยังไม่มีสารสร้างการรับรู้ย้อนหลังในหมวดหมู่นี้' : 'ยังไม่มีสารสร้างการรับรู้ในช่วง 7 วันล่าสุด', textAlign: TextAlign.center, style: TextStyle(color: Colors.blueGrey.shade500, fontWeight: FontWeight.w600))))
        : ListView.separated(padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), itemCount: records.length, separatorBuilder: (_, __) => const SizedBox(height: 11), itemBuilder: (context, index) {
            final item = records[index];
            final title = (item['title']?.toString().trim().isNotEmpty ?? false) ? item['title'].toString() : 'สารสร้างการรับรู้';
            final desc = item['description']?.toString() ?? '';
            final date = _dateOf(item);
            final photos = item['photo_drive_ids'] is List ? (item['photo_drive_ids'] as List).length : 0;
            final photoId = item['photo_drive_ids'] is List && (item['photo_drive_ids'] as List).isNotEmpty
                ? (item['photo_drive_ids'] as List).first.toString().trim()
                : null;
            final docs = item['document_drive_ids'] is List ? (item['document_drive_ids'] as List).length : 0;
            return Card(color: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17), side: BorderSide(color: _accent.withOpacity(.18))), child: InkWell(borderRadius: BorderRadius.circular(17), onTap: () { VisitorAnalyticsService.recordItem(topicKey: 'awareness_media_items', itemId: item['id']?.toString() ?? '', itemTitle: title); showDialog<void>(context: context, builder: (_) => _PublicRecordDialog(title: title, menuTitle: 'สารสร้างการรับรู้', row: item, accent: _accent, shareTable: 'awareness_media_items')); }, child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (photoId != null && photoId.isNotEmpty) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: () => _showAwarenessImage(context, photoId),
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          width: 190,
                          height: 132,
                          color: const Color(0xFFF1F3F6),
                          alignment: Alignment.center,
                          child: Image.network(
                            '$_publicSupabaseUrl/functions/v1/drive-image?file_id=${Uri.encodeQueryComponent(photoId)}&thumb=1&size=480',
                            width: 190,
                            height: 132,
                            cacheWidth: 380,
                            cacheHeight: 264,
                            fit: BoxFit.cover,
                            headers: {'apikey': _publicSupabaseKey, 'Authorization': 'Bearer $_publicSupabaseKey'},
                            errorBuilder: (_, __, ___) => const SizedBox(
                              width: 190, height: 132,
                              child: Center(child: Icon(Icons.image_not_supported_outlined, color: Colors.blueGrey, size: 30)),
                            ),
                          ),
                        ),
                        Container(
                          margin: const EdgeInsets.all(7),
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
                          child: const Icon(Icons.zoom_in, color: Colors.white, size: 18),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Row(children: [Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: _accent.withOpacity(.10), borderRadius: BorderRadius.circular(20)), child: Text(item['category']?.toString().isNotEmpty == true ? item['category'].toString() : 'ข่าวประชาสัมพันธ์', style: const TextStyle(color: _accent, fontSize: 11, fontWeight: FontWeight.w800))), const Spacer(), Text(_dateLabel(date), style: TextStyle(color: Colors.blueGrey.shade500, fontSize: 11))]),
              const SizedBox(height: 9), Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF29374A))),
              if (desc.isNotEmpty) ...[const SizedBox(height: 6), Text(desc, maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(height: 1.45, color: Colors.blueGrey.shade700, fontSize: 13))],
              const SizedBox(height: 10), Row(children: [if (photos > 0) const Icon(Icons.image_outlined, size: 16, color: _accent), if (photos > 0) Text(' $photos รูป  ', style: const TextStyle(fontSize: 11, color: Colors.blueGrey)), if (docs > 0) const Icon(Icons.attach_file_rounded, size: 15, color: _accent), if (docs > 0) Text(' $docs เอกสาร', style: const TextStyle(fontSize: 11, color: Colors.blueGrey)), const Spacer(), const Text('อ่านเพิ่มเติม', style: TextStyle(color: _accent, fontWeight: FontWeight.w800, fontSize: 11)), const Icon(Icons.chevron_right_rounded, color: _accent, size: 18)]),
            ]))));
          })),
    ]);
  }
}


/// คลังวิดีโอจากข้อมูลที่ Admin อนุมัติและเผยแพร่ผ่าน public views เท่านั้น
class _YoutubeDashboardFeed extends StatefulWidget {
  @override
  State<_YoutubeDashboardFeed> createState() => _YoutubeDashboardFeedState();
}

class _YoutubeDashboardFeedState extends State<_YoutubeDashboardFeed> {
  final SupabaseClient _client = Supabase.instance.client;
  bool _loading = true;
  bool _archive = false;
  String? _error;
  final List<String> _sourceErrors = [];
  List<Map<String, dynamic>> _videos = [];
  static const sources = <(String, String)>[
    ('learning_resources', 'แหล่งเรียนรู้'), ('local_wisdom', 'ภูมิปัญญาท้องถิ่น'),
    ('local_scholars', 'ประวัติชาวบ้าน'), ('community_book_houses', 'บ้านหนังสือชุมชน'),
    ('subdistrict_learning_centers', 'ศกร.ระดับตำบล'), ('tourist_attractions', 'แหล่งท่องเที่ยวในตำบล'),
    ('traditional_foods', 'อาหาร/ขนมโบราณในชุมชน'), ('village_book_corners', 'มุมหนังสือหมู่บ้าน'),
    ('community_career_projects', 'โครงการพัฒนาศูนย์ฝึกอาชีพชุมชน'),
  ];

  @override
  void initState() { super.initState(); _load(); }

  DateTime _dateOf(Map<String, dynamic> video) =>
      DateTime.tryParse(video['created_at']?.toString() ?? '')?.toLocal() ?? DateTime.now();

  bool _isRecent(Map<String, dynamic> video) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final first = today.subtract(const Duration(days: 6));
    final d = _dateOf(video);
    final day = DateTime(d.year, d.month, d.day);
    return !day.isBefore(first) && !day.isAfter(today);
  }

  String _dateLabel(DateTime date) {
    const months = ['ม.ค.','ก.พ.','มี.ค.','เม.ย.','พ.ค.','มิ.ย.','ก.ค.','ส.ค.','ก.ย.','ต.ค.','พ.ย.','ธ.ค.'];
    return '${date.day} ${months[date.month - 1]} ${date.year + 543}';
  }

  String? _videoId(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return null;
    if (uri.host == 'youtu.be') return uri.pathSegments.isEmpty ? null : uri.pathSegments.first;
    if (uri.host.contains('youtube.com')) {
      if (uri.path == '/watch') return uri.queryParameters['v'];
      if (uri.pathSegments.length >= 2 && {'embed', 'shorts', 'live'}.contains(uri.pathSegments.first)) return uri.pathSegments[1];
    }
    return null;
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; _sourceErrors.clear(); });
    try {
      final gathered = <Map<String, dynamic>>[];
      for (final source in sources) {
        try {
          final rows = await _client.from('public_${source.$1}').select('data,created_at');
          for (final row in rows) {
            final data = row['data'];
            if (data is! Map) continue;
            final record = Map<String, dynamic>.from(data);
            final links = record['youtube_links'];
            if (links is! List) continue;
            final heading = ['name', 'title', 'project_title', 'activity_name', 'course_name']
                .map((k) => record[k]?.toString().trim() ?? '').firstWhere((v) => v.isNotEmpty, orElse: () => source.$2);
            for (final link in links) {
              if (link is! Map) continue;
              final title = link['title']?.toString().trim() ?? '';
              final url = link['url']?.toString().trim() ?? '';
              final uri = Uri.tryParse(url);
              final id = _videoId(url);
              if (title.isEmpty || id == null || uri == null || !{'http', 'https'}.contains(uri.scheme)) continue;
              gathered.add({'title': title, 'url': url, 'video_id': id, 'category': source.$2, 'record_title': heading, 'created_at': row['created_at']});
            }
          }
        } catch (e) { _sourceErrors.add('${source.$1}: $e'); }
      }
      gathered.sort((a,b) => _dateOf(b).compareTo(_dateOf(a)));
      if (!mounted) return;
      setState(() { _videos = gathered; _loading = false; if (gathered.isEmpty && _sourceErrors.isNotEmpty) _error = 'อ่านข้อมูลวิดีโอจาก Supabase ไม่สำเร็จ กรุณาตรวจสอบ SQL Public View\n${_sourceErrors.take(3).join('\n')}'; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final recentCount = _videos.where(_isRecent).length;
    final visible = _videos.where((v) => _archive ? !_isRecent(v) : _isRecent(v)).toList();
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(23), border: Border.all(color: const Color(0xFFD8B75A), width: 1.2)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(padding: const EdgeInsets.all(17), decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFFB91C1C), Color(0xFF7F1D1D)]), borderRadius: BorderRadius.vertical(top: Radius.circular(22))), child: const Row(children: [Icon(Icons.smart_display_rounded, color: Colors.white, size: 25), SizedBox(width: 10), Expanded(child: Text('คลังวิดีโอ YouTube', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900))), Text('รับชม', style: TextStyle(color: Colors.white70, fontSize: 11))])),
        Padding(padding: const EdgeInsets.fromLTRB(12, 9, 12, 2), child: Wrap(spacing: 7, children: [
          ChoiceChip(label: Text('7 วันล่าสุด ($recentCount)'), selected: !_archive, onSelected: (_) => setState(() => _archive = false), selectedColor: const Color(0xFFFFE8E6), labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF9F1D1D))),
          ChoiceChip(label: Text('ดูย้อนหลัง (${_videos.length - recentCount})'), selected: _archive, onSelected: (_) => setState(() => _archive = true), selectedColor: const Color(0xFFFFE8E6), labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF9F1D1D))),
          IconButton(onPressed: _load, tooltip: 'รีเฟรช', icon: const Icon(Icons.refresh_rounded, color: Color(0xFFB91C1C), size: 20)),
        ])),
        Expanded(child: _loading ? const Center(child: CircularProgressIndicator()) : _error != null ? Center(child: Text('โหลดวิดีโอไม่สำเร็จ\n$_error', textAlign: TextAlign.center)) : visible.isEmpty ? Center(child: Padding(padding: const EdgeInsets.all(20), child: Text(_archive ? 'ยังไม่มีวิดีโอย้อนหลัง' : 'ยังไม่มีวิดีโอในช่วง 7 วันล่าสุด', textAlign: TextAlign.center, style: const TextStyle(color: Colors.blueGrey)))) : ListView.separated(padding: const EdgeInsets.all(12), itemCount: visible.length, separatorBuilder: (_, __) => const Divider(height: 1), itemBuilder: (context, i) {
          final video = visible[i];
          final thumb = 'https://img.youtube.com/vi/${video['video_id']}/hqdefault.jpg';
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
            leading: ClipRRect(borderRadius: BorderRadius.circular(9), child: SizedBox(width: 120, height: 68, child: Stack(fit: StackFit.expand, children: [
              Image.network(thumb, fit: BoxFit.cover, cacheWidth: 240, cacheHeight: 136, errorBuilder: (_, __, ___) => Container(color: const Color(0xFFFFE8E6), child: const Icon(Icons.ondemand_video_rounded, color: Color(0xFFE62117), size: 30))),
              const Center(child: Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 29)),
            ]))),
            title: Text(video['title'], maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF26364C))),
            subtitle: Text('${video['category']} • ${video['record_title']}\n${_dateLabel(_dateOf(video))}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10)),
            isThreeLine: true,
            trailing: const Icon(Icons.open_in_new_rounded, color: Color(0xFFE62117), size: 18),
            onTap: () async { final uri = Uri.parse(video['url']); await launchUrl(uri, mode: LaunchMode.externalApplication); },
          );
        })),
      ]),
    );
  }
}

/// แผงข่าวประชาสัมพันธ์บนหน้าแรก แสดงรายการที่เผยแพร่แล้วใน 7 วันล่าสุด
/// และสามารถสลับไปดูรายการย้อนหลังทั้งหมดได้
class _AwarenessDashboardFeed extends StatefulWidget {
  @override
  State<_AwarenessDashboardFeed> createState() => _AwarenessDashboardFeedState();
}

class _AwarenessDashboardFeedState extends State<_AwarenessDashboardFeed> {
  final SupabaseClient _client = Supabase.instance.client;
  bool _loading = true;
  bool _archive = false;
  String? _error;
  List<Map<String, dynamic>> _items = [];
  static const Color _accent = Color(0xFFE0B84F);

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final result = await _client.from('public_awareness_media_items')
          .select('id,data').order('created_at', ascending: false);
      final rows = <Map<String, dynamic>>[];
      for (final row in result) {
        final raw = row['data'];
        if (raw is Map) rows.add(Map<String, dynamic>.from(raw));
      }
      if (!mounted) return;
      setState(() { _items = rows; _loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  DateTime _date(Map<String, dynamic> row) =>
      (DateTime.tryParse(row['created_at']?.toString() ?? '') ?? DateTime.now()).toLocal();

  bool _recent(Map<String, dynamic> row) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final firstDay = today.subtract(const Duration(days: 6));
    final date = _date(row);
    final day = DateTime(date.year, date.month, date.day);
    return !day.isBefore(firstDay) && !day.isAfter(today);
  }

  String _dateText(DateTime date) {
    const months = ['ม.ค.','ก.พ.','มี.ค.','เม.ย.','พ.ค.','มิ.ย.','ก.ค.','ส.ค.','ก.ย.','ต.ค.','พ.ย.','ธ.ค.'];
    return '${date.day} ${months[date.month - 1]} ${date.year + 543}';
  }

  @override
  Widget build(BuildContext context) {
    final recentCount = _items.where(_recent).length;
    final records = _items.where((row) => _archive ? !_recent(row) : _recent(row)).toList();
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF0B2A55), Color(0xFF071B38)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: const Color(0xFFD8B75A), width: 1.2),
        boxShadow: [BoxShadow(color: const Color(0xFF000000).withOpacity(.24), blurRadius: 18, offset: const Offset(0, 7))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.fromLTRB(17, 15, 13, 12), child: Row(children: [
          Container(width: 43, height: 43, decoration: BoxDecoration(gradient: const LinearGradient(colors: [_accent, Color(0xFF6554C9)]), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.campaign_rounded, color: Colors.white, size: 24)),
          const SizedBox(width: 11),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('สารสร้างการรับรู้', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFFFFD978))),
            Text('ข่าวสารและกิจกรรมล่าสุดของเรา', style: TextStyle(fontSize: 11, color: Color(0xFFB9C9DE))),
          ])),
          IconButton(onPressed: _load, tooltip: 'รีเฟรช', icon: const Icon(Icons.refresh_rounded, color: _accent)),
        ])),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Wrap(spacing: 7, runSpacing: 7, children: [
          ChoiceChip(label: Text('7 วันล่าสุด ($recentCount)'), selected: !_archive, onSelected: (_) => setState(() => _archive = false), selectedColor: const Color(0xFFB78A2C), labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFFFFE8A6))),
          ChoiceChip(label: Text('ดูย้อนหลัง (${_items.length - recentCount})'), selected: _archive, onSelected: (_) => setState(() => _archive = true), selectedColor: const Color(0xFFB78A2C), labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFFFFE8A6))),
        ])),
        const SizedBox(height: 8),
        Expanded(child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
            ? Center(child: Padding(padding: const EdgeInsets.all(18), child: Text('โหลดข่าวไม่สำเร็จ\n$_error', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12))))
            : records.isEmpty
              ? Center(child: Padding(padding: const EdgeInsets.all(20), child: Text(_archive ? 'ยังไม่มีรายการย้อนหลัง' : 'ยังไม่มีข่าวที่เผยแพร่ในช่วง 7 วันล่าสุด', textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFD5E2F2), fontSize: 12))))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(14, 3, 14, 14),
                  itemCount: records.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 9),
                  itemBuilder: (context, index) {
                    final row = records[index];
                    final title = row['title']?.toString().trim().isNotEmpty == true ? row['title'].toString() : 'สารสร้างการรับรู้';
                    final desc = row['description']?.toString() ?? '';
                    final date = _date(row);
                    final photoCount = row['photo_drive_ids'] is List ? (row['photo_drive_ids'] as List).length : 0;
                    final photoId = row['photo_drive_ids'] is List && (row['photo_drive_ids'] as List).isNotEmpty
                        ? (row['photo_drive_ids'] as List).first.toString()
                        : null;
                    return Material(
                      color: index.isEven ? const Color(0xFFEAF2FC) : const Color(0xFFD9E8F8),
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () { VisitorAnalyticsService.recordItem(topicKey: 'awareness_media_items', itemId: row['id']?.toString() ?? '', itemTitle: title); showDialog<void>(context: context, builder: (_) => _PublicRecordDialog(title: title, menuTitle: 'สารสร้างการรับรู้', row: row, accent: _accent, shareTable: 'awareness_media_items')); },
                        child: SizedBox(
                          height: 104,
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: SizedBox(
                                    width: 116,
                                    height: 88,
                                    child: photoId != null
                                        ? Container(
                                            color: Colors.white,
                                            alignment: Alignment.center,
                                            child: Image.network(
                                              '$_publicSupabaseUrl/functions/v1/drive-image?file_id=${Uri.encodeQueryComponent(photoId)}&thumb=1&size=360',
                                              fit: BoxFit.contain,
                                              cacheWidth: 232, cacheHeight: 176,
                                              headers: {'apikey': _publicSupabaseKey, 'Authorization': 'Bearer $_publicSupabaseKey'},
                                              errorBuilder: (_, __, ___) => Container(color: const Color(0xFFECE7F5), child: const Center(child: Icon(Icons.image_not_supported_outlined, color: _accent, size: 27))),
                                            ),
                                          )
                                        : Container(
                                            color: const Color(0xFFEFE8FA),
                                            child: const Center(child: Icon(Icons.campaign_rounded, color: _accent, size: 30)),
                                          ),
                                  ),
                                ),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Row(children: [
                                        Flexible(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                            decoration: BoxDecoration(color: _accent.withOpacity(.11), borderRadius: BorderRadius.circular(16)),
                                            child: Text(row['category']?.toString().trim().isNotEmpty == true ? row['category'].toString() : 'ข่าวประชาสัมพันธ์', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _accent, fontSize: 9, fontWeight: FontWeight.w800)),
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(_dateText(date), style: const TextStyle(color: Color(0xFF8490A0), fontSize: 9)),
                                      ]),
                                      const SizedBox(height: 5),
                                      Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF29374A))),
                                      if (desc.isNotEmpty) ...[
                                        const SizedBox(height: 3),
                                        Text(desc, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(height: 1.25, color: Color(0xFF68778A), fontSize: 10)),
                                      ],
                                      const Spacer(),
                                      Row(children: [
                                        if (photoCount > 0) ...[const Icon(Icons.image_outlined, size: 12, color: _accent), const SizedBox(width: 3), Text('$photoCount ภาพ', style: const TextStyle(fontSize: 9, color: Color(0xFF7C8797)))],
                                        const Spacer(),
                                        const Text('อ่านเพิ่มเติม', style: TextStyle(color: _accent, fontSize: 9, fontWeight: FontWeight.w900)),
                                        const Icon(Icons.chevron_right_rounded, size: 14, color: _accent),
                                      ]),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                )),
      ]),
    );
  }
}

class PublicRecordsPage extends StatefulWidget {
  final String table;
  final String title;
  final Color accent;
  final IconData icon;
  final String? initialCategory;
  final String? initialRecordId;
  const PublicRecordsPage({super.key, required this.table, required this.title, required this.accent, required this.icon, this.initialCategory, this.initialRecordId});
  @override
  State<PublicRecordsPage> createState() => _PublicRecordsPageState();
}

class _PublicRecordsPageState extends State<PublicRecordsPage> {
  final SupabaseClient client = Supabase.instance.client;
  final TextEditingController search = TextEditingController();
  bool loading = true;
  String? error;
  List<Map<String, dynamic>> rows = [];
  String? selectedCategory;
  bool openedSharedRecord = false;

  @override
  void initState() {
    super.initState();
    selectedCategory = widget.initialCategory;
    final topicKey = widget.table;
    VisitorAnalyticsService.recordTopic(topicKey);
    load();
  }
  @override
  void dispose() { search.dispose(); super.dispose(); }

  Future<void> load() async {
    try {
      // Public views expose only records explicitly published by Admin.
      final data = await client.from('public_${widget.table}').select('id,data');
      if (!mounted) return;
      setState(() {
        rows = List<Map<String, dynamic>>.from(data).map((r) => {
          ...Map<String, dynamic>.from(r['data'] as Map),
          'id': r['id'],
        }).toList();
        loading = false;
      });
      _openSharedRecord();
    } catch (e) {
      if (!mounted) return;
      setState(() { error = e.toString(); loading = false; });
    }
  }

  List<String> get categories {
    final values = rows.map((e) => e['category']?.toString().trim() ?? '')
        .where((e) => e.isNotEmpty).toSet().toList()..sort();
    return values;
  }

  void _openSharedRecord() {
    final id = widget.initialRecordId;
    if (openedSharedRecord || id == null || id.isEmpty || !mounted) return;
    final matches = rows.where((e) => e['id']?.toString() == id);
    if (matches.isEmpty) return;
    openedSharedRecord = true;
    final row = matches.first;
    VisitorAnalyticsService.recordItem(topicKey: widget.table, itemId: id, itemTitle: titleOf(row));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) showDialog<void>(
        context: context,
        builder: (_) => _PublicRecordDialog(
          title: titleOf(row), menuTitle: widget.title, row: row,
          accent: widget.accent, shareTable: widget.table,
        ),
      );
    });
  }

  String titleOf(Map<String, dynamic> row) {
    for (final key in ['market_name', 'name', 'title', 'project_title', 'activity_name', 'course_name']) {
      final value = row[key]?.toString().trim() ?? '';
      if (value.isNotEmpty) return value;
    }
    return 'รายการข้อมูล';
  }

  @override
  Widget build(BuildContext context) {
    final query = search.text.trim().toLowerCase();
    final filtered = rows.where((row) =>
      (selectedCategory == null || selectedCategory!.isEmpty || (row['category']?.toString() ?? '') == selectedCategory) &&
      (query.isEmpty || row.values.any((v) => v?.toString().toLowerCase().contains(query) ?? false))
    ).toList();
    Widget content;
    if (loading) { content = const Center(child: CircularProgressIndicator()); }
    else if (error != null) { content = Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('ไม่สามารถโหลดข้อมูลได้\n$error', textAlign: TextAlign.center))); }
    else if (filtered.isEmpty) { content = const Center(child: Text('ยังไม่มีข้อมูลที่ผู้ดูแลระบบอนุญาตให้เผยแพร่')) ; }
    else {
      content = ListView.separated(padding: const EdgeInsets.fromLTRB(16, 0, 16, 20), itemCount: filtered.length, separatorBuilder: (_, __) => const SizedBox(height: 10), itemBuilder: (context, index) {
        final row = filtered[index];
        final subtitle = [row['subdistrict'], row['address'], row['venue'], row['activity_date']].where((v) => v != null && v.toString().isNotEmpty).join(' • ');
        return Card(color: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: widget.accent.withOpacity(.20))), child: ListTile(contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9), leading: Container(width: 46, height: 46, decoration: BoxDecoration(color: widget.accent.withOpacity(.11), borderRadius: BorderRadius.circular(14)), child: Icon(Icons.article_outlined, color: widget.accent)), title: Text(titleOf(row), style: const TextStyle(fontWeight: FontWeight.w800)), subtitle: subtitle.isEmpty ? null : Padding(padding: const EdgeInsets.only(top: 4), child: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis)), trailing: Icon(Icons.chevron_right, color: widget.accent), onTap: () { VisitorAnalyticsService.recordItem(topicKey: widget.table, itemId: row['id']?.toString() ?? '', itemTitle: titleOf(row)); showDialog<void>(context: context, builder: (_) => _PublicRecordDialog(title: titleOf(row), menuTitle: widget.title, row: row, accent: widget.accent, shareTable: widget.table)); }));
      });
    }
    return Scaffold(backgroundColor: const Color(0xFF073747), appBar: AppBar(elevation: 0, foregroundColor: Colors.white, title: Text(widget.title, style: const TextStyle(fontWeight: FontWeight.w800)), flexibleSpace: Container(decoration: BoxDecoration(gradient: LinearGradient(colors: [widget.accent, Color.lerp(widget.accent, const Color(0xFF172B70), .30)!], begin: Alignment.centerLeft, end: Alignment.centerRight))), leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => Navigator.pop(context)), actions: [
      IconButton(onPressed: () => _copyPublicShareLink(context, _publicShareUrl(table: widget.table, category: selectedCategory)), icon: const Icon(Icons.share_rounded), tooltip: 'แชร์หมวดหมู่นี้'),
      IconButton(onPressed: load, icon: const Icon(Icons.refresh_rounded), tooltip: 'รีเฟรช'),
    ]), body: Column(children: [
      Container(margin: const EdgeInsets.fromLTRB(16, 16, 16, 12), padding: const EdgeInsets.all(16), decoration: BoxDecoration(gradient: LinearGradient(colors: [widget.accent.withOpacity(.12), Colors.white], begin: Alignment.centerLeft, end: Alignment.centerRight), borderRadius: BorderRadius.circular(18), border: Border.all(color: widget.accent.withOpacity(.20))), child: Row(children: [Container(width: 46, height: 46, decoration: BoxDecoration(color: widget.accent.withOpacity(.14), borderRadius: BorderRadius.circular(14)), child: Icon(widget.icon, color: widget.accent, size: 26)), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(widget.title, style: TextStyle(color: widget.accent, fontWeight: FontWeight.w900, fontSize: 16)), Text('คลังข้อมูลที่เผยแพร่สำหรับประชาชน', style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 12))]))])),
      if (categories.isNotEmpty)
        SizedBox(height: 48, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 14), children: [
          Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: ChoiceChip(label: const Text('ทั้งหมด'), selected: selectedCategory == null, onSelected: (_) => setState(() => selectedCategory = null))),
          ...categories.map((category) => Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: ChoiceChip(label: Text(category), selected: selectedCategory == category, onSelected: (_) => setState(() => selectedCategory = category)))), 
        ])),
      Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: TextField(controller: search, onChanged: (_) => setState(() {}), decoration: InputDecoration(prefixIcon: Icon(Icons.search, color: widget.accent), hintText: 'ค้นหาข้อมูล', filled: true, fillColor: Colors.white, contentPadding: const EdgeInsets.symmetric(vertical: 15), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: widget.accent.withOpacity(.22))), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: widget.accent, width: 1.6))))),
      Expanded(child: content),
    ]));
  }
}

class _PublicRecordDialog extends StatefulWidget {
  final String title;
  final String menuTitle;
  final Map<String, dynamic> row;
  final Color accent;
  final String shareTable;
  const _PublicRecordDialog({required this.title, required this.menuTitle, required this.row, required this.accent, required this.shareTable});

  @override
  State<_PublicRecordDialog> createState() => _PublicRecordDialogState();
}

class _PublicRecordDialogState extends State<_PublicRecordDialog> {
  bool exporting = false;

  static const _thaiFieldLabels = <String, String>{
    'name':'ชื่อข้อมูล','market_name':'ชื่อตลาด','house_no':'เลขที่','village_no':'หมู่ที่','responsible_first_name':'ชื่อผู้รับผิดชอบ','responsible_last_name':'นามสกุลผู้รับผิดชอบ','responsible_position':'ตำแหน่งผู้รับผิดชอบ','owner_first_name':'ชื่อเจ้าของตลาด','owner_last_name':'นามสกุลเจ้าของตลาด','owner_phone':'เบอร์โทรติดต่อ','owner_line_id':'ID LINE','owner_facebook':'Facebook','owner_tiktok':'TikTok','youtube_url':'ลิงก์ YouTube','title':'ชื่อเรื่อง','project_title':'ชื่อโครงการ','activity_name':'ชื่อกิจกรรม',
    'description':'รายละเอียด','category':'หมวดหมู่','photo_drive_ids':'รูปภาพ','document_drive_ids':'เอกสาร','subdistrict':'ตำบล','address':'ที่อยู่','contact':'ช่องทางติดต่อ',
    'extra_info':'ข้อมูลเพิ่มเติม','latitude':'ละติจูด','longitude':'ลองจิจูด','status':'สถานะ',
    'first_name':'ชื่อ','last_name':'นามสกุล','position':'ตำแหน่ง','contact_phone':'หมายเลขโทรศัพท์',
    'contact_line':'ไลน์','contact_facebook':'เฟซบุ๊ก','contact_tiktok':'ติ๊กต็อก','gender':'เพศ',
    'birth_date':'วันเดือนปีเกิด','education_level':'ระดับการศึกษา','current_occupation':'อาชีพปัจจุบัน',
    'responsible_teacher':'ครูผู้รับผิดชอบ','learning_process':'กระบวนการจัดการเรียนรู้',
    'background_history':'ประวัติความเป็นมา','resource_history':'ประวัติแหล่งเรียนรู้','awards':'รางวัลและผลงาน',
    'building_use':'ลักษณะการใช้ประโยชน์อาคาร','permission_case':'การได้รับอนุญาต','independence':'ความเป็นอิสระ',
    'weekday_hours':'เวลาเปิดให้บริการวันธรรมดา','weekend_hours':'เวลาเปิดให้บริการวันหยุด',
    'opening_days':'วันเปิดให้บริการ','learner_capacity':'รองรับผู้เรียน','parking_capacity':'รองรับที่จอดรถ',
    'internet':'อินเทอร์เน็ต','water_supply':'น้ำประปา','electricity':'ไฟฟ้า','toilet':'ห้องน้ำ',
    'notebook':'คอมพิวเตอร์โน้ตบุ๊ก','desktop':'คอมพิวเตอร์ตั้งโต๊ะ','tv':'โทรทัศน์','tablet':'แท็บเล็ต',
    'projector':'เครื่องฉายภาพ','tables':'โต๊ะ','chairs':'เก้าอี้','course_name':'หลักสูตร',
    'activity_duration':'ระยะเวลา','target_group':'กลุ่มเป้าหมาย','male_count':'ผู้เข้าร่วมชาย (คน)',
    'female_count':'ผู้เข้าร่วมหญิง (คน)','participants_count':'จำนวนผู้เข้าร่วมทั้งหมด (คน)',
    'venue':'สถานที่จัดกิจกรรม','details':'รายละเอียดโครงการ','objectives':'วัตถุประสงค์',
    'outcomes':'ผลการดำเนินงาน','problems':'ปัญหาและอุปสรรค','suggestions':'ข้อเสนอแนะ',
    'activity_date':'วันที่จัดกิจกรรม','activity_type':'ประเภทกิจกรรม','activity_details':'รายละเอียดกิจกรรม',
    'age_min':'อายุต่ำสุด','age_max':'อายุสูงสุด','age_under_15':'อายุต่ำกว่า 15 ปี (คน)',
    'age_15_25':'อายุ 15–25 ปี (คน)','age_26_40':'อายุ 26–40 ปี (คน)',
    'age_41_59':'อายุ 41–59 ปี (คน)','age_60_plus':'อายุ 60 ปีขึ้นไป (คน)',
    'learning_area':'พื้นที่เรียนรู้','food_name':'ชื่ออาหาร/ขนม','ingredients':'วัตถุดิบ',
    'how_to_make':'วิธีทำ','history':'ประวัติ','tourism_type':'ประเภทแหล่งท่องเที่ยว',
    'location':'ที่ตั้ง','phone':'โทรศัพท์','email':'อีเมล','website':'เว็บไซต์',
    'village':'หมู่บ้าน','moo':'หมู่ที่','community':'ชุมชน','type':'ประเภท',
    'organization':'หน่วยงาน','school':'สถานศึกษา','teacher':'ครูผู้รับผิดชอบ',
    'project_name':'ชื่อโครงการ','budget':'งบประมาณ','start_date':'วันที่เริ่มต้น','end_date':'วันที่สิ้นสุด',
    'quantity':'จำนวน','unit':'หน่วย','price':'ราคา','benefits':'ประโยชน์','materials':'วัสดุอุปกรณ์',
    'procedure':'ขั้นตอนการดำเนินงาน','result':'ผลที่ได้รับ','created_at':'วันที่บันทึกข้อมูล',
    'updated_at':'วันที่ปรับปรุงข้อมูล',
  };

  String _thaiLabel(String key) {
    return _thaiFieldLabels[key] ?? _thaiFieldLabels[key.toLowerCase()] ?? 'รายละเอียดเพิ่มเติม';
  }

  String _thaiValue(String key, dynamic value) {
    dynamic decoded = value;
    if (decoded is String) {
      final raw = decoded.trim();
      if ((raw.startsWith('{') && raw.endsWith('}')) ||
          (raw.startsWith('[') && raw.endsWith(']'))) {
        try { decoded = jsonDecode(raw); } catch (_) {}
      }
    }
    String formatOne(dynamic item) {
      if (item is Map) {
        final title = (item['title'] ?? item['name'] ?? item['label'] ?? '').toString().trim();
        final url = (item['url'] ?? item['link'] ?? item['video_url'] ?? '').toString().trim();
        if (title.isNotEmpty || url.isNotEmpty) {
          return [
            if (title.isNotEmpty) 'ชื่อ: $title',
            if (url.isNotEmpty) 'ลิงก์: $url',
          ].join('\\n');
        }
        return const JsonEncoder.withIndent('  ').convert(item);
      }
      if (item is List) {
        return item.map(formatOne).where((e) => e.trim().isNotEmpty).join('\\n\\n');
      }
      return item?.toString() ?? '';
    }
    final text = formatOne(decoded);
    if (key == 'status') {
      return {'approved':'อนุมัติแล้ว','pending':'รอตรวจสอบ','rejected':'ไม่อนุมัติ'}[text] ?? text;
    }
    if (key == 'gender') {
      return {'male':'ชาย','female':'หญิง'}[text] ?? text;
    }
    return text;
  }

  int _knowledgeInt(dynamic value) => value is num ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? 0;

  Map<String, dynamic>? _knowledgeApplication() {
    dynamic raw = widget.row['knowledge_application'];
    if (raw is String && raw.trim().isNotEmpty) {
      try { raw = jsonDecode(raw); } catch (_) { return null; }
    }
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return null;
  }

  Widget _knowledgeApplicationSection() {
    final data = _knowledgeApplication();
    final rawItems = data?['items'];
    if (rawItems is! List || rawItems.isEmpty) return const SizedBox.shrink();
    final items = rawItems.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    if (items.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: widget.accent.withOpacity(.07),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: widget.accent.withOpacity(.28)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('การนำความรู้ไปใช้ (ตั้งแต่สร้างอาชีพถึงพัฒนาสู่วิสาหกิจชุมชน)', style: TextStyle(color: widget.accent, fontWeight: FontWeight.w900, fontSize: 14)),
        const SizedBox(height: 10),
        ...items.map((item) => Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${item['label'] ?? 'รายการ'}', style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF263746))),
            const SizedBox(height: 2),
            Text('ชาย ${_knowledgeInt(item['male'])} คน  •  หญิง ${_knowledgeInt(item['female'])} คน  •  รวม ${item['total'] == null ? _knowledgeInt(item['male']) + _knowledgeInt(item['female']) : _knowledgeInt(item['total'])} คน', style: const TextStyle(color: Color(0xFF465568), fontSize: 13)),
          ]),
        )),
        const Divider(height: 12),
        Text('รวมทั้งหมด ${data?['total'] ?? items.fold<int>(0, (sum, item) => sum + _knowledgeInt(item['total']))} คน', style: TextStyle(color: widget.accent, fontWeight: FontWeight.w900, fontSize: 15)),
      ]),
    );
  }

  List<String> _photoIds() {
    final value = widget.row['photo_drive_ids'];
    if (value is List) return value.map((e) => e is Map ? (e['id'] ?? '').toString() : e.toString()).where((e) => e.isNotEmpty).toList();
    return [];
  }

  Future<void> _export(String type) async {
    if (exporting) return;
    setState(() => exporting = true);
    try {
      if (type == 'pdf') {
        await PublicExportService.exportPdf(widget.menuTitle, widget.title, widget.row);
      } else if (type == 'word') {
        await PublicExportService.exportWord(widget.menuTitle, widget.title, widget.row);
      } else {
        await PublicExportService.exportExcel(widget.menuTitle, widget.title, widget.row);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('จัดทำไฟล์ ${type.toUpperCase()} เรียบร้อยแล้ว')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ส่งออกไฟล์ไม่สำเร็จ: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const excluded = {'id', 'created_by', 'updated_at', 'created_at', 'is_public', 'rejection_reason'};
    final isAwarenessMedia = widget.menuTitle == 'สารสร้างการรับรู้';
    // สารสร้างการรับรู้ใช้ title/category/description โดยตรง ไม่แสดง details
    // ซึ่งเป็นชุดข้อมูลเฉพาะของแบบฟอร์มห้องสมุดประชาชน
    final awarenessExcluded = isAwarenessMedia ? {'details', 'status'} : <String>{};
    final photos = _photoIds();
    final entries = widget.row.entries.where((e) => !excluded.contains(e.key) && e.key != 'details' && !awarenessExcluded.contains(e.key) && !{'photo_drive_ids','photo_paths','certificate_paths','certificate_drive_ids','document_drive_ids','knowledge_application'}.contains(e.key) && e.value != null && e.value.toString().trim().isNotEmpty).toList();
    // รายละเอียดห้องสมุดถูกเก็บเป็น JSON text เพื่อให้ตรงกับคอลัมน์ details ในฐานข้อมูลเดิม
    // แปลงกลับเป็นรายการภาษาไทย แทนการแสดง JSON ดิบ
    if (!isAwarenessMedia) {
      final rawDetails = widget.row['details'];
      Map<String, dynamic> detailMap = {};
      if (rawDetails is Map) detailMap = Map<String, dynamic>.from(rawDetails);
      else if (rawDetails is String && rawDetails.trim().isNotEmpty) {
        try { final decoded = jsonDecode(rawDetails); if (decoded is Map) detailMap = Map<String, dynamic>.from(decoded); } catch (_) {}
      }
      entries.addAll(detailMap.entries.where((e) => e.value != null && e.value.toString().trim().isNotEmpty).map((e) => MapEntry(e.key, e.value)));
    }
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Row(children: [Container(width: 8, height: 28, decoration: BoxDecoration(color: widget.accent, borderRadius: BorderRadius.circular(8))), const SizedBox(width: 10), Expanded(child: Text(widget.title, style: TextStyle(color: widget.accent, fontWeight: FontWeight.w900)))]),
      content: SizedBox(width: 620, child: SingleChildScrollView(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          if (photos.isNotEmpty) ...[
            Text('ภาพประกอบ', style: TextStyle(fontWeight: FontWeight.w800, color: widget.accent)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: photos.map((id) {
              final imageUrl = '$_publicSupabaseUrl/functions/v1/drive-image?file_id=${Uri.encodeQueryComponent(id)}&thumb=1&size=480';
              return ClipRRect(borderRadius: BorderRadius.circular(9), child: InkWell(
                onTap: () {
                  final fullUrl = '$_publicSupabaseUrl/functions/v1/drive-image?file_id=${Uri.encodeQueryComponent(id)}';
                  showDialog<void>(
                    context: context,
                    barrierColor: Colors.black87,
                    builder: (imageContext) => Dialog(
                      backgroundColor: Colors.transparent,
                      insetPadding: const EdgeInsets.all(16),
                      child: Stack(children: [
                        Center(child: InteractiveViewer(
                          minScale: 0.7, maxScale: 5,
                          child: Image.network(fullUrl, fit: BoxFit.contain,
                            headers: {'apikey': _publicSupabaseKey, 'Authorization': 'Bearer $_publicSupabaseKey'},
                            errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined, color: Colors.white, size: 56),
                          ),
                        )),
                        Positioned(top: 0, right: 0, child: IconButton(
                          tooltip: 'ปิดภาพ', onPressed: () => Navigator.of(imageContext).pop(),
                          icon: const Icon(Icons.close_rounded, color: Colors.white, size: 30),
                        )),
                      ]),
                    ),
                  );
                },
                child: Container(
                  width: 112, height: 90, color: Colors.white,
                  alignment: Alignment.center,
                  child: Image.network(
                    imageUrl, width: 112, height: 90, cacheWidth: 224, cacheHeight: 180, fit: BoxFit.contain,
                    headers: {'apikey': _publicSupabaseKey, 'Authorization': 'Bearer $_publicSupabaseKey'},
                    errorBuilder: (_, __, ___) => Container(width: 112, height: 90, color: Colors.black12, child: const Icon(Icons.broken_image_outlined)),
                  ),
                ),
              ));
            }).toList()),
            const SizedBox(height: 16),
          ],
          if (widget.row['document_drive_ids'] is List && (widget.row['document_drive_ids'] as List).isNotEmpty) ...[
            Text('เอกสารแนบ', style: TextStyle(fontWeight: FontWeight.w800, color: widget.accent)),
            const SizedBox(height: 6),
            ...((widget.row['document_drive_ids'] as List).map((id) => SelectableText('https://drive.google.com/file/d/$id/view'))),
            const SizedBox(height: 12),
          ],
          if (widget.shareTable == 'mobile_market_libraries' && double.tryParse(widget.row['latitude']?.toString() ?? '') != null && double.tryParse(widget.row['longitude']?.toString() ?? '') != null) ...[
            Text('แผนที่ตั้งตลาด', style: TextStyle(fontWeight: FontWeight.w900, color: widget.accent)),
            const SizedBox(height: 8),
            SizedBox(height: 230, child: ClipRRect(borderRadius: BorderRadius.circular(12), child: FlutterMap(options: MapOptions(initialCenter: LatLng(double.parse(widget.row['latitude'].toString()), double.parse(widget.row['longitude'].toString())), initialZoom: 15, interactionOptions: const InteractionOptions(flags: InteractiveFlag.all)), children: [TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'com.nongchik.learninghub'), MarkerLayer(markers: [Marker(point: LatLng(double.parse(widget.row['latitude'].toString()), double.parse(widget.row['longitude'].toString())), width: 42, height: 42, child: Icon(Icons.location_pin, color: widget.accent, size: 40))])]))),
            const SizedBox(height: 8),
            SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: () async { final lat = widget.row['latitude']; final lon = widget.row['longitude']; final uri = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lon'); await launchUrl(uri, mode: LaunchMode.externalApplication); }, icon: const Icon(Icons.directions), label: const Text('นำทางไปยังตลาดด้วย Google Maps'))),
            const SizedBox(height: 14),
          ],
          _knowledgeApplicationSection(),
          ...entries.map((entry) {
            final value = entry.value is List ? (entry.value as List).join(', ') : entry.value.toString();
            return Padding(padding: const EdgeInsets.only(bottom: 12), child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_thaiLabel(entry.key), style: TextStyle(fontWeight: FontWeight.w800, color: widget.accent)),
                const SizedBox(height: 3), SelectableText(_thaiValue(entry.key, entry.value)),
              ],
            ));
          }),
        ],
      ))),
      actions: [
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: widget.accent),
          onPressed: () => _copyPublicShareLink(
            context,
            _publicShareUrl(table: widget.shareTable, recordId: widget.row['id']?.toString()),
          ),
          icon: const Icon(Icons.share_rounded),
          label: const Text('แชร์ลิงก์'),
        ),
        if (exporting) const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
        TextButton.icon(style: TextButton.styleFrom(foregroundColor: widget.accent), onPressed: exporting ? null : () => _export('pdf'), icon: const Icon(Icons.picture_as_pdf), label: const Text('PDF')),
        TextButton.icon(style: TextButton.styleFrom(foregroundColor: widget.accent), onPressed: exporting ? null : () => _export('word'), icon: const Icon(Icons.description), label: const Text('Word')),
        TextButton.icon(style: TextButton.styleFrom(foregroundColor: widget.accent), onPressed: exporting ? null : () => _export('excel'), icon: const Icon(Icons.table_chart), label: const Text('Excel')),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('ปิด')),
      ],
    );
  }
}
