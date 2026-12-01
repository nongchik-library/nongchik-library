import 'dart:convert';
import 'dart:typed_data';
import 'dart:html' as html;
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';

class PublicExportService {
  static const _url = 'https://ddldegnsupfeqfzbjjcr.supabase.co';
  static const _key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY', defaultValue: '');
  static const _excluded = {
    'id','created_by','updated_at','created_at','is_public','rejection_reason',
    'photo_drive_ids','photo_paths','certificate_paths','certificate_drive_ids',
    'document_drive_ids','person_photo_drive_id','password','access_token','refresh_token'
  };
  static const _labels = <String,String>{
    'name':'ชื่อข้อมูล','market_name':'ชื่อตลาด','house_no':'เลขที่','village_no':'หมู่ที่','responsible_first_name':'ชื่อผู้รับผิดชอบ','responsible_last_name':'นามสกุลผู้รับผิดชอบ','responsible_position':'ตำแหน่งผู้รับผิดชอบ','owner_first_name':'ชื่อเจ้าของตลาด','owner_last_name':'นามสกุลเจ้าของตลาด','owner_phone':'เบอร์โทรติดต่อ','owner_line_id':'ID LINE','owner_facebook':'Facebook','owner_tiktok':'TikTok','youtube_url':'ลิงก์ YouTube','title':'ชื่อกิจกรรม','project_title':'ชื่อโครงการ','activity_name':'ชื่อกิจกรรม',
    'description':'รายละเอียด','subdistrict':'ตำบล','address':'ที่อยู่','contact':'ช่องทางติดต่อ',
    'extra_info':'ข้อมูลเพิ่มเติม','latitude':'ละติจูด','longitude':'ลองจิจูด','status':'สถานะ',
    'first_name':'ชื่อ','last_name':'นามสกุล','position':'ตำแหน่ง','contact_phone':'หมายเลขโทรศัพท์',
    'contact_line':'LINE','contact_facebook':'Facebook','contact_tiktok':'TikTok','gender':'เพศ',
    'birth_date':'วันเดือนปีเกิด','education_level':'ระดับการศึกษา','current_occupation':'อาชีพปัจจุบัน',
    'responsible_teacher':'ครูผู้รับผิดชอบ','learning_process':'กระบวนการจัดการเรียนรู้',
    'background_history':'ประวัติความเป็นมา','resource_history':'ประวัติแหล่งเรียนรู้','awards':'รางวัลและผลงาน',
    'building_use':'ลักษณะการใช้ประโยชน์อาคาร','permission_case':'การได้รับอนุญาต','independence':'ความเป็นอิสระ',
    'details':'รายละเอียดโครงการ','category':'ประเภท / หมวดหมู่',
    'weekday_hours':'เวลาเปิดให้บริการวันธรรมดา','weekend_hours':'เวลาเปิดให้บริการวันหยุด',
    'opening_days':'วันเปิดให้บริการ','learner_capacity':'รองรับผู้เรียน','parking_capacity':'รองรับที่จอดรถ',
    'internet':'อินเทอร์เน็ต','water_supply':'น้ำประปา','electricity':'ไฟฟ้า','toilet':'ห้องน้ำ',
    'notebook':'คอมพิวเตอร์โน้ตบุ๊ก','desktop':'คอมพิวเตอร์ตั้งโต๊ะ','tv':'โทรทัศน์','tablet':'แท็บเล็ต',
    'projector':'เครื่องฉายภาพ','tables':'โต๊ะ','chairs':'เก้าอี้','course_name':'หลักสูตร',
    'activity_duration':'ระยะเวลา','target_group':'กลุ่มเป้าหมาย','male_count':'ผู้เข้าร่วมชาย (คน)',
    'female_count':'ผู้เข้าร่วมหญิง (คน)','participants_count':'จำนวนผู้เข้าร่วมทั้งหมด (คน)',
    'venue':'สถานที่จัดกิจกรรม','objectives':'วัตถุประสงค์',
    'outcomes':'ผลการดำเนินงาน','problems':'ปัญหาและอุปสรรค','suggestions':'ข้อเสนอแนะ',
    'activity_date':'วันที่จัดกิจกรรม','activity_type':'ประเภทกิจกรรม','activity_details':'รายละเอียดกิจกรรม',
    'age_min':'อายุต่ำสุด','age_max':'อายุสูงสุด','age_under_15':'อายุต่ำกว่า 15 ปี (คน)',
    'age_15_25':'อายุ 15–25 ปี (คน)','age_26_40':'อายุ 26–40 ปี (คน)',
    'age_41_59':'อายุ 41–59 ปี (คน)','age_60_plus':'อายุ 60 ปีขึ้นไป (คน)',
    'learning_area':'พื้นที่เรียนรู้','food_name':'ชื่ออาหาร/ขนม','ingredients':'วัตถุดิบ',
    'how_to_make':'วิธีทำ','history':'ประวัติ','tourism_type':'ประเภทแหล่งท่องเที่ยว',
    'location':'ที่ตั้ง','phone':'โทรศัพท์','email':'อีเมล','website':'เว็บไซต์',
    'created_at':'วันที่บันทึกข้อมูล','updated_at':'วันที่ปรับปรุงข้อมูล'
  };
  static String _label(String key) {
    // Do not print unknown database column names as repeated generic Thai labels.
    return _labels[key] ?? '';
  }
  static String _formatStructuredValue(dynamic value) {
    dynamic decoded = value;
    if (decoded is String) {
      final raw = decoded.trim();
      if ((raw.startsWith('{') && raw.endsWith('}')) ||
          (raw.startsWith('[') && raw.endsWith(']'))) {
        try { decoded = jsonDecode(raw); } catch (_) {}
      }
    }
    String one(dynamic item) {
      if (item is Map) {
        final title = (item['title'] ?? item['name'] ?? item['label'] ?? '').toString().trim();
        final url = (item['url'] ?? item['link'] ?? item['video_url'] ?? '').toString().trim();
        if (title.isNotEmpty || url.isNotEmpty) {
          return [
            if (title.isNotEmpty) 'ชื่อ: $title',
            if (url.isNotEmpty) 'ลิงก์: $url',
          ].join('\n');
        }
        return const JsonEncoder.withIndent('  ').convert(item);
      }
      if (item is List) {
        return item.map(one).where((v) => v.trim().isNotEmpty).join('\n\n');
      }
      return item?.toString() ?? '';
    }
    return one(decoded);
  }
  static String _display(String key, dynamic value) {
    if (value == null) return '';
    if (value is Map || value is List) return _formatStructuredValue(value);
    final s=value.toString();
    if (key=='status') return {'approved':'อนุมัติแล้ว','pending':'รอตรวจสอบ','rejected':'ไม่อนุมัติ'}[s] ?? s;
    if (key=='gender') return {'male':'ชาย','female':'หญิง'}[s] ?? s;
    if (key == 'extra_info' || key == 'youtube_links') return _formatStructuredValue(s);
    return s;
  }
  // Thai text often has no spaces between words. Insert invisible break
  // opportunities at grapheme-like clusters so PDF table cells wrap safely.
  static String _pdfWrap(String value, {int interval = 14}) {
    final runes = value.runes.toList();
    final out = StringBuffer();
    var clusterCount = 0;
    for (var i = 0; i < runes.length; i++) {
      final r = runes[i];
      out.write(String.fromCharCode(r));
      final isCombining = (r >= 0x0E31 && r <= 0x0E3A) ||
          (r >= 0x0E47 && r <= 0x0E4E) ||
          (r >= 0x0EBC && r <= 0x0ECD);
      if (!isCombining) clusterCount++;
      if (clusterCount >= interval && i < runes.length - 1) {
        out.write(' '); // ordinary break space; avoids unsupported zero-width glyph artifacts in PDF
        clusterCount = 0;
      }
    }
    return out.toString();
  }
  static String _xml(String v) => v.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;').replaceAll("'",'&#39;');
  static String _safe(String v) => v.replaceAll(RegExp(r'[\\/:*?"<>|]'),'_').replaceAll(RegExp(r'\s+'),'_');
  static List<MapEntry<String,String>> _fields(String menu, Map<String,dynamic> row) {
    final isAwareness = menu.trim() == 'สารสร้างการรับรู้';
    final isLibrary = menu.trim() == 'ห้องสมุดประชาชนอำเภอหนองจิก';
    final out = <MapEntry<String,String>>[];
    void add(String label, dynamic value) {
      if (value == null) return;
      final text = _display('', value).trim();
      if (text.isNotEmpty && text != '{}' && text != '[]') out.add(MapEntry(label, text));
    }
    final isCareerProject = row.containsKey('knowledge_application') &&
        (row.containsKey('project_title') || row.containsKey('course_name'));
    if (isAwareness) {
      // Awareness records have their own concise schema; never expose the library's JSON details.
      add('ชื่อเรื่อง', row['title']);
      add('ประเภท / หมวดหมู่', row['category']);
      add('พื้นที่ / หน่วยงาน', row['subdistrict']);
      add('รายละเอียด / เนื้อหา', row['description']);
    } else if (isCareerProject) {
      // Community career projects use a dedicated, stable field order.
      add('ชื่อโครงการ', row['project_title']);
      add('หลักสูตร', row['course_name']);
      add('ระยะเวลาจัดกิจกรรม', row['activity_duration']);
      add('กลุ่มเป้าหมาย', row['target_group']);
      add('ผู้เข้าร่วมชาย (คน)', row['male_count']);
      add('ผู้เข้าร่วมหญิง (คน)', row['female_count']);
      add('รวมผู้เข้าร่วมทั้งหมด (คน)', row['participants_count']);
      add('ตำบล', row['subdistrict']);
      add('สถานที่จัดกิจกรรม', row['venue']);
      add('รายละเอียดโครงการ', row['details']);
      add('วัตถุประสงค์', row['objectives']);
      add('ผลการดำเนินงาน', row['outcomes']);
      add('ปัญหาและอุปสรรค', row['problems']);
      add('ข้อเสนอแนะ', row['suggestions']);

      // Convert knowledge_application JSON into seven readable Thai rows.
      dynamic rawKnowledge = row['knowledge_application'];
      if (rawKnowledge is String && rawKnowledge.trim().isNotEmpty) {
        try { rawKnowledge = jsonDecode(rawKnowledge); } catch (_) { rawKnowledge = null; }
      }
      final rawItems = rawKnowledge is Map ? rawKnowledge['items'] : null;
      const knowledgeLabels = <String>[
        'สร้างอาชีพ', 'เพิ่มรายได้', 'ลดรายจ่าย',
        'แก้ไขปัญหาในการดำรงชีวิต', 'มีทักษะ',
        'สร้างมูลค่าเพิ่ม', 'พัฒนาสู่วิสาหกิจชุมชน',
      ];
      if (rawItems is List) {
        final items = rawItems.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
        add('การนำความรู้ไปใช้', 'ตั้งแต่สร้างอาชีพถึงพัฒนาสู่วิสาหกิจชุมชน\nผลการนำความรู้ไปใช้');
        var calculatedGrandTotal = 0;
        for (var i = 0; i < knowledgeLabels.length; i++) {
          final item = i < items.length ? items[i] : <String, dynamic>{};
          int count(dynamic value) => value is num
              ? value.toInt()
              : int.tryParse(value?.toString() ?? '') ?? 0;
          final male = count(item['male']);
          final female = count(item['female']);
          final total = item['total'] == null ? male + female : count(item['total']);
          calculatedGrandTotal += total;
          add(knowledgeLabels[i], 'ชาย $male คน / หญิง $female คน / รวม $total คน');
        }
        final storedTotal = rawKnowledge is Map ? rawKnowledge['total'] : null;
        final grandTotal = storedTotal == null ? calculatedGrandTotal : 
            (storedTotal is num ? storedTotal.toInt() : int.tryParse(storedTotal.toString()) ?? calculatedGrandTotal);
        add('รวมทั้งหมด (คน)', grandTotal);
      }
    } else {
      for (final e in row.entries) {
        if (_excluded.contains(e.key) || e.key == 'details' || e.value == null) continue;
        if (e.key == 'document_drive_ids') continue;
        if (e.value is Map || e.value is List) continue;
        final label = _label(e.key);
        if (label.isEmpty) continue;
        final value = _display(e.key, e.value);
        if (value.trim().isNotEmpty) out.add(MapEntry(label, value));
      }
      // Library-specific form values are stored as a JSON object in details. Flatten it into Thai rows.
      if (isLibrary && (row['details'] is Map || row['details'] is String)) {
        Map<String,dynamic> details = {};
        final rawDetails = row['details'];
        if (rawDetails is Map) {
          details = Map<String,dynamic>.from(rawDetails);
        } else if (rawDetails is String && rawDetails.trim().isNotEmpty) {
          try { final decoded = jsonDecode(rawDetails); if (decoded is Map) details = Map<String,dynamic>.from(decoded); } catch (_) {}
        }
        const detailLabels = <String,String>{
          'building_use':'ลักษณะการใช้อาคาร','permission_case':'กรณีได้รับอนุญาต','independence':'ความเป็นเอกเทศ',
          'address':'ที่อยู่ / สถานที่ตั้ง','opening_days':'วันเปิดทำการ','weekday_hours':'เวลาเปิดวันจันทร์–ศุกร์',
          'weekend_hours':'เวลาเปิดวันเสาร์–อาทิตย์','learner_capacity':'รองรับผู้เข้าใช้บริการ (คน)',
          'parking_capacity':'รองรับที่จอดรถ (คัน)','internet':'อินเทอร์เน็ต','water_supply':'น้ำประปา',
          'electricity':'ไฟฟ้า','toilet':'ห้องน้ำ','notebook':'คอมพิวเตอร์โน้ตบุ๊ก','desktop':'คอมพิวเตอร์ตั้งโต๊ะ',
          'tv':'โทรทัศน์','tablet':'แท็บเล็ต','projector':'เครื่องฉายภาพ','tables':'โต๊ะ','chairs':'เก้าอี้',
          'background_history':'ประวัติความเป็นมา','resource_history':'ประวัติห้องสมุด / การพัฒนา',
          'awards':'รางวัลที่ได้รับ','contact':'ชื่อผู้ประสานงาน','phone':'เบอร์โทรศัพท์',
          'latitude':'ละติจูด','longitude':'ลองจิจูด'
        };
        for (final e in details.entries) {
          final label = detailLabels[e.key];
          if (label == null) continue;
          add(label, e.value);
        }
      }
    }
    final docs = row['document_drive_ids'];
    final ids = docs is List ? docs.map((e)=>e.toString()).where((e)=>e.trim().isNotEmpty).toList() : <String>[];
    if (ids.isNotEmpty) add('เอกสารแนบ', ids.asMap().entries.map((e)=>'${e.key+1}. https://drive.google.com/file/d/${e.value}/view').join('\n'));
    return out;
  }
  static List<String> _ids(Map<String,dynamic> row) {
    final out=<String>[];
    for(final key in ['photo_drive_ids','certificate_drive_ids']) {
      final v=row[key];
      if(v is List) {
        for (final e in v) {
          final id = e is Map ? (e['id'] ?? e['drive_file_id'] ?? e['file_id'] ?? '').toString() : e.toString();
          if (id.trim().isNotEmpty) out.add(id.trim());
        }
      }
      if(v is String && v.trim().isNotEmpty) {
        final raw=v.trim();
        if(raw.startsWith('[') && raw.endsWith(']')) {
          out.addAll(raw.substring(1,raw.length-1).split(',').map((e)=>e.trim().replaceAll('"','').replaceAll("'",'')).where((e)=>e.isNotEmpty));
        } else { out.add(raw); }
      }
    }
    final person=row['person_photo_drive_id']?.toString().trim() ?? '';
    if(person.isNotEmpty) out.add(person);
    return out.toSet().toList();
  }
  static Future<List<Uint8List>> _photos(Map<String,dynamic> row) async {
    final out=<Uint8List>[];
    for(final id in _ids(row)) { try {
      final uri=Uri.parse('$_url/functions/v1/drive-image').replace(queryParameters:{'file_id':id});
      final r=await http.get(uri,headers:{'apikey':_key,'Authorization':'Bearer $_key'});
      if(r.statusCode==200&&r.bodyBytes.isNotEmpty) {
        // Normalize Google Drive images (including WebP) to PNG for PDF/Word embedding.
        final decoded = img.decodeImage(r.bodyBytes);
        if (decoded != null) out.add(Uint8List.fromList(img.encodePng(decoded)));
      }
    } catch(_){} }
    return out;
  }
  static void _download(Uint8List bytes,String filename,String mime) {
    final blob=html.Blob([bytes],mime); final url=html.Url.createObjectUrlFromBlob(blob);
    final a=html.AnchorElement(href:url)..download=filename..style.display='none';
    html.document.body?.children.add(a); a.click(); a.remove(); html.Url.revokeObjectUrl(url);
  }
  static Future<void> exportPdf(String menu,String title,Map<String,dynamic> row) async {
    final regular=pw.Font.ttf(await rootBundle.load('assets/fonts/Sarabun-Regular.ttf'));
    final bold=pw.Font.ttf(await rootBundle.load('assets/fonts/Sarabun-Bold.ttf'));
    // NotoSansThai files are Thai-subset fonts; use DejaVu as fallback for Latin, digits and symbols.
    final latin=pw.Font.ttf(await rootBundle.load('assets/fonts/DejaVuSans.ttf'));
    final latinBold=pw.Font.ttf(await rootBundle.load('assets/fonts/DejaVuSans-Bold.ttf'));
    final fields=_fields(menu,row); final photos=await _photos(row); final doc=pw.Document();
    final teal=PdfColor.fromInt(0xFF087F78);
    final trs=<pw.TableRow>[
      pw.TableRow(repeat:true,decoration:pw.BoxDecoration(color:teal),children:[
        pw.Padding(padding:const pw.EdgeInsets.all(8),child:pw.Text('หัวข้อ',style:pw.TextStyle(font:bold,color:PdfColors.white))),
        pw.Padding(padding:const pw.EdgeInsets.all(8),child:pw.Text('รายละเอียด',style:pw.TextStyle(font:bold,color:PdfColors.white))),
      ]),
      ...fields.asMap().entries.map((e)=>pw.TableRow(decoration:pw.BoxDecoration(color:e.key.isEven?PdfColors.grey100:PdfColors.white),children:[
        pw.Padding(padding:const pw.EdgeInsets.all(7),child:pw.Text(_pdfWrap(e.value.key),style:pw.TextStyle(font:bold,fontSize:9.5))),
        pw.Padding(padding:const pw.EdgeInsets.all(7),child:pw.Text(_pdfWrap(e.value.value),style:pw.TextStyle(font:regular,fontSize:9.5))),
      ])),
    ];
    doc.addPage(pw.MultiPage(pageFormat:PdfPageFormat.a4,theme:pw.ThemeData.withFont(base:regular,bold:bold,fontFallback:[latin,latinBold]),margin:const pw.EdgeInsets.all(38),
      header:(_)=>pw.Container(padding:const pw.EdgeInsets.only(bottom:8),decoration:pw.BoxDecoration(border:pw.Border(bottom:pw.BorderSide(color:teal,width:1.2))),child:pw.Text('ศูนย์ส่งเสริมการเรียนรู้ระดับอำเภอหนองจิก',style:pw.TextStyle(font:bold,color:teal,fontSize:10))),
      footer:(ctx)=>pw.Align(alignment:pw.Alignment.center,child:pw.Text('หน้า ${ctx.pageNumber} / ${ctx.pagesCount}',style:pw.TextStyle(font:regular,fontSize:9,color:PdfColors.grey700))),
      build:(_)=>[
        pw.SizedBox(height:14),
        pw.Container(width:double.infinity,padding:const pw.EdgeInsets.all(14),decoration:pw.BoxDecoration(color:teal,borderRadius:pw.BorderRadius.circular(7)),child:pw.Column(children:[
          pw.Text(menu,style:pw.TextStyle(font:bold,color:PdfColors.white,fontSize:13)),pw.SizedBox(height:5),pw.Text(title,style:pw.TextStyle(font:bold,color:PdfColors.white,fontSize:17),textAlign:pw.TextAlign.center),
        ])),
        pw.SizedBox(height:14),pw.Table(border:pw.TableBorder.all(color:PdfColors.grey300,width:.5),columnWidths:{0:const pw.FlexColumnWidth(1.05),1:const pw.FlexColumnWidth(2.15)},children:trs),
        if(photos.isNotEmpty)...[
          pw.SizedBox(height:16),
          pw.Text('ภาพประกอบ (${photos.length} ภาพ)',style:pw.TextStyle(font:bold,fontSize:13,color:teal)),
          pw.SizedBox(height:8),
          pw.Table(
            columnWidths:{0:const pw.FlexColumnWidth(1),1:const pw.FlexColumnWidth(1)},
            children:List.generate((photos.length/2).ceil(),(i){
              pw.Widget photoCell(Uint8List bytes)=>pw.Container(
                height:155, padding:const pw.EdgeInsets.all(6),
                decoration:pw.BoxDecoration(border:pw.Border.all(color:PdfColors.grey300)),
                child:pw.Center(child:pw.Image(pw.MemoryImage(bytes),fit:pw.BoxFit.contain)),
              );
              final left=photoCell(photos[i*2]);
              final right=i*2+1<photos.length?photoCell(photos[i*2+1]):pw.SizedBox();
              return pw.TableRow(children:[left,right]);
            }),
          )
        ]
      ]));
    _download(Uint8List.fromList(await doc.save()),'${_safe(title)}.pdf','application/pdf');
  }
  static Future<void> exportWord(String menu,String title,Map<String,dynamic> row) async {
    final fields=_fields(menu,row); final photos=await _photos(row);
    String imgMime(Uint8List b)=>b.length>3&&b[0]==0x89&&b[1]==0x50?'image/png':'image/jpeg';
    final rows=fields.map((f)=>'<tr><th>${_xml(f.key)}</th><td>${_xml(f.value).replaceAll('\n','<br/>')}</td></tr>').join();
    final pics=<String>[];
    for(var i=0;i<photos.length;i+=2) {
      // Word's HTML importer does not reliably support flexbox or object-fit.
      // Use a nested fixed-layout table and a fixed image height attribute;
      // Word preserves the image's natural aspect ratio when only height is set.
      String cell(Uint8List b)=>'<td width="50%" height="170" valign="middle" align="center" style="width:50%;height:170px;padding:7px;border:1px solid #d6e2df;text-align:center;vertical-align:middle"><table width="100%" cellpadding="0" cellspacing="0" border="0" style="width:100%;border-collapse:collapse"><tr><td align="center" valign="middle" style="border:0;padding:0;text-align:center;vertical-align:middle"><img height="145" alt="ภาพประกอบ" src="data:${imgMime(b)};base64,${base64Encode(b)}" style="height:145px;width:auto;display:inline-block;border:0" /></td></tr></table></td>';
      pics.add('<tr style="page-break-inside:avoid">${cell(photos[i])}${i+1<photos.length?cell(photos[i+1]):'<td width="50%" style="width:50%;border:0"></td>'}</tr>');
    }
    final doc='''<!DOCTYPE html><html><head><meta charset="utf-8"><style>
@page{size:A4;margin:17mm}
body{font-family:"TH Sarabun New",Tahoma,"Leelawadee UI",sans-serif;color:#263238;font-size:16pt;line-height:1.3;mso-line-height-rule:exactly}
h1{text-align:center;color:#087f78;font-size:24pt;margin:0 0 8pt}.sub{text-align:center;font-weight:bold;font-size:18pt;margin:0 0 18pt}
h2{background:#087f78;color:white;padding:7pt 10pt;font-size:18pt;margin:16pt 0 8pt;page-break-after:avoid;mso-pagination:keep-with-next}
table{width:100%;border-collapse:collapse;table-layout:fixed;mso-table-lspace:0pt;mso-table-rspace:0pt}
th,td{border:1px solid #cbd9d7;padding:7pt;vertical-align:top;word-wrap:break-word;overflow-wrap:break-word;font-size:15pt}
th{width:30%;text-align:left;color:#087f78;background:#e8f5f3}
.photo-table{width:100%;table-layout:fixed;border-collapse:collapse;page-break-inside:auto}
.photo-table tr{page-break-inside:avoid;mso-pagination:keep-together}
.photo-table td{width:50%;height:170px;padding:7px;border:1px solid #d6e2df;text-align:center;vertical-align:middle}
.photo-table img{height:145px;width:auto;display:inline-block;border:0}
</style></head><body><h1>${_xml(menu)}</h1><p class="sub">${_xml(title)}</p><h2>รายละเอียดข้อมูล</h2><table>$rows</table>${photos.isNotEmpty?'<h2>ภาพประกอบ (${photos.length} ภาพ)</h2><table class="photo-table">${pics.join()}</table>':''}</body></html>''';
    _download(Uint8List.fromList([0xEF,0xBB,0xBF,...utf8.encode(doc)]),'${_safe(title)}.doc','application/msword');
  }
  static Future<void> exportExcel(String menu,String title,Map<String,dynamic> row) async {
    final fields=_fields(menu,row);
    final rows=fields.asMap().entries.map((e)=>'<Row ss:AutoFitHeight="1"><Cell ss:StyleID="${e.key.isEven?'Data':'Alt'}"><Data ss:Type="String">${_xml(e.value.key)}</Data></Cell><Cell ss:StyleID="${e.key.isEven?'Data':'Alt'}"><Data ss:Type="String">${_xml(e.value.value)}</Data></Cell></Row>').join();
    final book='''<?xml version="1.0" encoding="UTF-8"?><?mso-application progid="Excel.Sheet"?><Workbook xmlns="urn:schemas-microsoft-com:office:spreadsheet" xmlns:ss="urn:schemas-microsoft-com:office:spreadsheet"><Styles>
<Style ss:ID="Default"><Alignment ss:Vertical="Center" ss:WrapText="1"/><Font ss:FontName="Sarabun" ss:Size="12"/></Style>
<Style ss:ID="Title"><Font ss:FontName="Sarabun" ss:Size="16" ss:Bold="1" ss:Color="#FFFFFF"/><Interior ss:Color="#087F78" ss:Pattern="Solid"/><Alignment ss:Horizontal="Center" ss:Vertical="Center"/></Style>
<Style ss:ID="Subtitle"><Font ss:FontName="Sarabun" ss:Size="12" ss:Bold="1" ss:Color="#263238"/><Alignment ss:Horizontal="Center" ss:Vertical="Center"/></Style>
<Style ss:ID="Data"><Alignment ss:Vertical="Center" ss:WrapText="1"/><Font ss:FontName="Sarabun" ss:Size="12"/></Style>
<Style ss:ID="Alt"><Alignment ss:Vertical="Center" ss:WrapText="1"/><Font ss:FontName="Sarabun" ss:Size="12"/><Interior ss:Color="#E8F5F3" ss:Pattern="Solid"/></Style>
</Styles><Worksheet ss:Name="ข้อมูล"><Table><Column ss:Width="210"/><Column ss:Width="440"/><Row ss:Height="32"><Cell ss:MergeAcross="1" ss:StyleID="Title"><Data ss:Type="String">${_xml(menu)}</Data></Cell></Row><Row ss:Height="26"><Cell ss:MergeAcross="1" ss:StyleID="Subtitle"><Data ss:Type="String">${_xml(title)}</Data></Cell></Row><Row ss:Height="24"><Cell ss:StyleID="Title"><Data ss:Type="String">หัวข้อ</Data></Cell><Cell ss:StyleID="Title"><Data ss:Type="String">รายละเอียด</Data></Cell></Row>$rows</Table><WorksheetOptions xmlns="urn:schemas-microsoft-com:office:excel"><FreezePanes/><FrozenNoSplit/><SplitHorizontal>3</SplitHorizontal><TopRowBottomPane>3</TopRowBottomPane><ActivePane>2</ActivePane></WorksheetOptions></Worksheet></Workbook>''';
    _download(Uint8List.fromList([0xEF,0xBB,0xBF,...utf8.encode(book)]),'${_safe(title)}.xls','application/vnd.ms-excel');
  }
}
