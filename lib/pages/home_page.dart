import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_service.dart';
import 'admin_review_page.dart';
import 'activity_reports_page.dart';
import 'special_content_page.dart';
import 'community_career_projects_page.dart';
import 'dashboard_page.dart';
import 'data_list_page.dart';
import 'file_library_page.dart';
import 'login_page.dart';
import 'map_page.dart';
import 'user_management_page.dart';
import 'satisfaction_admin_page.dart';
import 'market_library_page.dart';
import 'visitor_analytics_page.dart';
import 'ebook_admin_page.dart';
import 'ebook_library_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final c = Supabase.instance.client;
  final GlobalKey<ScaffoldState> _responsiveScaffoldKey = GlobalKey<ScaffoldState>();
  bool admin = false;
  String assignedSubdistrict = '';

  @override
  void initState() {
    super.initState();
    _role();
  }

  Future<void> _role() async {
    final u = c.auth.currentUser;
    if (u == null) return;
    try {
      final p = await c.from('profiles').select('role,subdistrict,is_active').eq('id', u.id).maybeSingle();
      if (mounted) {
        setState(() {
          admin = p?['role'] == 'admin';
          assignedSubdistrict = p?['subdistrict']?.toString() ?? '';
        });
      }
    } catch (_) {}
  }

  Future<void> _logout() async {
    await AuthService().signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginPage()), (_) => false);
  }

  void _open(DataType type) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => DataListPage(type: type)));
  }

  Widget _menuTile({required IconData icon, required String title, required String subtitle, required Color color, required VoidCallback onTap}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color.lerp(color, Colors.white, .16)!, Color.lerp(color, const Color(0xFF071B38), .08)!],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: .82), width: 1.4),
              boxShadow: [BoxShadow(color: color.withValues(alpha: .28), blurRadius: 12, offset: const Offset(0, 4))],
            ),
            child: Row(children: [
              Container(width: 48, height: 48, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .20), border: Border.all(color: Colors.white.withValues(alpha: .48)), borderRadius: BorderRadius.circular(15)), child: Icon(icon, color: Colors.white, size: 25)),
              const SizedBox(width: 13),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.white)),
                Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: Colors.white.withValues(alpha: .92), fontWeight: FontWeight.w500)),
              ])),
              Container(width: 34, height: 34, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .20), shape: BoxShape.circle, border: Border.all(color: Colors.white.withValues(alpha: .42))), child: const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 19)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _sidebar() {
    return Container(
      width: 300,
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF06162F), Color(0xFF0B2B55), Color(0xFF123C70)]),
        border: Border(right: BorderSide(color: Color(0xFFD8B75A), width: 1.2)),
      ),
      child: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 14, 13),
            child: Row(children: [
              Container(width: 56, height: 56, decoration: BoxDecoration(color: const Color(0xFFB68B2D), borderRadius: BorderRadius.circular(19), boxShadow: [BoxShadow(color: const Color(0xFFD8B75A).withValues(alpha: .25), blurRadius: 14, offset: const Offset(0, 5))]), child: const Icon(Icons.local_library_rounded, color: Colors.white, size: 32)),
              const SizedBox(width: 10),
              const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('คลังข้อมูลหนองจิก', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.white)), Text('งานการศึกษาตลอดชีวิต', style: TextStyle(fontSize: 13, color: Color(0xFFDCE8F7)))])),
            ]),
          ),
          const Divider(height: 1, color: Color(0xFFD8B75A)),
          Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(14, 14, 14, 18), children: [
            _menuTile(icon: Icons.dashboard_rounded, title: 'Dashboard', subtitle: 'ภาพรวมความก้าวหน้า', color: const Color(0xFFD8B75A), onTap: () {}),
            const Padding(padding: EdgeInsets.fromLTRB(8, 8, 8, 8), child: Text('เมนูหลัก', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFFD8B75A)))),
            _menuTile(icon: Icons.menu_book_rounded, title: 'แหล่งเรียนรู้', subtitle: 'ข้อมูลพร้อมรูปภาพและ GPS', color: Colors.green, onTap: () => _open(DataType.learningResource)),
            _menuTile(icon: Icons.eco_rounded, title: 'ภูมิปัญญาท้องถิ่น', subtitle: 'ภูมิปัญญาและการสืบทอด', color: Colors.teal, onTap: () => _open(DataType.localWisdom)),
            _menuTile(icon: Icons.person_rounded, title: 'ปราชญ์ชาวบ้าน', subtitle: 'ผู้รู้และความเชี่ยวชาญ', color: Colors.deepPurple, onTap: () => _open(DataType.localScholar)),
            _menuTile(icon: Icons.home_work_rounded, title: 'บ้านหนังสือชุมชน', subtitle: 'บ้านหนังสือพร้อม GPS', color: Colors.blue, onTap: () => _open(DataType.communityBookHouse)),
            _menuTile(icon: Icons.location_city_rounded, title: 'ศกร.ระดับตำบล', subtitle: 'ข้อมูล ศกร.ระดับตำบล', color: Colors.indigo, onTap: () => _open(DataType.subdistrictLearningCenter)),
            _menuTile(icon: Icons.photo_camera_rounded, title: 'แหล่งท่องเที่ยวในตำบล', subtitle: 'สถานที่ท่องเที่ยวพร้อม GPS', color: Colors.pink, onTap: () => _open(DataType.touristAttraction)),
            _menuTile(icon: Icons.restaurant_rounded, title: 'อาหาร/ขนมโบราณในชุมชน', subtitle: 'อาหาร ขนม และเรื่องราวชุมชน', color: Colors.orange, onTap: () => _open(DataType.traditionalFood)),
            _menuTile(icon: Icons.local_library_rounded, title: 'มุมหนังสือหมู่บ้าน', subtitle: 'ข้อมูลมุมหนังสือและกิจกรรมส่งเสริมการอ่าน', color: Colors.deepPurple, onTap: () => _open(DataType.villageBookCorner)),
            _menuTile(icon: Icons.local_library_rounded, title: 'ห้องสมุดประชาชนอำเภอหนองจิก', subtitle: 'กิจกรรม บริการ และเอกสารห้องสมุด', color: const Color(0xFF168B9A), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SpecialContentPage(library: true)))),
            _menuTile(icon: Icons.menu_book_rounded, title: 'ชั้นหนังสือ E-book', subtitle: 'เลือกอ่านหนังสือออนไลน์และดาวน์โหลด PDF', color: const Color(0xFF168B9A), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EbookLibraryPage()))),
            _menuTile(icon: Icons.auto_stories_rounded, title: 'จัดการห้องสมุด E-book', subtitle: 'เพิ่มหนังสือ อนุมัติ และดูสถิติรายเล่ม', color: const Color(0xFFB68B2D), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EbookAdminPage()))),
            _menuTile(icon: Icons.storefront_rounded, title: 'ห้องสมุดเคลื่อนที่สำหรับชาวตลาด', subtitle: 'ข้อมูลตลาด ผู้รับผิดชอบ และช่องทางติดต่อ', color: const Color(0xFFB7791F), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MarketLibraryPage()))),
            _menuTile(icon: Icons.campaign_rounded, title: 'สารสร้างการรับรู้', subtitle: 'ข่าวประชาสัมพันธ์ โปสเตอร์ และสื่อความรู้', color: const Color(0xFF9B55D4), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SpecialContentPage(library: false)))),
            _menuTile(icon: Icons.handyman_rounded, title: 'โครงการพัฒนาอาชีพชุมชน', subtitle: 'หลักสูตร กิจกรรม และผู้เข้าร่วมโครงการ', color: const Color(0xFFB68B2D), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CommunityCareerProjectsPage()))),
            _menuTile(icon: Icons.assessment_rounded, title: 'รายงานผลกิจกรรม', subtitle: 'รายงานกิจกรรมที่เชื่อมโยงกับเมนูหลักทั้ง 8 เมนู', color: const Color(0xFF6A1B9A), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ActivityReportsPage()))),
            const Padding(padding: EdgeInsets.fromLTRB(8, 12, 8, 8), child: Text('เครื่องมือระบบ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFFD8B75A)))),
            _menuTile(icon: Icons.map_outlined, title: 'แผนที่แหล่งเรียนรู้', subtitle: 'แผนที่และพิกัด GPS ทั้งอำเภอ', color: Colors.red, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MapPage()))),
            _menuTile(icon: Icons.folder_copy_outlined, title: 'คลังรูปภาพและเอกสาร', subtitle: 'รูปภาพ • Word • PDF', color: Colors.teal, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FileLibraryPage()))),
            if (admin) ...[
              _menuTile(icon: Icons.manage_accounts_rounded, title: 'จัดการผู้ใช้งานและสิทธิ์', subtitle: 'Admin / Teacher / ตำบลที่รับผิดชอบ', color: Colors.blueGrey, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UserManagementPage()))),
              _menuTile(icon: Icons.verified_user_rounded, title: 'ศูนย์ตรวจสอบข้อมูล', subtitle: 'อนุมัติ / ไม่อนุมัติข้อมูล', color: Colors.green.shade700, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminReviewPage()))),
              _menuTile(icon: Icons.poll_rounded, title: 'รายงานความพึงพอใจ', subtitle: 'สรุปผลแยกแหล่งเรียนรู้และนวัตกรรม', color: const Color(0xFFB68B2D), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SatisfactionAdminPage()))),
              _menuTile(icon: Icons.analytics_rounded, title: 'สถิติการเข้าชมเว็บไซต์', subtitle: 'จำนวนครั้งและผู้เข้าชมไม่ซ้ำรายหัวข้อ', color: const Color(0xFF087F8C), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VisitorAnalyticsPage()))),
            ],
          ])),
          const Divider(height: 1, color: Color(0xFFD8B75A)),
          Padding(padding: const EdgeInsets.fromLTRB(14, 10, 14, 12), child: ListTile(contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), leading: const CircleAvatar(radius: 27, backgroundColor: Color(0xFFFFD98A), child: Icon(Icons.person, color: Color(0xFF624600), size: 29)), title: Text(c.auth.currentUser?.email ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white)), subtitle: Text(admin ? 'Admin' : (assignedSubdistrict.isEmpty ? 'Teacher' : 'Teacher • $assignedSubdistrict'), style: const TextStyle(color: Color(0xFFFFE7A3))), trailing: IconButton(onPressed: _logout, icon: const Icon(Icons.logout_rounded, color: Color(0xFFFFD45C), size: 28), tooltip: 'ออกจากระบบ'))),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Keep the full sidebar on desktop. On tablets and phones, use a drawer
        // so the main content can use the entire available width.
        final desktop = constraints.maxWidth >= 1000;
        if (desktop) {
          return Scaffold(
            body: Row(
              children: [
                _sidebar(),
                const Expanded(child: DashboardPage()),
              ],
            ),
          );
        }
        return Scaffold(
          key: _responsiveScaffoldKey,
          drawer: Drawer(
            width: constraints.maxWidth < 420
                ? constraints.maxWidth * .88
                : 310,
            child: _sidebar(),
          ),
          body: DashboardPage(
            showMenuButton: true,
            onMenuPressed: () => _responsiveScaffoldKey.currentState?.openDrawer(),
          ),
        );
      },
    );
  }
}
