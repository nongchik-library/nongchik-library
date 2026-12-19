import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/google_drive_service.dart';

import 'data_list_page.dart';

class DataFormPage extends StatefulWidget {
  final DataType type;
  final Map<String, dynamic>? row;
  const DataFormPage({super.key, required this.type, this.row});

  @override
  State<DataFormPage> createState() => _DataFormPageState();
}

class _DataFormPageState extends State<DataFormPage> {
  final client = Supabase.instance.client;
  final formKey = GlobalKey<FormState>();
  final picker = ImagePicker();
  final drive = GoogleDriveService();

  late final TextEditingController name;
  late final TextEditingController firstName;
  late final TextEditingController lastName;
  late final TextEditingController gender;
  late final TextEditingController birthDate;
  late final TextEditingController educationLevel;
  late final TextEditingController currentOccupation;
  late final TextEditingController responsibleTeacher;
  late final TextEditingController learningProcess;
  late final TextEditingController description;
  late final TextEditingController backgroundHistory;
  late final TextEditingController resourceHistory;
  late final TextEditingController awards;
  late final TextEditingController subdistrict;
  late final TextEditingController address;
  late final TextEditingController contact;
  late final TextEditingController position;
  late final TextEditingController phone;
  late final TextEditingController lineId;
  late final TextEditingController facebook;
  late final TextEditingController tiktok;
  final List<TextEditingController> youtubeTitles = [];
  final List<TextEditingController> youtubeUrls = [];
  late final TextEditingController extra;
  late final TextEditingController buildingUse;
  late final TextEditingController permissionCase;
  late final TextEditingController independence;
  late final TextEditingController weekdayHours;
  late final TextEditingController weekendHours;
  late final TextEditingController openingDays;
  late final TextEditingController learnerCapacity;
  late final TextEditingController parkingCapacity;
  late final TextEditingController internet;
  late final TextEditingController waterSupply;
  late final TextEditingController electricity;
  late final TextEditingController toilet;
  late final TextEditingController notebook;
  late final TextEditingController desktop;
  late final TextEditingController tv;
  late final TextEditingController tablet;
  late final TextEditingController projector;
  late final TextEditingController tables;
  late final TextEditingController chairs;
  late final TextEditingController latitude;
  late final TextEditingController longitude;

  final List<XFile> newImages = [];
  XFile? newPersonImage;
  final List<PlatformFile> newCertificates = [];
  List<String> photoPaths = [];
  List<String> certificatePaths = [];
  List<String> photoDriveIds = [];
  List<String> certificateDriveIds = [];
  String personPhotoDriveId = '';
  bool saving = false;
  bool loadingProfile = true;
  bool isAdmin = false;
  bool active = true;
  String assignedSubdistrict = '';

  static const subdistrictOptions = [
    'เกาะเปาะ','ลิปะสะโง','คอลอตันหยง','ดอนรัก','ดาโต๊ะ','ตุยง',
    'ท่ากำชำ','บางเขา','บางตาวา','บ่อทอง','ปุโละปุโย','ยาบี',
  ];

  bool get editing => widget.row != null;

  // library_files.category in Supabase accepts only the controlled values
  // used by the File Library UI.  Keep the human-readable DataType title
  // for the app UI, but send the database-safe category code to Drive.
  String get uploadCategory {
    switch (widget.type) {
      case DataType.learningResource:
        return 'learning_resource';
      case DataType.localWisdom:
        return 'local_wisdom';
      case DataType.localScholar:
        return 'scholar';
      case DataType.communityBookHouse:
      case DataType.subdistrictLearningCenter:
      case DataType.touristAttraction:
      case DataType.traditionalFood:
      case DataType.villageBookCorner:
        return 'other';
    }
  }

  @override
  void initState() {
    super.initState();
    final r = widget.row;
    name = TextEditingController(text: r?['name']?.toString() ?? '');
    firstName = TextEditingController(text: r?['first_name']?.toString() ?? '');
    lastName = TextEditingController(text: r?['last_name']?.toString() ?? '');
    gender = TextEditingController(text: r?['gender']?.toString() ?? '');
    birthDate = TextEditingController(text: r?['birth_date']?.toString() ?? '');
    educationLevel = TextEditingController(text: r?['education_level']?.toString() ?? '');
    currentOccupation = TextEditingController(text: r?['current_occupation']?.toString() ?? '');
    responsibleTeacher = TextEditingController(text: r?['responsible_teacher']?.toString() ?? '');
    learningProcess = TextEditingController(text: r?['learning_process']?.toString() ?? '');
    description = TextEditingController(text: r?['description']?.toString() ?? '');
    backgroundHistory = TextEditingController(text: r?['background_history']?.toString() ?? '');
    resourceHistory = TextEditingController(text: r?['resource_history']?.toString() ?? '');
    awards = TextEditingController(text: r?['awards']?.toString() ?? '');
    subdistrict = TextEditingController(text: r?['subdistrict']?.toString() ?? '');
    address = TextEditingController(text: r?['address']?.toString() ?? '');
    contact = TextEditingController(text: r?['contact']?.toString() ?? '');
    position = TextEditingController(text: r?['position']?.toString() ?? '');
    phone = TextEditingController(text: r?['contact_phone']?.toString() ?? '');
    lineId = TextEditingController(text: r?['contact_line']?.toString() ?? '');
    facebook = TextEditingController(text: r?['contact_facebook']?.toString() ?? '');
    tiktok = TextEditingController(text: r?['contact_tiktok']?.toString() ?? '');
    final savedYoutube = r?['youtube_links'];
    if (savedYoutube is List && savedYoutube.isNotEmpty) {
      for (final item in savedYoutube) {
        if (item is Map) {
          youtubeTitles.add(TextEditingController(text: item['title']?.toString() ?? ''));
          youtubeUrls.add(TextEditingController(text: item['url']?.toString() ?? ''));
        }
      }
    }
    if (youtubeTitles.isEmpty) _addYoutubeLink();
    extra = TextEditingController(text: r?['extra_info']?.toString() ?? '');
    buildingUse = TextEditingController(text: r?['building_use']?.toString() ?? '');
    permissionCase = TextEditingController(text: r?['permission_case']?.toString() ?? '');
    independence = TextEditingController(text: r?['independence']?.toString() ?? '');
    weekdayHours = TextEditingController(text: r?['weekday_hours']?.toString() ?? '');
    weekendHours = TextEditingController(text: r?['weekend_hours']?.toString() ?? '');
    openingDays = TextEditingController(text: r?['opening_days']?.toString() ?? '');
    learnerCapacity = TextEditingController(text: r?['learner_capacity']?.toString() ?? '');
    parkingCapacity = TextEditingController(text: r?['parking_capacity']?.toString() ?? '');
    internet = TextEditingController(text: r?['internet']?.toString() ?? '');
    waterSupply = TextEditingController(text: r?['water_supply']?.toString() ?? '');
    electricity = TextEditingController(text: r?['electricity']?.toString() ?? '');
    toilet = TextEditingController(text: r?['toilet']?.toString() ?? '');
    notebook = TextEditingController(text: r?['notebook']?.toString() ?? '');
    desktop = TextEditingController(text: r?['desktop']?.toString() ?? '');
    tv = TextEditingController(text: r?['tv']?.toString() ?? '');
    tablet = TextEditingController(text: r?['tablet']?.toString() ?? '');
    projector = TextEditingController(text: r?['projector']?.toString() ?? '');
    tables = TextEditingController(text: r?['tables']?.toString() ?? '');
    chairs = TextEditingController(text: r?['chairs']?.toString() ?? '');
    latitude = TextEditingController(text: r?['latitude']?.toString() ?? '');
    longitude = TextEditingController(text: r?['longitude']?.toString() ?? '');
    photoPaths = _stringList(r?['photo_paths']);
    certificatePaths = _stringList(r?['certificate_paths']);
    photoDriveIds = _stringList(r?['photo_drive_ids']);
    certificateDriveIds = _stringList(r?['certificate_drive_ids']);
    personPhotoDriveId = r?['person_photo_drive_id']?.toString() ?? '';
    _loadProfile();
  }

  void _addYoutubeLink() {
    youtubeTitles.add(TextEditingController());
    youtubeUrls.add(TextEditingController());
  }

  List<String> _stringList(dynamic value) {
    if (value is List) return value.map((e) => e.toString()).toList();
    return <String>[];
  }

  Future<void> _loadProfile() async {
    final user = client.auth.currentUser;
    if (user == null) {
      if (mounted) setState(() => loadingProfile = false);
      return;
    }
    try {
      final p = await client.from('profiles').select('role,subdistrict,is_active').eq('id', user.id).maybeSingle();
      if (!mounted) return;
      final admin = p?['role']?.toString() == 'admin';
      final assigned = p?['subdistrict']?.toString() ?? '';
      final isActive = p?['is_active'] != false;
      setState(() {
        isAdmin = admin;
        assignedSubdistrict = assigned;
        active = isActive;
        loadingProfile = false;
        if (!editing && !admin && assigned.isNotEmpty) subdistrict.text = assigned;
      });
    } catch (_) {
      if (mounted) setState(() => loadingProfile = false);
    }
  }

  @override
  void dispose() {
    for (final c in [name, firstName, lastName, gender, birthDate, educationLevel, currentOccupation, responsibleTeacher, learningProcess, description, backgroundHistory, resourceHistory, awards, subdistrict, address, contact, position, phone, lineId, facebook, tiktok, extra, buildingUse, permissionCase, independence, weekdayHours, weekendHours, openingDays, learnerCapacity, parkingCapacity, internet, waterSupply, electricity, toilet, notebook, desktop, tv, tablet, projector, tables, chairs, latitude, longitude, ...youtubeTitles, ...youtubeUrls]) {
      c.dispose();
    }
    super.dispose();
  }

  Color get _accent => widget.type.accentColor;
  Color get _accentText => Color.lerp(_accent, Colors.black, .24)!;

  List<Color> get _gradientColors => [
    Color.lerp(_accent, Colors.black, .34)!,
    _accent,
    Color.lerp(_accent, Colors.white, .30)!,
  ];

  BoxDecoration get _pageDecoration => BoxDecoration(
    gradient: LinearGradient(
      colors: [Color(0xFF073747), Color(0xFF0A4052), Color(0xFF062F43)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  );

  InputDecoration decoration(String label, IconData icon) => InputDecoration(
    labelText: label,
    labelStyle: TextStyle(color: _accentText, fontWeight: FontWeight.w800, fontSize: 14),
    floatingLabelStyle: TextStyle(color: _accentText, fontWeight: FontWeight.w900, fontSize: 13),
    floatingLabelBehavior: FloatingLabelBehavior.always,
    hintStyle: TextStyle(color: _accentText.withOpacity(.62), fontSize: 14),
    prefixIcon: Icon(icon, color: _accent),
    filled: true,
    fillColor: Colors.white.withOpacity(.96),
    contentPadding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: _accent.withOpacity(.24))),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: _accent.withOpacity(.32))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: _accent, width: 2)),
    errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.redAccent)),
    focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.redAccent, width: 2)),
  );

  Widget card(String title, IconData icon, Widget child) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      color: Colors.white,
      shadowColor: _accent.withOpacity(.10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: BorderSide(color: _accent.withOpacity(.30), width: 1)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: LinearGradient(
                  colors: _gradientColors,
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
              ),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: _accentText))),
          ]),
          const SizedBox(height: 16),
          child,
        ]),
      ),
    );
  }

  Future<void> pickImages() async {
    try {
      final files = await picker.pickMultiImage(imageQuality: 85);
      if (files.isNotEmpty && mounted) setState(() => newImages.addAll(files));
    } catch (e) { if (mounted) _error('เลือกรูปไม่สำเร็จ: $e'); }
  }

  Future<void> pickPersonImage() async {
    try {
      final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 90);
      if (file != null && mounted) setState(() => newPersonImage = file);
    } catch (e) {
      if (mounted) _error('เลือกรูปบุคคลไม่สำเร็จ: $e');
    }
  }

  Future<String> uploadPersonImage(XFile file, String uid) async {
    final bytes = await file.readAsBytes();
    final result = await drive.upload(
      bytes: bytes,
      fileName: file.name,
      mimeType: file.mimeType ?? 'image/jpeg',
      folderName: '${subdistrict.text.trim()}/${widget.type.title}/ภาพบุคคล',
      category: uploadCategory,
      subdistrict: subdistrict.text.trim(),
    );
    return (result['id'] ?? '').toString();
  }

  Future<void> pickCertificates() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: true, withData: true, type: FileType.custom,
        allowedExtensions: ['pdf','jpg','jpeg','png','doc','docx'],
      );
      if (result == null || !mounted) return;
      final files = result.files.where((f) => f.bytes != null).toList();
      setState(() => newCertificates.addAll(files));
    } catch (e) { if (mounted) _error('เลือกเกียรติบัตรไม่สำเร็จ: $e'); }
  }

  Future<String> uploadImage(XFile file, String uid) async {
    final bytes = await file.readAsBytes();
    final result = await drive.upload(
      bytes: bytes,
      fileName: file.name,
      mimeType: file.mimeType ?? 'image/jpeg',
      folderName: '${subdistrict.text.trim()}/${widget.type.title}',
      category: uploadCategory,
      subdistrict: subdistrict.text.trim(),
    );
    photoDriveIds.add((result['id'] ?? '').toString());
    return '';
  }

  Future<String> uploadCertificate(PlatformFile file, String uid) async {
    final bytes = file.bytes;
    if (bytes == null) throw Exception('ไม่สามารถอ่านไฟล์ ${file.name} ได้');
    final ext = (file.extension ?? '').toLowerCase();
    final mime = switch (ext) {
      'pdf' => 'application/pdf',
      'doc' => 'application/msword',
      'docx' => 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'png' => 'image/png',
      _ => 'image/jpeg',
    };
    final result = await drive.upload(
      bytes: bytes,
      fileName: file.name,
      mimeType: mime,
      folderName: '${subdistrict.text.trim()}/${widget.type.title}/ภาพเกียรติบัตร',
      category: uploadCategory,
      subdistrict: subdistrict.text.trim(),
    );
    certificateDriveIds.add((result['id'] ?? '').toString());
    return '';
  }

  Future<void> captureGps() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) throw Exception('กรุณาเปิดบริการตำแหน่งของเครื่อง');
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) throw Exception('ไม่ได้รับอนุญาตให้ใช้ตำแหน่ง');
      final p = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high));
      if (!mounted) return;
      setState(() {
        latitude.text = p.latitude.toStringAsFixed(6);
        longitude.text = p.longitude.toStringAsFixed(6);
      });
      _ok('ดึงพิกัด GPS ปัจจุบันแล้ว');
    } catch (e) { if (mounted) _error(e.toString().replaceFirst('Exception: ', '')); }
  }

  LatLng? get gps {
    final a = double.tryParse(latitude.text.trim());
    final b = double.tryParse(longitude.text.trim());
    if (a == null || b == null || a < -90 || a > 90 || b < -180 || b > 180) return null;
    return LatLng(a, b);
  }

  Future<void> chooseFromMap() async {
    final start = gps ?? const LatLng(6.74, 101.18);
    LatLng picked = start;
    final mapController = MapController();
    final searchController = TextEditingController();
    List<Map<String, dynamic>> searchResults = [];
    bool searching = false;
    String? searchError;

    Future<void> searchPlaces(
      String query,
      void Function(void Function()) updateDialog,
    ) async {
      if (query.trim().isEmpty) {
        updateDialog(() {
          searchResults = [];
          searchError = null;
        });
        return;
      }
      updateDialog(() {
        searching = true;
        searchError = null;
        searchResults = [];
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
        final response = await http.get(
          uri,
          headers: const {
            'User-Agent': 'NongchikPublicPortal/1.0 (Flutter map location search)',
            'Accept-Language': 'th,en',
          },
        );
        if (response.statusCode != 200) {
          throw Exception('ค้นหาสถานที่ไม่สำเร็จ (${response.statusCode})');
        }
        final decoded = jsonDecode(response.body);
        final results = (decoded as List)
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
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

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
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
                      onPressed: () => searchPlaces(searchController.text, updateDialog),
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
                      child: Text(
                        searchError!,
                        style: TextStyle(color: Theme.of(context).colorScheme.error),
                      ),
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
                          onTap: lat == null || lon == null
                              ? null
                              : () {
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
                        initialCenter: start,
                        initialZoom: gps == null ? 11 : 16,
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
                              child: const Icon(
                                Icons.location_on,
                                color: Colors.red,
                                size: 46,
                              ),
                            ),
                          ],
                        ),
                        RichAttributionWidget(
                          attributions: const [
                            TextSourceAttribution('OpenStreetMap contributors'),
                          ],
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
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('ยกเลิก'),
            ),
            FilledButton(
              onPressed: () {
                latitude.text = picked.latitude.toStringAsFixed(6);
                longitude.text = picked.longitude.toStringAsFixed(6);
                Navigator.pop(dialogContext);
                if (mounted) setState(() {});
              },
              child: const Text('ใช้พิกัดนี้'),
            ),
          ],
        ),
      ),
    );
    searchController.dispose();
  }

  Future<void> save() async {
    if (!(formKey.currentState?.validate() ?? false)) return;
    if (saving) return;
    setState(() => saving = true);
    try {
      final user = client.auth.currentUser;
      if (user == null) throw Exception('กรุณาเข้าสู่ระบบก่อน');
      final p = await client.from('profiles').select('role,subdistrict,is_active').eq('id', user.id).maybeSingle();
      if (p == null) throw Exception('ไม่พบข้อมูลบัญชี');
      if (p['is_active'] == false) throw Exception('บัญชีถูกปิดการใช้งาน');
      final admin = p['role']?.toString() == 'admin';
      final assigned = p['subdistrict']?.toString() ?? '';
      if (!admin && assigned.isEmpty) throw Exception('บัญชียังไม่ได้กำหนดตำบลที่รับผิดชอบ');
      final selectedSub = admin ? subdistrict.text.trim() : assigned;
      if (selectedSub.isEmpty) throw Exception('กรุณาเลือกตำบล');

      final allPhotos = photoPaths.where((e) => e.trim().isNotEmpty).toList();
      final allCertificates = certificatePaths.where((e) => e.trim().isNotEmpty).toList();
      for (final image in newImages) allPhotos.add(await uploadImage(image, user.id));
      for (final cert in newCertificates) allCertificates.add(await uploadCertificate(cert, user.id));
      if (newPersonImage != null) {
        personPhotoDriveId = await uploadPersonImage(newPersonImage!, user.id);
      }

      final lat = double.tryParse(latitude.text.trim());
      final lng = double.tryParse(longitude.text.trim());
      if ((lat == null) != (lng == null)) throw Exception('กรุณากรอก Latitude และ Longitude ให้ครบทั้งสองช่อง');
      if (lat != null && (lat < -90 || lat > 90 || lng! < -180 || lng > 180)) throw Exception('พิกัดไม่ถูกต้อง');

      final payload = <String, dynamic>{
        'name': name.text.trim(),
        'first_name': firstName.text.trim(),
        'last_name': lastName.text.trim(),
        if (widget.type != DataType.subdistrictLearningCenter) ...{
          'gender': gender.text.trim(),
          'birth_date': birthDate.text.trim(),
          'education_level': educationLevel.text.trim(),
          'current_occupation': currentOccupation.text.trim(),
          'responsible_teacher': responsibleTeacher.text.trim(),
        },
        'person_photo_drive_id': personPhotoDriveId.trim().isEmpty ? null : personPhotoDriveId.trim(),
        'description': description.text.trim(),
        'background_history': backgroundHistory.text.trim(), 'resource_history': resourceHistory.text.trim(),
        if (widget.type != DataType.subdistrictLearningCenter) 'learning_process': learningProcess.text.trim(),
        'awards': awards.text.trim(), 'certificate_paths': allCertificates,
        'photo_drive_ids': photoDriveIds.where((e) => e.trim().isNotEmpty).toList(),
        'certificate_drive_ids': certificateDriveIds.where((e) => e.trim().isNotEmpty).toList(),
        'subdistrict': selectedSub, 'address': address.text.trim(), 'contact': contact.text.trim(), 'position': position.text.trim(), 'contact_phone': phone.text.trim(), 'contact_line': lineId.text.trim(), 'contact_facebook': facebook.text.trim(), 'contact_tiktok': tiktok.text.trim(),
        'youtube_links': List.generate(youtubeTitles.length, (i) => {'title': youtubeTitles[i].text.trim(), 'url': youtubeUrls[i].text.trim()})
            .where((e) => (e['title'] as String).isNotEmpty && (e['url'] as String).isNotEmpty).toList(),
        'extra_info': extra.text.trim(),
        'building_use': buildingUse.text.trim(),
        'permission_case': permissionCase.text.trim(),
        'independence': independence.text.trim(),
        'weekday_hours': weekdayHours.text.trim(),
        'weekend_hours': weekendHours.text.trim(),
        'opening_days': openingDays.text.trim(),
        'learner_capacity': _nullableInt(learnerCapacity.text),
        'parking_capacity': _nullableInt(parkingCapacity.text),
        'internet': internet.text.trim(),
        'water_supply': waterSupply.text.trim(),
        'electricity': electricity.text.trim(),
        'toilet': toilet.text.trim(),
        'notebook': notebook.text.trim(),
        'desktop': desktop.text.trim(),
        'tv': tv.text.trim(),
        'tablet': tablet.text.trim(),
        'projector': projector.text.trim(),
        'tables': tables.text.trim(),
        'chairs': chairs.text.trim(),
        'latitude': lat, 'longitude': lng, 'photo_paths': allPhotos,
        // Admin edits must not silently change the review state.
        // Teacher edits/resubmissions always return to the pending queue.
        'status': editing && admin ? widget.row!['status'] : 'pending',
      };
      if (editing) {
        await client.from(widget.type.table).update(payload).eq('id', widget.row!['id']);
      } else {
        payload['created_by'] = user.id;
        await client.from(widget.type.table).insert(payload);
      }
      if (!mounted) return;
      _ok('บันทึกข้อมูลสำเร็จ • ส่งให้ห้องสมุดตรวจสอบแล้ว');
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) _error('บันทึกไม่สำเร็จ\n$e');
    } finally { if (mounted) setState(() => saving = false); }
  }

  Widget _youtubeLinksEditor() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: _accent.withOpacity(.28))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [const Icon(Icons.play_circle_fill, color: Color(0xFFE62117)), const SizedBox(width: 8), const Expanded(child: Text('YouTube (เพิ่มได้หลายลิงก์)', style: TextStyle(fontWeight: FontWeight.w800))), TextButton.icon(onPressed: () => setState(_addYoutubeLink), icon: const Icon(Icons.add), label: const Text('เพิ่มลิงก์'))]),
      ...List.generate(youtubeTitles.length, (i) => Padding(padding: const EdgeInsets.only(top: 10), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Column(children: [TextFormField(controller: youtubeTitles[i], decoration: InputDecoration(labelText: 'ชื่อเรื่องวิดีโอ ${i + 1}', border: const OutlineInputBorder(), isDense: true)), const SizedBox(height: 8), TextFormField(controller: youtubeUrls[i], keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'ลิงก์ YouTube', hintText: 'https://www.youtube.com/watch?v=...', border: OutlineInputBorder(), isDense: true))])),
        IconButton(tooltip: 'ลบลิงก์นี้', onPressed: youtubeTitles.length == 1 ? null : () => setState(() { youtubeTitles.removeAt(i).dispose(); youtubeUrls.removeAt(i).dispose(); }), icon: const Icon(Icons.delete_outline, color: Colors.red)),
      ]))),
      const SizedBox(height: 5), Text('กรอกชื่อเรื่องและ URL ให้ครบทั้งสองช่อง ระบบจึงจะบันทึกลิงก์นั้น', style: TextStyle(fontSize: 11, color: _accentText.withOpacity(.78))),
    ]),
  );

  int? _nullableInt(String value) {
    final text = value.trim();
    if (text.isEmpty) return null;
    final parsed = int.tryParse(text);
    if (parsed == null) throw Exception('กรุณากรอกจำนวนเป็นตัวเลขจำนวนเต็ม');
    return parsed;
  }

  void _ok(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  void _error(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s), duration: const Duration(seconds: 8)));

  @override
  Widget build(BuildContext context) {
    final selected = subdistrictOptions.contains(subdistrict.text)
        ? subdistrict.text
        : null;

    return Theme(
      data: Theme.of(context).copyWith(
        // ใช้สีประจำหมวดหมู่กับตัวอักษรทั้งหมดที่อยู่บนการ์ดพื้นขาว
        // โดยใช้เฉดสีเข้มเพื่อให้อ่านชัดเจนและมี contrast เพียงพอ
        textTheme: Theme.of(context).textTheme.apply(
          bodyColor: _accentText,
          displayColor: _accentText,
        ),
        iconTheme: IconThemeData(color: _accent),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: _accentText,
            textStyle: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        colorScheme: Theme.of(context).colorScheme.copyWith(primary: _accent),
      ),
      child: Scaffold(
      appBar: AppBar(
        elevation: 0,
        foregroundColor: Colors.white,
        backgroundColor: Colors.transparent,
        flexibleSpace: Container(decoration: BoxDecoration(gradient: LinearGradient(colors: _gradientColors, begin: Alignment.centerLeft, end: Alignment.centerRight))),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Row(children: [
          Container(width: 36, height: 36, decoration: BoxDecoration(color: Colors.white.withOpacity(.18), borderRadius: BorderRadius.circular(11)), child: Icon(widget.type.icon, size: 21, color: Colors.white)),
          const SizedBox(width: 10),
          Flexible(child: Text(editing ? 'แก้ไข${widget.type.displayTitle}' : 'เพิ่ม${widget.type.displayTitle}', style: const TextStyle(fontWeight: FontWeight.w800))),
        ]),
      ),
      body: Container(
        decoration: _pageDecoration,
        child: SafeArea(
        child: Form(
          key: formKey,
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(gradient: LinearGradient(colors: _gradientColors), borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: _accent.withOpacity(.18), blurRadius: 16, offset: const Offset(0, 7))]),
                child: Row(children: [
                  Container(width: 50, height: 50, decoration: BoxDecoration(color: Colors.white.withOpacity(.18), borderRadius: BorderRadius.circular(16)), child: Icon(widget.type.icon, color: Colors.white, size: 28)),
                  const SizedBox(width: 13),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(editing ? 'ปรับปรุงข้อมูล${widget.type.displayTitle}' : 'เพิ่มข้อมูล${widget.type.displayTitle}', style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    Text('กรอกข้อมูลให้ครบถ้วน เพื่อจัดเก็บเป็นฐานข้อมูลคุณภาพของชุมชน', style: TextStyle(color: Colors.white.withOpacity(.9), fontSize: 12.5)),
                  ])),
                ]),
              ),
              if (!active)
                Container(
                  padding: const EdgeInsets.all(14),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Text('บัญชีนี้ถูกปิดการใช้งาน'),
                ),

              card(
                'ข้อมูลหลัก',
                Icons.info_outline,
                Column(
                  children: [
                    TextFormField(
                      controller: name,
                      decoration: decoration('ชื่อ${widget.type.displayTitle} *', Icons.title),
                      validator: (v) => v == null || v.trim().isEmpty ? 'กรุณาระบุชื่อ' : null,
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: firstName,
                            decoration: decoration('ชื่อ', Icons.person_outline),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: lastName,
                            decoration: decoration('นามสกุล', Icons.person_outline),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: description,
                      maxLines: 4,
                      decoration: decoration('รายละเอียด', Icons.description_outlined),
                    ),
                    const SizedBox(height: 18),
                    if (loadingProfile) const LinearProgressIndicator(minHeight: 3),
                    if (!loadingProfile) ...[
                      const SizedBox(height: 8),
                      if (!isAdmin && assignedSubdistrict.isEmpty)
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text('ยังไม่ได้กำหนดตำบลที่รับผิดชอบ', style: TextStyle(color: Colors.red)),
                        )
                      else
                        DropdownButtonFormField<String>(
                          value: selected,
                          isExpanded: true,
                          decoration: decoration(widget.type == DataType.subdistrictLearningCenter ? 'ศกร.ระดับตำบล *' : 'ตำบล *', Icons.location_city),
                          items: subdistrictOptions
                              .map((s) => DropdownMenuItem<String>(value: s, child: Text(widget.type == DataType.subdistrictLearningCenter ? 'ศกร.ระดับตำบล $s' : s)))
                              .toList(),
                          onChanged: isAdmin
                              ? (v) {
                                  if (v != null) setState(() => subdistrict.text = v);
                                }
                              : null,
                          validator: (_) => subdistrict.text.trim().isEmpty ? (widget.type == DataType.subdistrictLearningCenter ? 'กรุณาเลือก ศกร.ระดับตำบล' : 'กรุณาเลือกตำบล') : null,
                        ),
                    ],
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: address,
                      maxLines: 2,
                      decoration: decoration('ที่อยู่ / สถานที่', Icons.place_outlined),
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: contact,
                      decoration: decoration('ผู้รับผิดชอบ', Icons.person_outline),
                    ),
                    const SizedBox(height: 18),
                    if (widget.type == DataType.subdistrictLearningCenter) ...[
                      TextFormField(
                        controller: position,
                        decoration: decoration('ตำแหน่ง', Icons.badge_outlined),
                      ),
                      const SizedBox(height: 18),
                      TextFormField(
                        controller: phone,
                        keyboardType: TextInputType.phone,
                        decoration: decoration('เบอร์โทรศัพท์', Icons.phone_outlined),
                      ),
                      const SizedBox(height: 18),
                    ],
                    TextFormField(
                      controller: lineId,
                      decoration: decoration('ID Line', Icons.chat_bubble_outline),
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: facebook,
                      decoration: decoration('Facebook', Icons.facebook),
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: tiktok,
                      decoration: decoration('TikTok', Icons.music_note_outlined),
                    ),
                    const SizedBox(height: 18),
                    _youtubeLinksEditor(),
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: extra,
                      maxLines: 4,
                      decoration: decoration(_extraLabel, Icons.notes_outlined),
                    ),
                  ],
                ),
              ),

              if (widget.type != DataType.subdistrictLearningCenter) ...[
                card(
                  'ข้อมูลบุคคลและผู้รับผิดชอบ',
                  Icons.badge_outlined,
                  Column(
                    children: [
                      DropdownButtonFormField<String>(
                        value: ['ชาย', 'หญิง', 'อื่น ๆ'].contains(gender.text) ? gender.text : null,
                        isExpanded: true,
                        decoration: decoration('เพศ', Icons.wc_outlined),
                        items: const [
                          DropdownMenuItem(value: 'ชาย', child: Text('ชาย')),
                          DropdownMenuItem(value: 'หญิง', child: Text('หญิง')),
                          DropdownMenuItem(value: 'อื่น ๆ', child: Text('อื่น ๆ')),
                        ],
                        onChanged: (v) => setState(() => gender.text = v ?? ''),
                      ),
                      const SizedBox(height: 18),
                      TextFormField(
                        controller: birthDate,
                        decoration: decoration('วัน เดือน ปี เกิด', Icons.cake_outlined).copyWith(
                          hintText: 'เช่น 15/08/2525',
                        ),
                      ),
                      const SizedBox(height: 18),
                      TextFormField(
                        controller: educationLevel,
                        decoration: decoration('จบการศึกษาระดับ', Icons.school_outlined),
                      ),
                      const SizedBox(height: 18),
                      TextFormField(
                        controller: currentOccupation,
                        decoration: decoration('อาชีพปัจจุบัน', Icons.work_outline),
                      ),
                      const SizedBox(height: 18),
                      TextFormField(
                        controller: responsibleTeacher,
                        decoration: decoration('ครูผู้รับผิดชอบ', Icons.person_pin_outlined),
                      ),
                      const SizedBox(height: 18),
                      TextFormField(
                        controller: position,
                        decoration: decoration('ตำแหน่ง', Icons.badge_outlined),
                      ),
                      const SizedBox(height: 18),
                      TextFormField(
                        controller: phone,
                        keyboardType: TextInputType.phone,
                        decoration: decoration('เบอร์โทรติดต่อ', Icons.phone_in_talk_outlined),
                      ),
                    ],
                  ),
                ),
              ],

              card(
                'ข้อมูลอาคารสถานที่',
                  Icons.apartment_outlined,
                  Column(
                    children: [
                      TextFormField(controller: buildingUse, maxLines: 2, decoration: decoration('ลักษณะการใช้อาคาร', Icons.business_outlined)),
                      const SizedBox(height: 18),
                      TextFormField(controller: permissionCase, maxLines: 2, decoration: decoration('กรณีได้รับอนุญาต', Icons.fact_check_outlined)),
                      const SizedBox(height: 18),
                      TextFormField(controller: independence, maxLines: 2, decoration: decoration('ความเป็นเอกเทศ', Icons.domain_outlined)),
                    ],
                  ),
                ),
                card(
                  'เวลาเปิดทำการ',
                  Icons.access_time_outlined,
                  Column(
                    children: [
                      TextFormField(controller: weekdayHours, decoration: decoration('วันจันทร์-ศุกร์', Icons.work_history_outlined)),
                      const SizedBox(height: 18),
                      TextFormField(controller: weekendHours, decoration: decoration('วันเสาร์-อาทิตย์', Icons.weekend_outlined)),
                      const SizedBox(height: 18),
                      TextFormField(controller: openingDays, decoration: decoration('วันเปิดทำการ', Icons.calendar_month_outlined)),
                      const SizedBox(height: 18),
                      TextFormField(controller: learnerCapacity, keyboardType: TextInputType.number, decoration: decoration('ความจุรองรับผู้เข้าเรียนรู้ (คน)', Icons.groups_outlined)),
                      const SizedBox(height: 18),
                      TextFormField(controller: parkingCapacity, keyboardType: TextInputType.number, decoration: decoration('ที่จอดรถรองรับได้ (คัน)', Icons.local_parking_outlined)),
                    ],
                  ),
                ),
                card(
                  'สิ่งอำนวยความสะดวก',
                  Icons.construction_outlined,
                  Column(
                    children: [
                      TextFormField(controller: internet, decoration: decoration('อินเตอร์เน็ต', Icons.wifi_outlined)),
                      const SizedBox(height: 18),
                      TextFormField(controller: waterSupply, decoration: decoration('น้ำประปา', Icons.water_drop_outlined)),
                      const SizedBox(height: 18),
                      TextFormField(controller: electricity, decoration: decoration('ไฟฟ้า', Icons.bolt_outlined)),
                      const SizedBox(height: 18),
                      TextFormField(controller: toilet, decoration: decoration('สุขา', Icons.wc_outlined)),
                    ],
                  ),
                ),
                card(
                  'ครุภัณฑ์',
                  Icons.inventory_2_outlined,
                  Column(
                    children: [
                      TextFormField(controller: notebook, keyboardType: TextInputType.number, decoration: decoration('Notebook', Icons.laptop_outlined)),
                      const SizedBox(height: 18),
                      TextFormField(controller: desktop, keyboardType: TextInputType.number, decoration: decoration('Desktop', Icons.desktop_windows_outlined)),
                      const SizedBox(height: 18),
                      TextFormField(controller: tv, keyboardType: TextInputType.number, decoration: decoration('TV', Icons.tv_outlined)),
                      const SizedBox(height: 18),
                      TextFormField(controller: tablet, keyboardType: TextInputType.number, decoration: decoration('Tablet', Icons.tablet_outlined)),
                      const SizedBox(height: 18),
                      TextFormField(controller: projector, keyboardType: TextInputType.number, decoration: decoration('Projector', Icons.videocam_outlined)),
                      const SizedBox(height: 18),
                      TextFormField(controller: tables, keyboardType: TextInputType.number, decoration: decoration('โต๊ะ', Icons.table_restaurant_outlined)),
                      const SizedBox(height: 18),
                      TextFormField(controller: chairs, keyboardType: TextInputType.number, decoration: decoration('เก้าอี้', Icons.chair_outlined)),
                    ],
                  ),
                ),
                const SizedBox(height: 4),

              card(
                'ประวัติและรางวัล',
                Icons.workspace_premium_outlined,
                Column(
                  children: [
                    TextFormField(controller: backgroundHistory, maxLines: 5, decoration: decoration('ประวัติความเป็นมา', Icons.history_edu)),
                    const SizedBox(height: 18),
                    TextFormField(controller: resourceHistory, maxLines: 5, decoration: decoration(_resourceHistoryLabel, Icons.menu_book_outlined)),
                    const SizedBox(height: 18),
                    TextFormField(controller: learningProcess, maxLines: 5, decoration: decoration('กระบวนการเรียนรู้', Icons.auto_stories_outlined)),
                    const SizedBox(height: 18),
                    TextFormField(controller: awards, maxLines: 5, decoration: decoration('รางวัลที่ได้รับ', Icons.emoji_events_outlined)),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(foregroundColor: _accentText, side: BorderSide(color: _accent, width: 1.4), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13)),
                        onPressed: pickCertificates,
                        icon: const Icon(Icons.upload_file),
                        label: const Text('อัปโหลดเกียรติบัตร / หลักฐานรางวัล'),
                      ),
                    ),
                    ...certificateDriveIds.asMap().entries.map((entry) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.cloud_done_outlined),
                          title: Text('หลักฐานเดิมใน Google Drive ${entry.key + 1}'),
                          subtitle: const Text('นำออกจากรายการปัจจุบัน โดยไม่ลบไฟล์ต้นฉบับ'),
                          trailing: IconButton(
                            tooltip: 'นำหลักฐานออกจากรายการ',
                            onPressed: () => setState(() => certificateDriveIds.removeAt(entry.key)),
                            icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                          ),
                        )),
                    ...certificatePaths.asMap().entries.map((entry) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.verified),
                          title: Text(entry.value.split('/').last, overflow: TextOverflow.ellipsis),
                          trailing: IconButton(
                            tooltip: 'นำหลักฐานออกจากรายการ',
                            onPressed: () => setState(() => certificatePaths.removeAt(entry.key)),
                            icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                          ),
                        )),
                    ...newCertificates.asMap().entries.map((entry) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.attach_file),
                          title: Text(entry.value.name, overflow: TextOverflow.ellipsis),
                          trailing: IconButton(
                            onPressed: () => setState(() => newCertificates.removeAt(entry.key)),
                            icon: const Icon(Icons.close),
                          ),
                        )),
                  ],
                ),
              ),

              card(
                'รูปภาพชื่อ–นามสกุล',
                Icons.account_circle_outlined,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('รูปบุคคลของชื่อ–นามสกุล • แนะนำรูปหน้าตรง เห็นใบหน้าชัดเจน'),
                    const SizedBox(height: 10),
                    if (newPersonImage != null)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.image_outlined),
                        title: Text(newPersonImage!.name, overflow: TextOverflow.ellipsis),
                        trailing: IconButton(
                          onPressed: () => setState(() => newPersonImage = null),
                          icon: const Icon(Icons.close),
                        ),
                      )
                    else if (personPhotoDriveId.isNotEmpty)
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('รูปบุคคลเดิม'),
                        const SizedBox(height: 8),
                        ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.network(
                          drive.imageUrl(personPhotoDriveId, thumbnail: true), headers: drive.imageHeaders, width: 150, height: 150, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(width: 150, height: 150, color: Colors.black12, child: const Icon(Icons.broken_image_outlined, size: 34)),
                        )),
                      ]),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: _accentText, side: BorderSide(color: _accent, width: 1.4), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13)),
                      onPressed: pickPersonImage,
                      icon: const Icon(Icons.add_a_photo_outlined),
                      label: Text(personPhotoDriveId.isNotEmpty ? 'เปลี่ยนรูปบุคคล' : 'เลือกรูปบุคคล'),
                    ),
                  ],
                ),
              ),

              card(
                'รูปภาพ',
                Icons.photo_library_outlined,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('รูปภาพเดิม ${photoDriveIds.length + photoPaths.length} รูป • เพิ่มใหม่ ${newImages.length} รูป'),
                    const SizedBox(height: 10),
                    if (photoDriveIds.isNotEmpty) ...[
                      const Text('ภาพเดิมที่บันทึกไว้ (ตรวจดูภาพก่อนเลือกนำออก)', style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      Wrap(spacing: 10, runSpacing: 10, children: photoDriveIds.asMap().entries.map((entry) => SizedBox(
                        width: 142,
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.network(
                            drive.imageUrl(entry.value, thumbnail: true), headers: drive.imageHeaders, width: 142, height: 112, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(width: 142, height: 112, color: Colors.black12, child: const Icon(Icons.broken_image_outlined, size: 30)),
                          )),
                          Text('ภาพเดิม ${entry.key + 1}', style: const TextStyle(fontSize: 12), textAlign: TextAlign.center),
                          TextButton.icon(
                            onPressed: () => setState(() => photoDriveIds.removeAt(entry.key)),
                            icon: const Icon(Icons.remove_circle_outline, color: Colors.red, size: 17),
                            label: const Text('นำออก', style: TextStyle(color: Colors.red)),
                          ),
                        ]),
                      )).toList()),
                      const Text('การนำภาพออกจะนำออกจากรายการปัจจุบันเท่านั้น ไม่ลบไฟล์ต้นฉบับใน Google Drive', style: TextStyle(fontSize: 12, color: Colors.blueGrey)),
                    ],
                    ...photoPaths.asMap().entries.map((entry) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.image_outlined),
                          title: Text(entry.value.split('/').last, overflow: TextOverflow.ellipsis),
                          trailing: IconButton(
                            tooltip: 'นำรูปออกจากรายการ',
                            onPressed: () => setState(() => photoPaths.removeAt(entry.key)),
                            icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                          ),
                        )),
                    ...newImages.asMap().entries.map((entry) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.image_outlined),
                          title: Text(entry.value.name, overflow: TextOverflow.ellipsis),
                          trailing: IconButton(
                            onPressed: () => setState(() => newImages.removeAt(entry.key)),
                            icon: const Icon(Icons.close),
                          ),
                        )),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: _accentText, side: BorderSide(color: _accent, width: 1.4), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13)),
                      onPressed: pickImages,
                      icon: const Icon(Icons.add_photo_alternate),
                      label: const Text('เลือกรูปภาพ'),
                    ),
                  ],
                ),
              ),

              card(
                'พิกัด GPS',
                Icons.location_on_outlined,
                Column(
                  children: [
                    TextFormField(
                      controller: latitude,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                      decoration: decoration('Latitude', Icons.north),
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: longitude,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                      decoration: decoration('Longitude', Icons.east),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: captureGps,
                        icon: const Icon(Icons.my_location),
                        label: const Text('ดึงพิกัดอัตโนมัติ'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(foregroundColor: _accentText, side: BorderSide(color: _accent, width: 1.4), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13)),
                        onPressed: chooseFromMap,
                        icon: const Icon(Icons.map_outlined),
                        label: const Text('เลือกจากแผนที่'),
                      ),
                    ),
                    if (gps != null)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(top: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text('📍 ${gps!.latitude.toStringAsFixed(6)}, ${gps!.longitude.toStringAsFixed(6)}'),
                      ),
                  ],
                ),
              ),

              Container(
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text('ข้อมูลจะถูกส่งเป็น “รอตรวจสอบ” และจะแสดงต่อสาธารณะหลังแอดมินอนุมัติ'),
              ),
              SizedBox(
                height: 56,
                child: DecoratedBox(
                  decoration: BoxDecoration(gradient: LinearGradient(colors: _gradientColors), borderRadius: BorderRadius.circular(17), boxShadow: [BoxShadow(color: _accent.withOpacity(.22), blurRadius: 14, offset: const Offset(0, 7))]),
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent),
                    onPressed: saving || !active ? null : save,
                    icon: saving
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.save_outlined),
                    label: Text(saving ? 'กำลังบันทึก...' : 'บันทึกและส่งให้ห้องสมุดตรวจสอบ', style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    ),
      ),
    );
  }

  String get _resourceHistoryLabel => widget.type == DataType.subdistrictLearningCenter
      ? 'ประวัติ ศกร.ระดับตำบล'
      : 'ประวัติ${widget.type.title}';

  String get _extraLabel {
    switch (widget.type) {
      case DataType.learningResource: return 'ประเภท / กิจกรรมการเรียนรู้';
      case DataType.localWisdom: return 'สาขาภูมิปัญญา / การสืบทอด';
      case DataType.localScholar: return 'ความเชี่ยวชาญ / ประวัติย่อ';
      case DataType.communityBookHouse: return 'เวลาเปิดบริการ / รายละเอียดบ้านหนังสือ';
      case DataType.subdistrictLearningCenter: return 'ข้อมูลบริการ / กิจกรรมของ ศกร.';
      case DataType.touristAttraction: return 'จุดเด่น / ข้อมูลการท่องเที่ยว';
      case DataType.traditionalFood: return 'ส่วนผสม / วิธีทำ / เรื่องราวของอาหาร';
      case DataType.villageBookCorner: return 'รายละเอียดมุมหนังสือ / กิจกรรมส่งเสริมการอ่าน';
    }
  }
}
