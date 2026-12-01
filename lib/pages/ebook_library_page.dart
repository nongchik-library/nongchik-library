import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/ebook_service.dart';

class EbookLibraryPage extends StatefulWidget {
  const EbookLibraryPage({super.key});
  @override
  State<EbookLibraryPage> createState() => _EbookLibraryPageState();
}

class _EbookLibraryPageState extends State<EbookLibraryPage> {
  final service = EbookService();
  final search = TextEditingController();
  List<Map<String, dynamic>> books = [];
  bool loading = true;
  int visibleCount = 25;
  String category = 'ทั้งหมด';

  @override
  void initState() { super.initState(); load(); search.addListener(_refresh); }
  @override
  void dispose() { search.removeListener(_refresh); search.dispose(); super.dispose(); }
  void _refresh() { if (mounted) setState(() {}); }

  Future<void> load() async {
    setState(() => loading = true);
    try { books = await service.getPublished(); }
    catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('โหลด E-book ไม่สำเร็จ: $e'))); }
    if (mounted) setState(() => loading = false);
  }

  List<String> get categories { final values = books.map((e) => (e['category'] ?? 'ทั่วไป').toString()).toSet().toList()..sort(); return ['ทั้งหมด', ...values]; }
  List<Map<String, dynamic>> get filtered {
    final q = search.text.trim().toLowerCase();
    return books.where((b) {
      final matchesCategory = category == 'ทั้งหมด' || (b['category'] ?? 'ทั่วไป') == category;
      final text = '${b['title'] ?? ''} ${b['author'] ?? ''} ${b['description'] ?? ''}'.toLowerCase();
      return matchesCategory && (q.isEmpty || text.contains(q));
    }).toList();
  }

  Future<void> _openBook(Map<String, dynamic> book) async {
    final id = (book['id'] ?? '').toString();
    final sourceType = book['source_type']?.toString() ?? 'upload';
    final rawUrl = sourceType == 'link'
        ? (book['external_url'] ?? '').toString().trim()
        : service.previewUrl((book['pdf_drive_id'] ?? '').toString().trim());

    final uri = Uri.tryParse(rawUrl);
    if (id.isEmpty || uri == null || !{'https', 'http'}.contains(uri.scheme)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ลิงก์หนังสือไม่ถูกต้อง หรือยังไม่ได้ระบุไฟล์หนังสือ')),
        );
      }
      return;
    }

    // IMPORTANT: Start navigation immediately while the tap's browser user
    // activation is still available. Do not await Supabase/SharedPreferences
    // analytics before launchUrl; mobile browsers may block the new window.
    final launchFuture = launchUrl(uri, mode: LaunchMode.externalApplication);

    // Analytics run independently and must never delay opening the reader.
    final analyticsFutures = <Future<String?>>[
      service.recordEvent(ebookId: id, eventType: 'view'),
      if (sourceType == 'link')
        service.recordEvent(ebookId: id, eventType: 'external_click'),
    ];

    bool launched = false;
    try {
      launched = await launchFuture;
    } catch (e) {
      debugPrint('E-book launch failed: $e');
    }

    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ไม่สามารถเปิดหนังสือได้ กรุณาลองเปิดด้วยเบราว์เซอร์ภายนอก')),
      );
    }

    final analyticsErrors = (await Future.wait(analyticsFutures))
        .whereType<String>()
        .where((message) => message.isNotEmpty)
        .toList();
    if (analyticsErrors.isNotEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('เปิดหนังสือแล้ว แต่บันทึกสถิติไม่สำเร็จ: ${analyticsErrors.join(' | ')}'),
          duration: const Duration(seconds: 8),
          backgroundColor: Colors.deepOrange,
        ),
      );
    }
  }

  Future<void> _downloadBook(Map<String, dynamic> book) async {
    final id = (book['pdf_drive_id'] ?? '').toString().trim();
    final ebookId = (book['id'] ?? '').toString();
    if (id.isEmpty || ebookId.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ไม่พบไฟล์ PDF สำหรับดาวน์โหลด')),
        );
      }
      return;
    }

    final uri = Uri.tryParse(service.downloadUrl(id));
    if (uri == null || !{'https', 'http'}.contains(uri.scheme)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ลิงก์ดาวน์โหลดไม่ถูกต้อง')),
        );
      }
      return;
    }

    // Start the browser navigation synchronously from the user's tap.
    final launchFuture = launchUrl(uri, mode: LaunchMode.externalApplication);
    // Save the download event separately so it cannot block the browser action.
    final analyticsFuture = service.recordEvent(
      ebookId: ebookId,
      eventType: 'download',
    );

    bool launched = false;
    try {
      launched = await launchFuture;
    } catch (e) {
      debugPrint('E-book download launch failed: $e');
    }
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ไม่สามารถดาวน์โหลดหนังสือได้')),
      );
    }

    final analyticsError = await analyticsFuture;
    if (analyticsError != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('ดำเนินการแล้ว แต่บันทึกสถิติไม่สำเร็จ: $analyticsError'),
          duration: const Duration(seconds: 8),
          backgroundColor: Colors.deepOrange,
        ),
      );
    }
  }

  void _showDetails(Map<String, dynamic> book) {
    showModalBottomSheet<void>(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (ctx) => Container(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 26),
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      child: SafeArea(child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Center(child: Container(width: 42, height: 4, decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(9)))),
        const SizedBox(height: 18),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _BookCover(book: book, service: service, width: 112, height: 150),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text((book['title'] ?? '').toString(), style: const TextStyle(fontFamily: 'Kanit', fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF102C50))),
            const SizedBox(height: 6), Text('ผู้แต่ง: ${(book['author'] ?? 'ไม่ระบุ').toString()}', style: const TextStyle(color: Colors.blueGrey)),
            const SizedBox(height: 5), Chip(label: Text((book['category'] ?? 'ทั่วไป').toString())),
          ])),
        ]),
        if ((book['description'] ?? '').toString().trim().isNotEmpty) ...[
          const SizedBox(height: 16), const Text('รายละเอียดหนังสือ', style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF173B66))),
          const SizedBox(height: 5), Text(book['description'].toString(), style: const TextStyle(height: 1.5)),
        ],
        const SizedBox(height: 18),
        FilledButton.icon(onPressed: () { Navigator.pop(ctx); _openBook(book); }, icon: const Icon(Icons.menu_book_rounded), label: const Text('อ่าน E-book ออนไลน์')),
        if ((book['source_type'] ?? 'upload') == 'upload') ...[
          const SizedBox(height: 9), OutlinedButton.icon(onPressed: () { Navigator.pop(ctx); _downloadBook(book); }, icon: const Icon(Icons.download_rounded), label: const Text('ดาวน์โหลด PDF')),
        ],
      ]))),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final data = filtered;
    final display = data.take(visibleCount).toList();
    final shelfGroups = <List<Map<String, dynamic>>>[];
    for (var i = 0; i < display.length; i += 5) { shelfGroups.add(display.skip(i).take(5).toList()); }
    return Scaffold(
      backgroundColor: const Color(0xFF073747),
      appBar: AppBar(
        title: const Text('ห้องสมุด E-book', style: TextStyle(fontWeight: FontWeight.w900)),
        backgroundColor: const Color(0xFF082653),
        foregroundColor: Colors.white,
        actions: [IconButton(onPressed: load, tooltip: 'รีเฟรช', icon: const Icon(Icons.refresh_rounded))],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1450),
          child: ListView(padding: const EdgeInsets.fromLTRB(18, 18, 18, 26), children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF12345D), Color(0xFF082653)]),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFD8B75A), width: 1.2),
                boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 12, offset: Offset(0, 5))],
              ),
              child: const Row(children: [
                Icon(Icons.auto_stories_rounded, color: Color(0xFFFFD978), size: 42),
                SizedBox(width: 13),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('ห้องสมุด E-book', style: TextStyle(color: Color(0xFFFFD978), fontWeight: FontWeight.w900, fontSize: 19)),
                  SizedBox(height: 5),
                  Text('เลือกอ่านหนังสือ เรียนรู้ได้ทุกที่ ทุกเวลา', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800)),
                ])),
                Icon(Icons.local_library_rounded, color: Color(0xFFFFD978), size: 34),
              ]),
            ),
            const SizedBox(height: 15),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFE3E8EF)), boxShadow: const [BoxShadow(color: Color(0x0D14243A), blurRadius: 10, offset: Offset(0, 3))]),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                TextField(
                  controller: search,
                  decoration: InputDecoration(
                    hintText: 'ค้นหาชื่อหนังสือ ผู้แต่ง หรือรายละเอียด',
                    prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF9A6A27)),
                    filled: true, fillColor: const Color(0xFFF6F8FB),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide.none),
                    suffixIcon: search.text.isEmpty ? null : IconButton(onPressed: () => search.clear(), icon: const Icon(Icons.close)),
                    contentPadding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(spacing: 7, runSpacing: 5, children: categories.map((c) => ChoiceChip(
                  label: Text(c), selected: category == c,
                  selectedColor: const Color(0xFFFFEBC5), backgroundColor: const Color(0xFF073747),
                  side: BorderSide(color: category == c ? const Color(0xFFD4A64A) : const Color(0xFFE4E8EE)),
                  labelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: category == c ? const Color(0xFF80531B) : const Color(0xFF536174)),
                  onSelected: (_) => setState(() { category = c; visibleCount = 25; }),
                )).toList()),
              ]),
            ),
            const SizedBox(height: 19),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE3E8EF)), boxShadow: const [BoxShadow(color: Color(0x0D14243A), blurRadius: 8, offset: Offset(0, 3))]),
              child: Row(children: [
                const Icon(Icons.menu_book_rounded, color: Color(0xFF9A6727), size: 23),
                const SizedBox(width: 9),
                const Expanded(child: Text('ชั้นหนังสือ E-book', style: TextStyle(fontFamily: 'Kanit', color: Color(0xFF26364C), fontSize: 20, fontWeight: FontWeight.w900))),
                Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6), decoration: BoxDecoration(color: const Color(0xFFFFF1D6), borderRadius: BorderRadius.circular(20)), child: Text('${data.length} เล่ม', style: const TextStyle(color: Color(0xFF80531B), fontSize: 12, fontWeight: FontWeight.w900))),
              ]),
            ),
            const SizedBox(height: 13),
            if (loading)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: Color(0xFFB78332))))
            else if (data.isEmpty)
              Container(padding: const EdgeInsets.all(35), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE3E8EF))), child: const Column(children: [Icon(Icons.menu_book_outlined, color: Color(0xFFB78332), size: 48), SizedBox(height: 10), Text('ยังไม่มีหนังสือที่เผยแพร่', style: TextStyle(color: Color(0xFF536174), fontWeight: FontWeight.w700))]))
            else ...shelfGroups.asMap().entries.map((entry) => _BookshelfRow(index: entry.key + 1, books: entry.value, service: service, onTap: _showDetails)),
            if (!loading && data.length > visibleCount) ...[
              const SizedBox(height: 15),
              Center(child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF8A5526), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13)),
                onPressed: () => setState(() => visibleCount = (visibleCount + 25).clamp(0, data.length)),
                icon: const Icon(Icons.expand_more_rounded), label: Text('ดูเพิ่มเติม (${data.length - visibleCount} เล่ม)'),
              )),
            ],
            if (!loading && visibleCount > 25) ...[
              const SizedBox(height: 7),
              Center(child: TextButton.icon(onPressed: () => setState(() => visibleCount = 25), icon: const Icon(Icons.expand_less_rounded), label: const Text('แสดงเฉพาะ 5 ชั้นแรก'))),
            ],
            const SizedBox(height: 22),
            const Center(child: Text('Nongchik Learn Hub • ห้องสมุดเพื่อการเรียนรู้ตลอดชีวิต', style: TextStyle(color: Color(0xFF8793A3), fontSize: 11))),
          ]),
        ),
      ),
    );
  }
}

class _BookshelfRow extends StatelessWidget {
  final int index;
  final List<Map<String, dynamic>> books;
  final EbookService service;
  final ValueChanged<Map<String, dynamic>> onTap;
  const _BookshelfRow({required this.index, required this.books, required this.service, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 22),
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 0),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFB77A3D), Color(0xFF8A542B), Color(0xFF603719)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE0B96E), width: 1.5),
        boxShadow: const [
          BoxShadow(color: Color(0x30000000), blurRadius: 13, offset: Offset(0, 6)),
        ],
      ),
      child: Column(
        children: [
          Row(children: [
            const Icon(Icons.auto_stories_rounded, color: Color(0xFFFFE1A0), size: 19),
            const SizedBox(width: 8),
            Text('ชั้นหนังสือ $index', style: const TextStyle(
              color: Color(0xFFFFE1A0), fontWeight: FontWeight.w900, fontSize: 14,
            )),
            const Spacer(),
            Text('${books.length} เล่ม', style: const TextStyle(
              color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w700,
            )),
          ]),
          const SizedBox(height: 11),
          LayoutBuilder(builder: (context, constraints) {
            final width = constraints.maxWidth;
            final columns = width >= 1050 ? 5 : width >= 760 ? 4 : width >= 520 ? 3 : width >= 340 ? 2 : 1;
            const spacing = 12.0;
            final cardWidth = ((width - spacing * (columns - 1)) / columns).clamp(112.0, 184.0);
            final coverWidth = (cardWidth - 18).clamp(88.0, 132.0);
            final coverHeight = coverWidth * 1.48;

            return Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF704326), Color(0xFF946039), Color(0xFF704326)],
                ),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(9)),
                border: Border.all(color: const Color(0xFFB77A3A), width: 1),
              ),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: spacing,
                runSpacing: 18,
                children: books.map((book) => SizedBox(
                  width: cardWidth,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => onTap(book),
                      borderRadius: BorderRadius.circular(9),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: const Color(0xFF4E2D19),
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: const [
                                  BoxShadow(color: Colors.black45, blurRadius: 7, offset: Offset(2, 4)),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: _BookCover(
                                  book: book,
                                  service: service,
                                  width: coverWidth,
                                  height: coverHeight,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 34,
                              child: Center(
                                child: Text(
                                  (book['title'] ?? '').toString(),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )).toList(),
              ),
            );
          }),
          Container(
            height: 17,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFE0AD69), Color(0xFF9A5E2E), Color(0xFF633819)],
              ),
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(7)),
              border: Border.all(color: const Color(0xFFD9A45D), width: 1),
              boxShadow: const [
                BoxShadow(color: Colors.black45, blurRadius: 5, offset: Offset(0, 4)),
              ],
            ),
          ),
          const SizedBox(height: 9),
        ],
      ),
    );
  }
}

class _BookCover extends StatelessWidget {
  final Map<String, dynamic> book;
  final EbookService service;
  final double width, height;
  const _BookCover({required this.book, required this.service, required this.width, required this.height});
  @override
  Widget build(BuildContext context) {
    final id = (book['cover_drive_id'] ?? '').toString();
    return Container(width: width, height: height, decoration: BoxDecoration(color: const Color(0xFFF5E8C8), borderRadius: BorderRadius.circular(7), border: Border.all(color: const Color(0xFFD8B75A), width: 1.2), boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 5, offset: Offset(2, 3))]), clipBehavior: Clip.antiAlias, child: id.isNotEmpty ? Image.network(service.coverUrl(id), fit: BoxFit.cover, cacheWidth: (width * 2).round(), cacheHeight: (height * 2).round(), headers: service.drive.imageHeaders, errorBuilder: (_, __, ___) => _placeholder()) : _placeholder());
  }
  Widget _placeholder() => Container(padding: const EdgeInsets.all(7), decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFFF9E9B9), Color(0xFFE5C77D)])), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.menu_book_rounded, color: Color(0xFF76521A), size: 30), const SizedBox(height: 8), Text((book['title'] ?? 'E-book').toString(), maxLines: 4, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF553A13), fontSize: 9, fontWeight: FontWeight.w800))]));
}
