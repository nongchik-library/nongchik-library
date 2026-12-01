import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'data_detail_page.dart';
import 'data_list_page.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final client = Supabase.instance.client;
  final mapController = MapController();
  final searchController = TextEditingController();

  List<MapPoint> allPoints = [];
  List<MapPoint> filteredPoints = [];
  bool loading = true;
  String selectedCategory = 'ทั้งหมด';
  String selectedSubdistrict = 'ทั้งหมด';
  String search = '';
  String? error;

  final categories = const <String>[
    'ทั้งหมด',
    'แหล่งเรียนรู้',
    'ภูมิปัญญาท้องถิ่น',
    'ปราชญ์ชาวบ้าน',
    'บ้านหนังสือชุมชน',
    'ศกร.ระดับตำบล',
    'แหล่งท่องเที่ยวในตำบล',
    'อาหาร/ขนมโบราณในชุมชน',
    'มุมหนังสือหมู่บ้าน',
    'โครงการพัฒนาอาชีพชุมชน',
    'ห้องสมุดประชาชนอำเภอหนองจิก',
    'ห้องสมุดเคลื่อนที่สำหรับชาวตลาด',
  ];

  final categoryType = const <String, DataType>{
    'แหล่งเรียนรู้': DataType.learningResource,
    'ภูมิปัญญาท้องถิ่น': DataType.localWisdom,
    'ปราชญ์ชาวบ้าน': DataType.localScholar,
    'บ้านหนังสือชุมชน': DataType.communityBookHouse,
    'ศกร.ระดับตำบล': DataType.subdistrictLearningCenter,
    'แหล่งท่องเที่ยวในตำบล': DataType.touristAttraction,
    'อาหาร/ขนมโบราณในชุมชน': DataType.traditionalFood,
    'มุมหนังสือหมู่บ้าน': DataType.villageBookCorner,
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted) setState(() { loading = true; error = null; });
    try {
      final points = <MapPoint>[];

      // อ่านข้อมูลที่อนุมัติแล้วผ่าน Public View เท่านั้น เพื่อให้ผู้ใช้ทั่วไป
      // อ่านได้โดยไม่ต้องเปิดสิทธิ์ SELECT บนตารางต้นทาง (RLS)
      for (final type in DataType.values) {
        try {
          final rows = await client
              .from('public_${type.table}')
              .select('id, data, created_at')
              .order('created_at', ascending: false);

          for (final viewRow in List<Map<String, dynamic>>.from(rows)) {
            final payload = viewRow['data'];
            final raw = payload is Map
                ? Map<String, dynamic>.from(payload)
                : <String, dynamic>{};
            raw['id'] = viewRow['id'];
            raw['created_at'] = viewRow['created_at'];

            final details = _detailsMap(raw['details']);
            final lat = _firstNumber([
              raw['latitude'], raw['lat'], raw['gps_latitude'],
              details['latitude'], details['lat'], details['gps_latitude'],
            ]);
            final lng = _firstNumber([
              raw['longitude'], raw['lng'], raw['lon'], raw['gps_longitude'],
              details['longitude'], details['lng'], details['lon'], details['gps_longitude'],
            ]);
            if (!_validCoordinates(lat, lng)) continue;

            final name = [raw['name'], raw['title'], raw['resource_name'], raw['place_name']]
                .map((v) => v?.toString().trim() ?? '')
                .firstWhere((v) => v.isNotEmpty, orElse: () => type.title);
            final subdistrict = [raw['subdistrict'], raw['sub_district'], raw['tambon']]
                .map((v) => v?.toString().trim() ?? '')
                .firstWhere((v) => v.isNotEmpty, orElse: () => '');
            final description = [raw['description'], raw['detail'], raw['extra_info']]
                .map((v) => v?.toString().trim() ?? '')
                .firstWhere((v) => v.isNotEmpty, orElse: () => '');

            points.add(MapPoint(
              id: raw['id']?.toString() ?? '',
              name: name,
              subdistrict: subdistrict,
              description: description,
              latitude: lat!,
              longitude: lng!,
              category: type.title,
              type: type,
              row: raw,
            ));
          }
        } catch (e) {
          // หาก View ของหมวดใดมีปัญหา ให้หมวดอื่นยังโหลดได้
          debugPrint('โหลด Public View public_${type.table} ไม่สำเร็จ: $e');
        }
      }

      // โครงการพัฒนาอาชีพชุมชนเป็น Public View เพิ่มเติมนอก DataType หลัก
      try {
        final careerRows = await client
            .from('public_community_career_projects')
            .select('id, data, created_at')
            .order('created_at', ascending: false);
        for (final viewRow in List<Map<String, dynamic>>.from(careerRows)) {
          final payload = viewRow['data'];
          final raw = payload is Map
              ? Map<String, dynamic>.from(payload)
              : <String, dynamic>{};
          raw['id'] = viewRow['id'];
          raw['created_at'] = viewRow['created_at'];
          final details = _detailsMap(raw['details']);
          final lat = _firstNumber([
            raw['latitude'], raw['lat'], raw['gps_latitude'],
            details['latitude'], details['lat'], details['gps_latitude'],
          ]);
          final lng = _firstNumber([
            raw['longitude'], raw['lng'], raw['lon'], raw['gps_longitude'],
            details['longitude'], details['lng'], details['lon'], details['gps_longitude'],
          ]);
          if (!_validCoordinates(lat, lng)) continue;
          final name = [raw['name'], raw['project_name'], raw['title']]
              .map((v) => v?.toString().trim() ?? '')
              .firstWhere((v) => v.isNotEmpty, orElse: () => 'โครงการพัฒนาอาชีพชุมชน');
          points.add(MapPoint(
            id: raw['id']?.toString() ?? '',
            name: name,
            subdistrict: (raw['subdistrict'] ?? raw['tambon'] ?? '').toString(),
            description: (raw['description'] ?? raw['detail'] ?? '').toString(),
            latitude: lat!,
            longitude: lng!,
            category: 'โครงการพัฒนาอาชีพชุมชน',
            type: null,
            row: raw,
          ));
        }
      } catch (e) {
        debugPrint('โหลด Public View public_community_career_projects ไม่สำเร็จ: $e');
      }

      // ห้องสมุดประชาชนใช้โครงสร้าง public_library_items แยกต่างหาก
      try {
        final libraryRows = await client
            .from('public_library_items')
            .select()
            .eq('status', 'approved')
            .eq('is_public', true)
            .order('created_at', ascending: false);
        for (final raw in List<Map<String, dynamic>>.from(libraryRows)) {
          final details = _detailsMap(raw['details']);
          final lat = _firstNumber([
            details['latitude'], details['lat'], raw['latitude'], raw['lat'],
          ]);
          final lng = _firstNumber([
            details['longitude'], details['lng'], details['lon'],
            raw['longitude'], raw['lng'], raw['lon'],
          ]);
          if (!_validCoordinates(lat, lng)) continue;
          final address = (details['address'] ?? '').toString().trim();
          final description = (raw['description'] ?? '').toString().trim();
          points.add(MapPoint(
            id: raw['id']?.toString() ?? '',
            name: (raw['title'] ?? 'ห้องสมุดประชาชนอำเภอหนองจิก').toString(),
            subdistrict: (raw['subdistrict'] ?? 'หนองจิก').toString(),
            description: [description, if (address.isNotEmpty) 'ที่ตั้ง: $address']
                .where((v) => v.isNotEmpty).join('\n'),
            latitude: lat!,
            longitude: lng!,
            category: 'ห้องสมุดประชาชนอำเภอหนองจิก',
            type: null,
            row: raw,
            isPublicLibrary: true,
          ));
        }
      } catch (e) {
        debugPrint('โหลดข้อมูลห้องสมุดประชาชนไม่สำเร็จ: $e');
      }

      // ห้องสมุดเคลื่อนที่สำหรับชาวตลาด: อ่านจาก Public View เท่านั้น
      // View นี้คืนค่า id และ data โดย data มีพิกัดและรายละเอียดของตลาด
      try {
        final marketRows = await client
            .from('public_mobile_market_libraries')
            .select('id, data');
        for (final viewRow in List<Map<String, dynamic>>.from(marketRows)) {
          final payload = viewRow['data'];
          final raw = payload is Map
              ? Map<String, dynamic>.from(payload)
              : <String, dynamic>{};
          raw['id'] = viewRow['id'];
          final lat = _firstNumber([raw['latitude'], raw['lat']]);
          final lng = _firstNumber([raw['longitude'], raw['lng'], raw['lon']]);
          if (!_validCoordinates(lat, lng)) continue;

          final marketName = (raw['market_name'] ?? raw['name'] ?? 'ห้องสมุดเคลื่อนที่สำหรับชาวตลาด')
              .toString().trim();
          final addressParts = [
            raw['house_no'], raw['village_no'], raw['subdistrict'],
            raw['district'], raw['province'],
          ].map((v) => v?.toString().trim() ?? '')
           .where((v) => v.isNotEmpty).toList();
          final address = addressParts.join(' ');
          final responsible = [
            raw['responsible_first_name'], raw['responsible_last_name'],
          ].map((v) => v?.toString().trim() ?? '')
           .where((v) => v.isNotEmpty).join(' ');
          points.add(MapPoint(
            id: raw['id']?.toString() ?? '',
            name: marketName.isEmpty ? 'ห้องสมุดเคลื่อนที่สำหรับชาวตลาด' : marketName,
            subdistrict: (raw['subdistrict'] ?? '').toString(),
            description: [
              if (address.isNotEmpty) 'ที่ตั้ง: $address',
              if (responsible.isNotEmpty) 'ผู้รับผิดชอบ: $responsible',
              if ((raw['responsible_position'] ?? '').toString().trim().isNotEmpty)
                'ตำแหน่ง: ${raw['responsible_position']}',
              if ((raw['owner_phone'] ?? '').toString().trim().isNotEmpty)
                'โทรศัพท์: ${raw['owner_phone']}',
            ].join('\\n'),
            latitude: lat!,
            longitude: lng!,
            category: 'ห้องสมุดเคลื่อนที่สำหรับชาวตลาด',
            type: null,
            row: raw,
            isMarketLibrary: true,
          ));
        }
      } catch (e) {
        // ถ้า view ยังไม่มีหรืออ่านไม่ได้ ให้หมวดอื่นยังแสดงบนแผนที่ตามปกติ
        debugPrint('โหลดข้อมูลห้องสมุดเคลื่อนที่สำหรับชาวตลาดไม่สำเร็จ: $e');
      }

      if (!mounted) return;
      setState(() {
        allPoints = points;
        _applyFilters();
        loading = false;
      });
      if (points.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) mapController.move(
            LatLng(points.first.latitude, points.first.longitude), 11);
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() { loading = false; error = e.toString(); });
    }
  }

  // แปลงพิกัดที่อาจมาจาก Supabase เป็น num หรือ String ให้เป็น double
  // รองรับค่าว่างและรูปแบบข้อความที่มีช่องว่าง โดยไม่ทำให้หน้าแผนที่คอมไพล์พลาด
  double? _number(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    final text = value.toString().trim().replaceAll(',', '');
    if (text.isEmpty) return null;
    return double.tryParse(text);
  }

  double? _firstNumber(List<dynamic> values) {
    for (final value in values) {
      final parsed = _number(value);
      if (parsed != null) return parsed;
    }
    return null;
  }

  bool _validCoordinates(double? latitude, double? longitude) {
    return latitude != null && longitude != null &&
        latitude >= -90 && latitude <= 90 &&
        longitude >= -180 && longitude <= 180;
  }

  Map<String, dynamic> _detailsMap(dynamic value) {
    if (value is Map) return Map<String, dynamic>.from(value);
    if (value is String && value.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    return <String, dynamic>{};
  }

  void _applyFilters() {
    final q = search.trim().toLowerCase();
    final result = allPoints.where((p) {
      final categoryOk = selectedCategory == 'ทั้งหมด' || p.category == selectedCategory;
      final subOk = selectedSubdistrict == 'ทั้งหมด' || p.subdistrict == selectedSubdistrict;
      final text = '${p.name} ${p.subdistrict} ${p.description} ${p.category}'.toLowerCase();
      return categoryOk && subOk && (q.isEmpty || text.contains(q));
    }).toList();
    if (mounted) setState(() => filteredPoints = result);
  }

  List<String> get subdistricts {
    final values = allPoints.map((e) => e.subdistrict.trim()).where((e) => e.isNotEmpty).toSet().toList();
    values.sort();
    return ['ทั้งหมด', ...values];
  }

  Future<void> _openDirections(MapPoint p) async {
    final destination = '${p.latitude},${p.longitude}';
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$destination&travelmode=driving',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _openPoint(MapPoint p) {
    if (p.isPublicLibrary) {
      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Row(children: [
            const Icon(Icons.local_library_rounded, color: Color(0xFF168B9A)),
            const SizedBox(width: 8),
            Expanded(child: Text(p.name)),
          ]),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('ห้องสมุดประชาชนอำเภอหนองจิก',
                    style: TextStyle(color: Color(0xFF168B9A), fontWeight: FontWeight.bold)),
                if (p.subdistrict.isNotEmpty) Text('พื้นที่: ${p.subdistrict}'),
                const SizedBox(height: 8),
                Text(p.description.isEmpty ? 'ไม่มีรายละเอียดเพิ่มเติม' : p.description),
                const SizedBox(height: 10),
                Text('พิกัด GPS: ${p.latitude.toStringAsFixed(6)}, ${p.longitude.toStringAsFixed(6)}'),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('ปิด')),
            FilledButton.icon(
              onPressed: () => _openDirections(p),
              icon: const Icon(Icons.directions),
              label: const Text('นำทาง'),
            ),
          ],
        ),
      );
      return;
    }
    if (p.isMarketLibrary) {
      final row = p.row;
      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Row(children: [
            const Icon(Icons.storefront_rounded, color: Color(0xFFB7791F)),
            const SizedBox(width: 8),
            Expanded(child: Text(p.name)),
          ]),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('ห้องสมุดเคลื่อนที่สำหรับชาวตลาด',
                    style: TextStyle(color: Color(0xFFB7791F), fontWeight: FontWeight.bold)),
                if (p.subdistrict.isNotEmpty) Text('ตำบล ${p.subdistrict}'),
                const SizedBox(height: 8),
                Text(p.description.isEmpty ? 'ไม่มีรายละเอียดเพิ่มเติม' : p.description),
                const SizedBox(height: 10),
                Text('พิกัด GPS: ${p.latitude.toStringAsFixed(6)}, ${p.longitude.toStringAsFixed(6)}'),
                if ((row['owner_line_id'] ?? '').toString().trim().isNotEmpty)
                  Text('LINE: ${row['owner_line_id']}'),
                if ((row['owner_facebook'] ?? '').toString().trim().isNotEmpty)
                  Text('Facebook: ${row['owner_facebook']}'),
                if ((row['owner_tiktok'] ?? '').toString().trim().isNotEmpty)
                  Text('TikTok: ${row['owner_tiktok']}'),
                if ((row['youtube_url'] ?? '').toString().trim().isNotEmpty)
                  Text('YouTube: ${row['youtube_url']}'),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('ปิด')),
            FilledButton.icon(
              onPressed: () => _openDirections(p),
              icon: const Icon(Icons.directions),
              label: const Text('นำทางไปยังตลาด'),
            ),
          ],
        ),
      );
      return;
    }
    if (p.type == null) {
      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(p.name),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(p.category, style: TextStyle(color: _categoryColor(p.category), fontWeight: FontWeight.bold)),
                if (p.subdistrict.isNotEmpty) Text('พื้นที่: ${p.subdistrict}'),
                const SizedBox(height: 8),
                Text(p.description.isEmpty ? 'ไม่มีรายละเอียดเพิ่มเติม' : p.description),
                const SizedBox(height: 10),
                Text('พิกัด GPS: ${p.latitude.toStringAsFixed(6)}, ${p.longitude.toStringAsFixed(6)}'),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('ปิด')),
            FilledButton.icon(
              onPressed: () => _openDirections(p),
              icon: const Icon(Icons.directions), label: const Text('นำทาง'),
            ),
          ],
        ),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DataDetailPage(type: p.type!, row: p.row),
      ),
    );
  }

  Color _categoryColor(String category) {
    switch (category) {
      case 'แหล่งเรียนรู้': return Colors.green;
      case 'ภูมิปัญญาท้องถิ่น': return Colors.teal;
      case 'ปราชญ์ชาวบ้าน': return Colors.deepPurple;
      case 'บ้านหนังสือชุมชน': return Colors.blue;
      case 'ศกร.ระดับตำบล': return Colors.indigo;
      case 'แหล่งท่องเที่ยวในตำบล': return Colors.pink;
      case 'อาหาร/ขนมโบราณในชุมชน': return Colors.orange;
      case 'มุมหนังสือหมู่บ้าน': return const Color(0xFF7952B5);
      case 'โครงการพัฒนาอาชีพชุมชน': return const Color(0xFF008F87);
      case 'ห้องสมุดประชาชนอำเภอหนองจิก': return const Color(0xFF168B9A);
      case 'ห้องสมุดเคลื่อนที่สำหรับชาวตลาด': return const Color(0xFFB7791F);
      default: return Colors.orange;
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
              colors: [Color(0xFFC62828), Color(0xFFE53935), Color(0xFFFF8A80)],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: const Text(
              'แผนที่แหล่งเรียนรู้',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
            actions: [
              IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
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
            : error != null
                ? Center(
                    child: Container(
                      margin: const EdgeInsets.all(24),
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .92),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: .08),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Text(
                        'ไม่สามารถโหลดแผนที่ได้\n$error',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : Column(
                    children: [
                      _filters(),
                      Expanded(
                      child: Stack(
                        children: [
                          FlutterMap(
                            mapController: mapController,
                            options: MapOptions(
                              initialCenter: const LatLng(6.74, 101.18),
                              initialZoom: 10.5,
                              minZoom: 8,
                              maxZoom: 18,
                            ),
                            children: [
                              TileLayer(
                                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                userAgentPackageName: 'com.nongchik.library',
                              ),
                              MarkerLayer(
                                markers: filteredPoints.map((p) => Marker(
                                  point: LatLng(p.latitude, p.longitude),
                                  width: 44,
                                  height: 54,
                                  child: GestureDetector(
                                    onTap: () => _showPoint(p),
                                    child: Icon(Icons.location_on, size: 44, color: _categoryColor(p.category)),
                                  ),
                                )).toList(),
                              ),
                              RichAttributionWidget(
                                attributions: [
                                  TextSourceAttribution('OpenStreetMap contributors'),
                                ],
                              ),
                            ],
                          ),
                          Positioned(
                            left: 14,
                            top: 14,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFFE53935), Color(0xFFC62828)],
                                ),
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: .16),
                                    blurRadius: 14,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                                child: Text(
                                  'พบ ${filteredPoints.length} จุด',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (filteredPoints.isNotEmpty)
                            Positioned(
                              right: 14,
                              bottom: 14,
                              child: FloatingActionButton.extended(
                                onPressed: () {
                                  final p = filteredPoints.first;
                                  mapController.move(LatLng(p.latitude, p.longitude), 13);
                                },
                                icon: const Icon(Icons.my_location),
                                label: const Text('ไปจุดแรก'),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
      ),
    );
  }

  Widget _filters() {
    final compact = MediaQuery.sizeOf(context).width < 600;
    final chips = categories.where((v) => v != 'ทั้งหมด').map((category) {
      final selected = selectedCategory == category;
      final count = allPoints.where((p) => p.category == category).length;
      final type = categoryType[category];
      final color = _categoryColor(category);
      return FilterChip(
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
        selected: selected,
        avatar: Icon(
          type?.icon ?? (category == 'ห้องสมุดประชาชนอำเภอหนองจิก'
              ? Icons.local_library_rounded
              : (category == 'ห้องสมุดเคลื่อนที่สำหรับชาวตลาด'
                  ? Icons.storefront_rounded
                  : Icons.place)),
          size: 18,
          color: selected ? Colors.white : color,
        ),
        label: Text('$category ($count)'),
        selectedColor: color,
        checkmarkColor: Colors.white,
        labelStyle: TextStyle(
          color: selected ? Colors.white : null,
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        ),
        onSelected: (_) {
          setState(() => selectedCategory = selected ? 'ทั้งหมด' : category);
          _applyFilters();
        },
      );
    }).toList();

    return Container(
      margin: EdgeInsets.fromLTRB( compact ? 8 : 14, compact ? 8 : 12,
          compact ? 8 : 14, compact ? 6 : 12),
      padding: EdgeInsets.fromLTRB(compact ? 10 : 14, compact ? 10 : 14,
          compact ? 10 : 14, compact ? 8 : 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFFFFF), Color(0xFFF3FAFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFB2DFDB), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFE53935).withValues(alpha: .10),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: searchController,
            onChanged: (v) { search = v; _applyFilters(); },
            decoration: InputDecoration(
              isDense: compact,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12, vertical: compact ? 10 : 16),
              labelText: 'ค้นหาบนแผนที่',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: searchController.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        searchController.clear();
                        search = '';
                        _applyFilters();
                        setState(() {});
                      },
                      icon: const Icon(Icons.clear),
                    ),
              border: const OutlineInputBorder(),
            ),
          ),
          SizedBox(height: compact ? 7 : 8),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: selectedCategory,
                  isExpanded: true,
                  decoration: InputDecoration(
                    isDense: compact,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 10, vertical: compact ? 9 : 14),
                    labelText: 'หมวดข้อมูล',
                    border: const OutlineInputBorder(),
                  ),
                  items: categories.map((v) => DropdownMenuItem(
                    value: v,
                    child: Text(v, overflow: TextOverflow.ellipsis),
                  )).toList(),
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() => selectedCategory = v);
                    _applyFilters();
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: selectedSubdistrict,
                  isExpanded: true,
                  decoration: InputDecoration(
                    isDense: compact,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 10, vertical: compact ? 9 : 14),
                    labelText: 'ตำบล',
                    border: const OutlineInputBorder(),
                  ),
                  items: subdistricts.map((v) => DropdownMenuItem(
                    value: v,
                    child: Text(v, overflow: TextOverflow.ellipsis),
                  )).toList(),
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() => selectedSubdistrict = v);
                    _applyFilters();
                  },
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 6 : 10),
          if (!compact) ...[
            const Text(
              'หัวข้อข้อมูลทั้งหมด',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 6),
            Wrap(spacing: 8, runSpacing: 8, children: chips),
          ] else ...[
            const Text(
              'เลื่อนเพื่อเลือกหมวดข้อมูล',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11,
                  color: Color(0xFF536A78)),
            ),
            const SizedBox(height: 3),
            SizedBox(
              height: 40,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(children: [
                  FilterChip(
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    selected: selectedCategory == 'ทั้งหมด',
                    label: const Text('ทั้งหมด'),
                    onSelected: (_) {
                      setState(() => selectedCategory = 'ทั้งหมด');
                      _applyFilters();
                    },
                  ),
                  const SizedBox(width: 6),
                  ...chips.expand((chip) => [chip, const SizedBox(width: 6)]),
                ]),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showPoint(MapPoint p) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                CircleAvatar(backgroundColor: _categoryColor(p.category).withValues(alpha: 0.15), foregroundColor: _categoryColor(p.category), child: const Icon(Icons.location_on)),
                const SizedBox(width: 12),
                Expanded(child: Text(p.name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold))),
              ]),
              const SizedBox(height: 10),
              Text(p.category, style: TextStyle(color: _categoryColor(p.category), fontWeight: FontWeight.bold)),
              if (p.subdistrict.isNotEmpty) Text('ตำบล ${p.subdistrict}'),
              const SizedBox(height: 6),
              Text('พิกัด: ${p.latitude.toStringAsFixed(6)}, ${p.longitude.toStringAsFixed(6)}'),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _openDirections(p),
                  icon: const Icon(Icons.directions),
                  label: const Text('นำทางไปยังสถานที่นี้'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(width: double.infinity, child: OutlinedButton.icon(
                onPressed: () { Navigator.pop(sheetContext); _openPoint(p); },
                icon: const Icon(Icons.info_outline), label: const Text('ดูรายละเอียด'),
              )),
            ],
          ),
        ),
      ),
    );
  }
}

class MapPoint {
  final String id;
  final String name;
  final String subdistrict;
  final String description;
  final double latitude;
  final double longitude;
  final String category;
  final DataType? type;
  final Map<String, dynamic> row;
  final bool isPublicLibrary;
  final bool isMarketLibrary;

  const MapPoint({
    required this.id,
    required this.name,
    required this.subdistrict,
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.category,
    required this.type,
    required this.row,
    this.isPublicLibrary = false,
    this.isMarketLibrary = false,
  });
}
