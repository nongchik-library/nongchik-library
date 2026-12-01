import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/google_drive_service.dart';

const _marketTable = 'mobile_market_libraries';
const _marketTitle = 'ห้องสมุดเคลื่อนที่สำหรับชาวตลาด';
const _marketAccent = Color(0xFFB7791F);

class MarketLibraryPage extends StatefulWidget {
  const MarketLibraryPage({super.key});
  @override
  State<MarketLibraryPage> createState() => _MarketLibraryPageState();
}

class _MarketLibraryPageState extends State<MarketLibraryPage> {
  final _db = Supabase.instance.client;
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;
  bool _admin = false;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final profile = await _db.from('profiles').select('role,is_active')
          .eq('id', _db.auth.currentUser!.id).maybeSingle();
      final admin = profile?['role'] == 'admin' && profile?['is_active'] != false;
      final data = await _db.from(_marketTable).select().order('created_at', ascending: false);
      if (!mounted) return;
      setState(() { _rows = List<Map<String, dynamic>>.from(data); _admin = admin; _loading = false; });
    } catch (e) { if (mounted) setState(() { _error = e.toString(); _loading = false; }); }
  }

  Future<void> _edit([Map<String, dynamic>? row]) async {
    final saved = await showDialog<bool>(context: context, barrierDismissible: false,
      builder: (_) => _MarketFormDialog(row: row));
    if (saved == true) _load();
  }

  Future<void> _approve(Map<String, dynamic> row, bool approve) async {
    try {
      if (approve) {
        await _db.rpc('review_mobile_market_library', params: {'p_id': row['id'], 'p_status': 'approved'});
      } else {
        await _db.rpc('review_mobile_market_library', params: {'p_id': row['id'], 'p_status': 'rejected'});
      }
      await _load();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(approve ? 'อนุมัติและเผยแพร่ข้อมูลแล้ว' : 'เปลี่ยนสถานะเป็นไม่อนุมัติแล้ว')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ดำเนินการไม่สำเร็จ: $e')));
    }
  }

  Future<void> _share(Map<String, dynamic>? row) async {
    final uri = Uri.base.replace(queryParameters: {'share_table': _marketTable, if (row != null) 'share_record': '${row['id']}'});
    await Clipboard.setData(ClipboardData(text: uri.toString()));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('คัดลอกลิงก์สำหรับแชร์แล้ว')));
  }

  Future<void> _delete(Map<String, dynamic> row) async {
    final yes = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('ยืนยันการลบ'), content: Text('ต้องการลบข้อมูลตลาด “${row['market_name'] ?? ''}” ใช่หรือไม่'),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('ยกเลิก')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('ลบ'))]));
    if (yes != true) return;
    try { await _db.from(_marketTable).delete().eq('id', row['id']); _load(); }
    catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ลบไม่สำเร็จ: $e'))); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF5F7FA),
    appBar: AppBar(title: const Text(_marketTitle, style: TextStyle(fontWeight: FontWeight.w800)),
      backgroundColor: _marketAccent, foregroundColor: Colors.white,
      actions: [IconButton(tooltip: 'แชร์หน้ารวม', onPressed: () => _share(null), icon: const Icon(Icons.share)),
        IconButton(tooltip: 'รีเฟรช', onPressed: _load, icon: const Icon(Icons.refresh))]),
    floatingActionButton: FloatingActionButton.extended(onPressed: () => _edit(), backgroundColor: _marketAccent,
      foregroundColor: Colors.white, icon: const Icon(Icons.add), label: const Text('เพิ่มข้อมูลตลาด')),
    body: _loading ? const Center(child: CircularProgressIndicator()) : _error != null
      ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('โหลดข้อมูลไม่สำเร็จ\n$_error', textAlign: TextAlign.center)))
      : _rows.isEmpty ? const Center(child: Text('ยังไม่มีข้อมูลตลาด กด “เพิ่มข้อมูลตลาด” เพื่อเริ่มต้น'))
      : ListView.separated(padding: const EdgeInsets.fromLTRB(16, 16, 16, 90), itemCount: _rows.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10), itemBuilder: (context, i) {
        final r = _rows[i];
        final address = [r['house_no'], r['village_no'] == null || '${r['village_no']}'.isEmpty ? null : 'หมู่ ${r['village_no']}',
          r['subdistrict'], r['district'], r['province']].where((x) => x != null && '$x'.isNotEmpty).join(' • ');
        final status = (r['status'] ?? 'pending').toString();
        final color = status == 'approved' ? Colors.green : status == 'rejected' ? Colors.red : Colors.orange;
        final photos = (r['photo_drive_ids'] is List) ? List.from(r['photo_drive_ids']) : <dynamic>[];
        return Card(color: Colors.white, child: Padding(padding: const EdgeInsets.all(10), child: Column(children: [
          ListTile(contentPadding: const EdgeInsets.all(4), leading: const CircleAvatar(backgroundColor: Color(0xFFFFF3D6),
            child: Icon(Icons.storefront, color: _marketAccent)), title: Text('${r['market_name'] ?? 'ไม่ระบุชื่อตลาด'}',
              style: const TextStyle(fontWeight: FontWeight.w800)), subtitle: Text('$address\n${r['address'] ?? ''}',
              maxLines: 3, overflow: TextOverflow.ellipsis), isThreeLine: true,
            trailing: PopupMenuButton<String>(onSelected: (v) { if (v == 'edit') _edit(r); if (v == 'share') _share(r); if (v == 'delete') _delete(r); },
              itemBuilder: (_) => [const PopupMenuItem(value: 'share', child: Text('แชร์ลิงก์ตลาด')),
                const PopupMenuItem(value: 'edit', child: Text('แก้ไขข้อมูล')),
                if (_admin) const PopupMenuItem(value: 'delete', child: Text('ลบข้อมูล'))])),
          Row(children: [Chip(label: Text(status == 'approved' ? 'อนุมัติแล้ว/เผยแพร่' : status == 'rejected' ? 'ไม่อนุมัติ' : 'รออนุมัติ'),
            backgroundColor: color.withOpacity(.12), labelStyle: TextStyle(color: color, fontWeight: FontWeight.bold)),
            const Spacer(), Text('รูปภาพ ${photos.length} ภาพ', style: const TextStyle(color: Colors.black54))]),
          if (_admin && status != 'approved')
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  TextButton(
                    onPressed: () => _approve(r, false),
                    child: const Text('ไม่อนุมัติ'),
                  ),
                  FilledButton(
                    onPressed: () => _approve(r, true),
                    child: const Text('อนุมัติและเผยแพร่'),
                  ),
                ],
              ),
            ),
          Align(alignment: Alignment.centerRight, child: TextButton(onPressed: () => showDialog<void>(context: context,
            builder: (_) => _MarketDetailDialog(row: r, onShare: () => _share(r))),
            child: const Text('ดูรายละเอียด')))
        ])));
      }),
  );
}

class _MarketFormDialog extends StatefulWidget {
  final Map<String, dynamic>? row;
  const _MarketFormDialog({this.row});
  @override
  State<_MarketFormDialog> createState() => _MarketFormDialogState();
}

class _MarketFormDialogState extends State<_MarketFormDialog> {
  final _form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> c;
  final _drive = GoogleDriveService();
  final List<Map<String, dynamic>> _photos = [];
  final List<Uint8List> _newPhotoBytes = [];
  bool _saving = false;
  bool _locating = false;

  static const fields = <(String, String)>[
    ('market_name','ชื่อตลาด'), ('address','ที่อยู่/รายละเอียดสถานที่'), ('house_no','เลขที่'), ('village_no','หมู่ที่'),
    ('subdistrict','ตำบล'), ('district','อำเภอ'), ('province','จังหวัด'),
    ('responsible_first_name','ชื่อผู้รับผิดชอบ'), ('responsible_last_name','นามสกุลผู้รับผิดชอบ'), ('responsible_position','ตำแหน่งผู้รับผิดชอบ'),
    ('owner_first_name','ชื่อเจ้าของตลาด'), ('owner_last_name','นามสกุลเจ้าของตลาด'), ('owner_phone','เบอร์โทรติดต่อ'),
    ('owner_line_id','ID LINE'), ('owner_facebook','Facebook'), ('owner_tiktok','TikTok'), ('youtube_url','ลิงก์ YouTube'),
    ('latitude','ละติจูด (Latitude)'), ('longitude','ลองจิจูด (Longitude)'),
  ];
  @override
  void initState() {
    super.initState();
    c = {for (final f in fields) f.$1: TextEditingController(text: widget.row?[f.$1]?.toString() ?? '')};
    final existing = widget.row?['photo_drive_ids'];
    if (existing is List) _photos.addAll(existing.whereType<Map>().map((e) => Map<String,dynamic>.from(e)));
  }
  @override
  void dispose() { for (final x in c.values) { x.dispose(); } super.dispose(); }

  Future<void> _pickPhotos() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image, allowMultiple: true, withData: true);
    if (result == null) return;
    for (final f in result.files) {
      if (f.bytes != null) { _newPhotoBytes.add(f.bytes!); _photos.add({'name': f.name, 'pending': true}); }
    }
    if (mounted) setState(() {});
  }

  Future<void> _getLocation() async {
    setState(() => _locating = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) throw Exception('กรุณาเปิดบริการตำแหน่งที่ตั้ง (Location)');
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        throw Exception('ไม่ได้รับอนุญาตให้เข้าถึงตำแหน่ง กรุณาอนุญาต Location ในเบราว์เซอร์');
      }
      final pos = await Geolocator.getCurrentPosition();
      c['latitude']!.text = pos.latitude.toStringAsFixed(7);
      c['longitude']!.text = pos.longitude.toStringAsFixed(7);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('รับพิกัดไม่สำเร็จ: $e')));
    } finally { if (mounted) setState(() => _locating = false); }
  }

  Future<void> _pickMapLocation() async {
    final initialLat = double.tryParse(c['latitude']!.text) ?? 6.0810;
    final initialLon = double.tryParse(c['longitude']!.text) ?? 101.2500;
    final result = await showDialog<LatLng>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: true,
      builder: (dialogContext) => _MarketMapPicker(
        initial: LatLng(initialLat, initialLon),
      ),
    );
    if (result != null && mounted) {
      c['latitude']!.text = result.latitude.toStringAsFixed(7);
      c['longitude']!.text = result.longitude.toStringAsFixed(7);
      setState(() {});
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final db = Supabase.instance.client;
      final marketName = c['market_name']!.text.trim();
      final uploaded = <Map<String,dynamic>>[..._photos.where((p) => p['pending'] != true)];
      for (var i = 0; i < _newPhotoBytes.length; i++) {
        final name = _photos.where((p) => p['pending'] == true).elementAt(i)['name'].toString();
        final response = await _drive.upload(bytes: _newPhotoBytes[i], fileName: name,
          mimeType: _mime(name), folderName: 'ห้องสมุดเคลื่อนที่ - $marketName',
          category: 'other');
        final id = (response['drive_file_id'] ?? response['file_id'] ?? response['id'] ?? '').toString();
        if (id.isEmpty) throw Exception('อัปโหลดรูปภาพแล้วแต่ไม่ได้รับรหัสไฟล์จาก Google Drive');
        uploaded.add({'id': id, 'name': name});
      }
      final data = <String,dynamic>{for (final f in fields) f.$1: _nullable(c[f.$1]!.text),
        'photo_drive_ids': uploaded, 'updated_at': DateTime.now().toUtc().toIso8601String(),
        'status': 'pending', 'approved_at': null, 'approved_by': null};
      if (widget.row == null) {
        data['created_by'] = db.auth.currentUser?.id;
        await db.from(_marketTable).insert(data);
      } else {
        await db.from(_marketTable).update(data).eq('id', widget.row!['id']);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) { setState(() => _saving = false); ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('บันทึกไม่สำเร็จ: $e'), backgroundColor: Colors.red)); }
    }
  }

  String? _nullable(String value) => value.trim().isEmpty ? null : value.trim();
  String _mime(String name) {
    final ext = name.toLowerCase().split('.').last;
    if (ext == 'png') return 'image/png';
    if (ext == 'webp') return 'image/webp';
    return 'image/jpeg';
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.row == null ? 'เพิ่มข้อมูลห้องสมุดเคลื่อนที่' : 'แก้ไขข้อมูลตลาด',
      style: const TextStyle(fontWeight: FontWeight.w800)),
    content: SizedBox(width: 650, child: SingleChildScrollView(child: Form(key: _form, child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final f in fields.where((f) => f.$1 != 'latitude' && f.$1 != 'longitude')) Padding(padding: const EdgeInsets.only(bottom: 10), child: TextFormField(
          controller: c[f.$1], decoration: InputDecoration(labelText: f.$2, border: const OutlineInputBorder(), isDense: true),
          validator: f.$1 == 'market_name' ? (v) => v == null || v.trim().isEmpty ? 'กรุณาระบุชื่อตลาด' : null : null,
          keyboardType: f.$1 == 'owner_phone' ? TextInputType.phone :
            (f.$1 == 'latitude' || f.$1 == 'longitude') ? const TextInputType.numberWithOptions(decimal: true, signed: true) :
            f.$1.endsWith('url') || f.$1 == 'owner_facebook' || f.$1 == 'owner_tiktok' ? TextInputType.url : TextInputType.text)),
        const SizedBox(height: 8),
        Row(children: [Expanded(child: TextFormField(controller: c['latitude'], decoration: const InputDecoration(labelText: 'ละติจูด (Latitude)', border: OutlineInputBorder()), keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true))), const SizedBox(width: 8), Expanded(child: TextFormField(controller: c['longitude'], decoration: const InputDecoration(labelText: 'ลองจิจูด (Longitude)', border: OutlineInputBorder()), keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true)))]),
        const SizedBox(height: 8),
        OutlinedButton.icon(onPressed: _saving ? null : _pickMapLocation, icon: const Icon(Icons.map_outlined), label: const Text('ค้นหาสถานที่ / ปักหมุดบนแผนที่')),
        OutlinedButton.icon(onPressed: _locating || _saving ? null : _getLocation,
          icon: _locating ? const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)) : const Icon(Icons.my_location),
          label: const Text('ใช้ตำแหน่งปัจจุบันจาก GPS')),
        const SizedBox(height: 12),
        const Text('รูปภาพตลาดและกิจกรรม', style: TextStyle(fontWeight: FontWeight.w800)),
        OutlinedButton.icon(onPressed: _saving ? null : _pickPhotos,
          icon: const Icon(Icons.add_photo_alternate), label: const Text('เลือกรูปภาพเพื่ออัปโหลดไปยัง Google Drive')),
        if (_photos.isNotEmpty) Wrap(spacing: 8, runSpacing: 8, children: [
          for (var i=0; i<_photos.length; i++) Chip(avatar: const Icon(Icons.image, size: 18),
            label: SizedBox(width: 190, child: Text('${_photos[i]['name'] ?? 'รูปภาพ'}', overflow: TextOverflow.ellipsis)),
            onDeleted: _saving ? null : () => setState(() {
              final item = _photos.removeAt(i);
              if (item['pending'] == true) {
                final pendingIndex = _photos.take(i).where((p) => p['pending'] == true).length;
                if (pendingIndex < _newPhotoBytes.length) _newPhotoBytes.removeAt(pendingIndex);
              }
            }))
        ]),
        const SizedBox(height: 8),
        const Text('หมายเหตุ: เมื่อบันทึกหรือแก้ไข ข้อมูลจะกลับไปอยู่ในสถานะ “รออนุมัติ” และจะไม่แสดงต่อประชาชนจนกว่า Admin จะอนุมัติ',
          style: TextStyle(color: Colors.deepOrange, fontSize: 12)),
      ])))),
    actions: [TextButton(onPressed: _saving ? null : () => Navigator.pop(context, false), child: const Text('ยกเลิก')),
      FilledButton(onPressed: _saving ? null : _save, child: _saving ? const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)) : const Text('บันทึกและส่งอนุมัติ'))],
  );
}

class _MarketDetailDialog extends StatelessWidget {
  final Map<String, dynamic> row;
  final VoidCallback onShare;
  const _MarketDetailDialog({required this.row, required this.onShare});
  static const labels = <String, String>{
    'market_name':'ชื่อตลาด','address':'ที่อยู่','house_no':'เลขที่','village_no':'หมู่ที่','subdistrict':'ตำบล','district':'อำเภอ','province':'จังหวัด',
    'responsible_first_name':'ชื่อผู้รับผิดชอบ','responsible_last_name':'นามสกุลผู้รับผิดชอบ','responsible_position':'ตำแหน่งผู้รับผิดชอบ',
    'owner_first_name':'ชื่อเจ้าของตลาด','owner_last_name':'นามสกุลเจ้าของตลาด','owner_phone':'เบอร์โทรติดต่อ',
    'owner_line_id':'ID LINE','owner_facebook':'Facebook','owner_tiktok':'TikTok','youtube_url':'YouTube',
    'latitude':'ละติจูด','longitude':'ลองจิจูด'};
  @override
  Widget build(BuildContext context) {
    final photos = row['photo_drive_ids'] is List ? List.from(row['photo_drive_ids']) : <dynamic>[];
    return AlertDialog(title: Text('${row['market_name'] ?? _marketTitle}', style: const TextStyle(fontWeight: FontWeight.w900)),
      content: SizedBox(width: 560, child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min, children: [
          for (final e in labels.entries) if ('${row[e.key] ?? ''}'.trim().isNotEmpty)
            Padding(padding: const EdgeInsets.only(bottom: 10), child: Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: [Text(e.value, style: const TextStyle(color: _marketAccent, fontWeight: FontWeight.w800)), SelectableText('${row[e.key]}')])),
          if (photos.isNotEmpty) const Text('รูปภาพ', style: TextStyle(fontWeight: FontWeight.bold)),
          for (final photo in photos) if (photo is Map && photo['id'] != null)
            Padding(padding: const EdgeInsets.only(top: 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.network(
                GoogleDriveService().imageUrl(photo['id'].toString()),
                headers: GoogleDriveService().imageHeaders,
                width: 260, height: 160, cacheWidth: 520, cacheHeight: 320, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox(width: 260, height: 70, child: Center(child: Icon(Icons.broken_image))),
              )),
              Text('${photo['name'] ?? 'รูปภาพ'}', style: const TextStyle(fontSize: 12)),
            ])),
        ]))),
      actions: [TextButton.icon(onPressed: onShare, icon: const Icon(Icons.share), label: const Text('แชร์ลิงก์')),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('ปิด'))]);
  }
}



class _MarketMapPicker extends StatefulWidget {
  final LatLng initial;
  const _MarketMapPicker({required this.initial});

  @override
  State<_MarketMapPicker> createState() => _MarketMapPickerState();
}

class _MarketMapPickerState extends State<_MarketMapPicker> {
  late LatLng picked = widget.initial;
  final MapController mapController = MapController();
  final TextEditingController searchController = TextEditingController();
  List<Map<String, dynamic>> searchResults = [];
  bool searching = false;
  String? searchError;

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> searchPlaces(
    String query,
    void Function(void Function()) updateDialog,
  ) async {
    if (query.trim().isEmpty || searching) return;
    updateDialog(() {
      searching = true;
      searchResults = [];
      searchError = null;
    });
    try {
      final uri = Uri.https(
        'nominatim.openstreetmap.org',
        '/search',
        {
          'q': query.trim(),
          'format': 'jsonv2',
          'limit': '6',
          'countrycodes': 'th',
          'addressdetails': '1',
        },
      );
      final response = await http.get(uri, headers: const {
        'User-Agent': 'NongchikPublicPortal/1.0 (Flutter map location search)',
        'Accept-Language': 'th,en',
      }).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) {
        throw Exception('ค้นหาสถานที่ไม่สำเร็จ (${response.statusCode})');
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! List) throw Exception('รูปแบบผลการค้นหาไม่ถูกต้อง');
      final results = decoded.whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item)).toList();
      updateDialog(() {
        searchResults = results;
        searching = false;
        if (results.isEmpty) searchError = 'ไม่พบสถานที่ ลองใช้คำค้นอื่น';
      });
    } catch (e) {
      updateDialog(() {
        searching = false;
        searchError = 'ค้นหาไม่สำเร็จ กรุณาตรวจสอบอินเทอร์เน็ตแล้วลองอีกครั้ง';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return StatefulBuilder(
      builder: (dialogContext, updateDialog) => AlertDialog(
        title: const Text('ค้นหาและเลือกพิกัดจากแผนที่'),
        content: SizedBox(
          width: MediaQuery.of(dialogContext).size.width * 0.84,
          height: MediaQuery.of(dialogContext).size.height * 0.66,
          child: Column(
            children: [
              TextField(
                controller: searchController,
                textInputAction: TextInputAction.search,
                onSubmitted: (value) => searchPlaces(value, updateDialog),
                decoration: InputDecoration(
                  hintText: 'ค้นหาสถานที่ หมู่บ้าน ตำบล หรือสถานศึกษา',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    tooltip: 'ค้นหา',
                    icon: const Icon(Icons.arrow_forward),
                    onPressed: searching ? null : () => searchPlaces(searchController.text, updateDialog),
                  ),
                  border: const OutlineInputBorder(),
                ),
              ),
              if (searching)
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: LinearProgressIndicator(),
                ),
              if (searchError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(searchError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ),
                ),
              if (searchResults.isNotEmpty)
                Container(
                  constraints: const BoxConstraints(maxHeight: 126),
                  margin: const EdgeInsets.only(top: 6, bottom: 6),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.black12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: searchResults.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final result = searchResults[index];
                      final title = (result['name'] ?? result['display_name'] ?? 'สถานที่').toString();
                      final lat = double.tryParse(result['lat']?.toString() ?? '');
                      final lon = double.tryParse(result['lon']?.toString() ?? '');
                      return ListTile(
                        dense: true,
                        leading: const Icon(Icons.place_outlined),
                        title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
                        onTap: lat == null || lon == null ? null : () {
                          picked = LatLng(lat, lon);
                          mapController.move(picked, 16);
                          updateDialog(() {
                            searchResults = [];
                            searchError = null;
                          });
                        },
                      );
                    },
                  ),
                ),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: FlutterMap(
                    mapController: mapController,
                    options: MapOptions(
                      initialCenter: picked,
                      initialZoom: 11,
                      onTap: (_, point) {
                        picked = point;
                        updateDialog(() {});
                      },
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.nongchik.library',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: picked,
                            width: 52,
                            height: 52,
                            child: const Icon(Icons.location_on, color: Colors.red, size: 46),
                          ),
                        ],
                      ),
                      RichAttributionWidget(
                        attributions: const [TextSourceAttribution('OpenStreetMap contributors')],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'พิกัดที่เลือก: ${picked.latitude.toStringAsFixed(6)}, ${picked.longitude.toStringAsFixed(6)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('ยกเลิก')),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, picked),
            child: const Text('ใช้พิกัดนี้'),
          ),
        ],
      ),
    );
  }
}
