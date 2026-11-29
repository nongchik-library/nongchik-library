import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../services/google_drive_service.dart';

class SpecialContentPage extends StatefulWidget {
  final bool library;
  const SpecialContentPage({super.key, required this.library});
  @override
  State<SpecialContentPage> createState() => _SpecialContentPageState();
}

class _SpecialContentPageState extends State<SpecialContentPage> {
  final db = Supabase.instance.client;
  final drive = GoogleDriveService();
  final search = TextEditingController();
  bool loading = true, admin = false;
  String district = '', error = '';
  List<Map<String, dynamic>> rows = [];
  String get table => widget.library ? 'public_library_items' : 'awareness_media_items';
  String get heading => widget.library ? 'ห้องสมุดประชาชนอำเภอหนองจิก' : 'สารสร้างการรับรู้';
  Color get accent => widget.library ? const Color(0xFF168B9A) : const Color(0xFF9B55D4);
  @override
  void initState() { super.initState(); _load(); search.addListener(_refresh); }
  void _refresh() { if (mounted) setState(() {}); }
  @override
  void dispose() { search.removeListener(_refresh); search.dispose(); super.dispose(); }
  Future<void> _load() async {
    setState(() { loading = true; error = ''; });
    try {
      final user = db.auth.currentUser;
      if (user == null) throw Exception('กรุณาเข้าสู่ระบบ');
      final profile = await db.from('profiles').select('role,subdistrict').eq('id', user.id).maybeSingle();
      final isAdmin = profile?['role'] == 'admin';
      final data = await db.from(table).select().order('created_at', ascending: false);
      if (mounted) setState(() { admin = isAdmin; district = (profile?['subdistrict'] ?? '').toString(); rows = List<Map<String,dynamic>>.from(data); loading = false; });
    } catch(e) { if (mounted) setState(() { loading = false; error = '$e'; }); }
  }
  Future<void> _edit([Map<String,dynamic>? item]) async {
    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => _SpecialEditor(library: widget.library, existing: item, district: district, admin: admin)));
    if (ok == true) _load();
  }
  Future<void> _publish(Map<String,dynamic> row) async {
    try {
      final next = row['status'] != 'approved';
      await db.from(table).update({'status': next ? 'approved' : 'pending', 'is_public': next}).eq('id', row['id']);
      await _load();
    } catch(e) { _notice('เปลี่ยนสถานะไม่สำเร็จ: $e'); }
  }
  Future<void> _delete(Map<String,dynamic> row) async {
    final yes = await showDialog<bool>(context: context, builder: (_) => AlertDialog(title: const Text('ยืนยันการลบข้อมูล'), content: Text('ลบ “${row['title']}” หรือไม่?'), actions: [TextButton(onPressed: ()=>Navigator.pop(context,false), child: const Text('ยกเลิก')), FilledButton(onPressed: ()=>Navigator.pop(context,true), child: const Text('ลบ'))]));
    if (yes != true) return;
    try { await db.from(table).delete().eq('id', row['id']); await _load(); } catch(e) { _notice('ลบไม่สำเร็จ: $e'); }
  }
  void _notice(String message) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message))); }
  @override
  Widget build(BuildContext context) {
    final q = search.text.trim().toLowerCase();
    final visible = rows.where((r) => [r['title'],r['category'],r['description'],r['subdistrict']].join(' ').toLowerCase().contains(q)).toList();
    return Scaffold(backgroundColor: const Color(0xFF073747), appBar: AppBar(title: Text(heading), foregroundColor: Colors.white, backgroundColor: accent, actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded))]), floatingActionButton: FloatingActionButton.extended(backgroundColor: accent, foregroundColor: Colors.white, onPressed: () => _edit(), icon: const Icon(Icons.add), label: const Text('เพิ่มข้อมูล')), body: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1100), child: ListView(padding: const EdgeInsets.all(18), children: [
      Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(gradient: LinearGradient(colors: [accent, Color.lerp(accent, Colors.white, .38)!]), borderRadius: BorderRadius.circular(24)), child: Row(children: [Icon(widget.library ? Icons.local_library_rounded : Icons.campaign_rounded, color: Colors.white, size: 48), const SizedBox(width: 16), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(heading, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white)), const SizedBox(height: 5), const Text('จัดการเนื้อหา รูปภาพ และเอกสาร • เผยแพร่หลัง Admin อนุมัติ', style: TextStyle(color: Colors.white))]))])),
      const SizedBox(height: 16), TextField(controller: search, decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: 'ค้นหาชื่อเรื่อง หมวดหมู่ หรือตำบล', filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)))), const SizedBox(height: 16),
      if (loading) const Center(child: CircularProgressIndicator()) else if (error.isNotEmpty) Text('ไม่สามารถโหลดข้อมูล: $error') else if (visible.isEmpty) const Padding(padding: EdgeInsets.all(30), child: Center(child: Text('ยังไม่มีข้อมูลในหมวดนี้'))) else ...visible.map((r) => Card(color: Colors.white, margin: const EdgeInsets.only(bottom: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)), child: Padding(padding: const EdgeInsets.all(15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Icon(widget.library ? Icons.menu_book_rounded : Icons.article_rounded, color: accent), const SizedBox(width: 9), Expanded(child: Text('${r['title']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17))), Chip(label: Text(r['status'] == 'approved' ? 'เผยแพร่แล้ว' : 'รออนุมัติ'), backgroundColor: r['status'] == 'approved' ? const Color(0xFFD9F5E8) : const Color(0xFFFFEED2))]),
        Text('${r['category'] ?? ''}  •  ${r['subdistrict'] ?? ''}', style: const TextStyle(color: Colors.blueGrey)), const SizedBox(height: 6), Text('${r['description'] ?? ''}', maxLines: 3, overflow: TextOverflow.ellipsis), const SizedBox(height: 8),
        Wrap(spacing: 7, children: [if (admin || (r['created_by']?.toString() == db.auth.currentUser?.id && r['status'] != 'approved')) OutlinedButton.icon(onPressed: () => _edit(r), icon: const Icon(Icons.edit_outlined), label: const Text('แก้ไข')), if (admin) OutlinedButton.icon(onPressed: () => _publish(r), icon: Icon(r['status'] == 'approved' ? Icons.visibility_off : Icons.check_circle_outline), label: Text(r['status'] == 'approved' ? 'ยกเลิกเผยแพร่' : 'อนุมัติเผยแพร่')), if (admin) TextButton.icon(onPressed: () => _delete(r), icon: const Icon(Icons.delete_outline), label: const Text('ลบ'))]),
      ]))))
    ]))));
  }
}

class _SpecialEditor extends StatefulWidget {
  final bool library, admin; final String district; final Map<String,dynamic>? existing;
  const _SpecialEditor({required this.library, required this.admin, required this.district, this.existing});
  @override State<_SpecialEditor> createState()=>_SpecialEditorState();
}
class _SpecialEditorState extends State<_SpecialEditor> {
  final db=Supabase.instance.client; final drive=GoogleDriveService(); final form=GlobalKey<FormState>();
  final title=TextEditingController(), category=TextEditingController(), description=TextEditingController();
  final fields=<String,TextEditingController>{
    'address':TextEditingController(),'building_use':TextEditingController(),'permission_case':TextEditingController(),'independence':TextEditingController(),
    'opening_days':TextEditingController(),'weekday_hours':TextEditingController(),'weekend_hours':TextEditingController(),'learner_capacity':TextEditingController(),'parking_capacity':TextEditingController(),
    'internet':TextEditingController(),'water_supply':TextEditingController(),'electricity':TextEditingController(),'toilet':TextEditingController(),
    'notebook':TextEditingController(),'desktop':TextEditingController(),'tv':TextEditingController(),'tablet':TextEditingController(),'projector':TextEditingController(),'tables':TextEditingController(),'chairs':TextEditingController(),
    'background_history':TextEditingController(),'resource_history':TextEditingController(),'awards':TextEditingController(),'contact':TextEditingController(),'phone':TextEditingController(),'latitude':TextEditingController(),'longitude':TextEditingController(),
  };
  static const districts=['เกาะเปาะ','ลิปะสะโง','คอลอตันหยง','ดอนรัก','ดาโต๊ะ','ตุยง','ท่ากำชำ','บางเขา','บางตาวา','บ่อทอง','ปุโละปุโย','ยาบี','ห้องสมุดประชาชนอำเภอหนองจิก'];
  String district=''; bool saving=false; List<String> photoIds=[],documentIds=[]; final List<PlatformFile> newPhotos=[],newDocs=[];
  @override void initState(){super.initState();final r=widget.existing;title.text='${r?['title']??''}';category.text='${r?['category']??''}';description.text='${r?['description']??''}';district='${r?['subdistrict']??widget.district}';photoIds=List<String>.from(r?['photo_drive_ids']??[]);documentIds=List<String>.from(r?['document_drive_ids']??[]);Map<String,dynamic> d={};
    final rawDetails=r?['details'];
    if(rawDetails is Map){d=Map<String,dynamic>.from(rawDetails);}
    else if(rawDetails is String && rawDetails.trim().isNotEmpty){
      try { final decoded=jsonDecode(rawDetails); if(decoded is Map) d=Map<String,dynamic>.from(decoded); } catch(_){}
    }
    for(final e in fields.entries){e.value.text='${d[e.key]??''}';}}
  @override void dispose(){title.dispose();category.dispose();description.dispose();for(final c in fields.values){c.dispose();}super.dispose();}
  Color get _accent => widget.library ? const Color(0xFF168B9A) : const Color(0xFF9B55D4);
  InputDecoration dec(String label,IconData icon)=>InputDecoration(labelText:label,labelStyle:TextStyle(color:_accent,fontSize:14,fontWeight:FontWeight.w800),floatingLabelStyle:TextStyle(color:_accent,fontSize:13,fontWeight:FontWeight.w900),floatingLabelBehavior:FloatingLabelBehavior.always,contentPadding:const EdgeInsets.fromLTRB(16,30,16,18),prefixIcon:Icon(icon,color:_accent),filled:true,fillColor:Colors.white,border:OutlineInputBorder(borderRadius:BorderRadius.circular(15),borderSide:BorderSide(color:_accent.withValues(alpha:.24))),enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(15),borderSide:BorderSide(color:_accent.withValues(alpha:.24))),focusedBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(15),borderSide:BorderSide(color:_accent,width:2)));
  Widget field(String key,String label,IconData icon,{int lines=1})=>Padding(padding:const EdgeInsets.only(bottom:12),child:TextFormField(style:const TextStyle(color:Color(0xFF263746),fontSize:15,height:1.4),controller:fields[key],maxLines:lines,decoration:dec(label,icon)));
  Widget section(String title,IconData icon,List<Widget> children)=>Card(color:Colors.white,elevation:0,margin:const EdgeInsets.only(bottom:16),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(22),side:BorderSide(color:_accent.withValues(alpha:.22))),child:Padding(padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[Container(width:42,height:42,decoration:BoxDecoration(gradient:LinearGradient(colors:[_accent,Color.lerp(_accent,Colors.white,.22)!]),borderRadius:BorderRadius.circular(13)),child:Icon(icon,color:Colors.white)),const SizedBox(width:12),Text(title,style:TextStyle(fontSize:18,fontWeight:FontWeight.w900,color:_accent))]),const SizedBox(height:16),...children])));
  Future<void> pick(bool photo)async{final r=await FilePicker.platform.pickFiles(allowMultiple:true,withData:true,type:photo?FileType.image:FileType.custom,allowedExtensions:photo?null:['pdf','doc','docx','xls','xlsx','ppt','pptx']);if(r!=null&&mounted)setState(()=>(photo?newPhotos:newDocs).addAll(r.files));}
  Widget photoPreview(){
    if(newPhotos.isEmpty)return const SizedBox.shrink();
    return Padding(padding:const EdgeInsets.only(top:12),child:GridView.builder(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),itemCount:newPhotos.length,gridDelegate:const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent:180,mainAxisSpacing:10,crossAxisSpacing:10,childAspectRatio:1),itemBuilder:(context,index){final f=newPhotos[index];final bytes=f.bytes;return Stack(fit:StackFit.expand,children:[ClipRRect(borderRadius:BorderRadius.circular(12),child:bytes==null?Container(color:Colors.black12,child:const Icon(Icons.broken_image)):Image.memory(bytes,fit:BoxFit.cover,errorBuilder:(_,__,___)=>Container(color:Colors.black12,child:const Icon(Icons.broken_image)))),Positioned(left:4,right:4,bottom:4,child:Container(padding:const EdgeInsets.symmetric(horizontal:6,vertical:4),decoration:BoxDecoration(color:Colors.black54,borderRadius:BorderRadius.circular(7)),child:Text(f.name,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontSize:11)))),Positioned(right:4,top:4,child:Material(color:Colors.black54,borderRadius:BorderRadius.circular(20),child:InkWell(onTap:()=>setState(()=>newPhotos.removeAt(index)),borderRadius:BorderRadius.circular(20),child:const Padding(padding:EdgeInsets.all(5),child:Icon(Icons.close,color:Colors.white,size:17))))) ]); }));
  }
  Future<void> gps()async{try{if(!await Geolocator.isLocationServiceEnabled())throw Exception('กรุณาเปิดบริการตำแหน่ง');var perm=await Geolocator.checkPermission();if(perm==LocationPermission.denied)perm=await Geolocator.requestPermission();if(perm==LocationPermission.denied||perm==LocationPermission.deniedForever)throw Exception('ไม่ได้รับอนุญาตให้ใช้ตำแหน่ง');final pos=await Geolocator.getCurrentPosition(locationSettings:const LocationSettings(accuracy:LocationAccuracy.high));if(mounted)setState((){fields['latitude']!.text=pos.latitude.toStringAsFixed(6);fields['longitude']!.text=pos.longitude.toStringAsFixed(6);});}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$e')));}}
  Future<void> save()async{if(!(form.currentState?.validate()??false))return;if(district.isEmpty){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('กรุณาเลือกพื้นที่/หน่วยงาน')));return;}setState(()=>saving=true);try{final user=db.auth.currentUser;if(user==null)throw Exception('กรุณาเข้าสู่ระบบ');final folder=widget.library?'ห้องสมุดประชาชนอำเภอหนองจิก':'สารสร้างการรับรู้';Future<void> upload(List<PlatformFile> files,List<String> ids)async{for(final f in files){final bytes=f.bytes??(throw Exception('อ่านไฟล์ ${f.name} ไม่ได้'));final ext=f.extension?.toLowerCase()??'';final mime={'jpg':'image/jpeg','jpeg':'image/jpeg','png':'image/png','webp':'image/webp','pdf':'application/pdf','doc':'application/msword','docx':'application/vnd.openxmlformats-officedocument.wordprocessingml.document','xls':'application/vnd.ms-excel','xlsx':'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet','ppt':'application/vnd.ms-powerpoint','pptx':'application/vnd.openxmlformats-officedocument.presentationml.presentation'}[ext]??'application/octet-stream';final result=await drive.upload(bytes:bytes,fileName:f.name,mimeType:mime,folderName:'$district/$folder',category:'other',subdistrict:district);final id='${result['id']??''}';if(id.isEmpty)throw Exception('อัปโหลด ${f.name} ไม่สำเร็จ');ids.add(id);}}
    await upload(newPhotos,photoIds);await upload(newDocs,documentIds);final lat=double.tryParse(fields['latitude']!.text.trim()),lng=double.tryParse(fields['longitude']!.text.trim());if((lat==null)!=(lng==null))throw Exception('กรุณากรอก Latitude และ Longitude ให้ครบ');if(lat!=null&&(lat < -90||lat>90||lng! < -180||lng! > 180))throw Exception('พิกัด GPS ไม่ถูกต้อง');
    final payload=<String,dynamic>{'title':title.text.trim(),'category':category.text.trim(),'description':description.text.trim(),'subdistrict':district,'photo_drive_ids':photoIds,'document_drive_ids':documentIds};if(widget.library){payload['details']=jsonEncode({for(final e in fields.entries)e.key:e.value.text.trim()});}final table=widget.library?'public_library_items':'awareness_media_items';if(widget.existing==null){await db.from(table).insert({...payload,'created_by':user.id,'status':'pending','is_public':false});}else{await db.from(table).update(payload).eq('id',widget.existing!['id']);}if(mounted)Navigator.pop(context,true);
  }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('บันทึกไม่สำเร็จ: $e'),backgroundColor:Colors.red));}finally{if(mounted)setState(()=>saving=false);}}
  @override Widget build(BuildContext context){
    if (!widget.library) {
      return Scaffold(
        backgroundColor: const Color(0xFF073747),
        appBar: AppBar(
          foregroundColor: Colors.white,
          title: Text(widget.existing == null
              ? 'เพิ่มข้อมูลสารสร้างการรับรู้'
              : 'แก้ไขสารสร้างการรับรู้'),
          flexibleSpace: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [_accent, Color.lerp(_accent, Colors.white, .32)!],
              ),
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
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 950),
              child: Form(
                key: form,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [_accent, Color.lerp(_accent, Colors.white, .30)!],
                        ),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .20),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(Icons.campaign_rounded,
                                color: Colors.white, size: 30),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('สารสร้างการรับรู้',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 21,
                                        fontWeight: FontWeight.w900)),
                                SizedBox(height: 4),
                                Text('กรอกข้อมูลและแนบสื่อเพื่อเผยแพร่ให้ประชาชนและผู้เรียน',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    section('ข้อมูลสารสร้างการรับรู้', Icons.info_outline, [
                      TextFormField(
                        style: const TextStyle(color: Color(0xFF263746), fontSize: 15),
                        controller: title,
                        decoration: dec('ชื่อเรื่อง / หัวข้อ *', Icons.title),
                        validator: (v) => (v?.trim().isEmpty ?? true)
                            ? 'กรุณากรอกชื่อเรื่อง'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        style: const TextStyle(color: Color(0xFF263746), fontSize: 15),
                        controller: category,
                        decoration: dec('ประเภท / หมวดหมู่', Icons.category),
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        value: districts.contains(district) ? district : null,
                        decoration: dec('พื้นที่/หน่วยงาน', Icons.location_city),
                        items: (widget.admin ? districts : [widget.district])
                            .where((e) => e.isNotEmpty)
                            .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                            .toList(),
                        onChanged: (v) => setState(() => district = v ?? ''),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        style: const TextStyle(
                            color: Color(0xFF263746), fontSize: 15, height: 1.45),
                        controller: description,
                        maxLines: 6,
                        decoration: dec('รายละเอียด / เนื้อหา', Icons.description),
                      ),
                    ]),
                    section('รูปภาพและเอกสารประกอบ', Icons.perm_media_rounded, [
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _accent,
                              side: BorderSide(color: _accent, width: 1.3),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 12),
                            ),
                            onPressed: saving ? null : () => pick(true),
                            icon: const Icon(Icons.image),
                            label: Text('เพิ่มรูปภาพ (${photoIds.length + newPhotos.length})'),
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _accent,
                              side: BorderSide(color: _accent, width: 1.3),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 12),
                            ),
                            onPressed: saving ? null : () => pick(false),
                            icon: const Icon(Icons.attach_file),
                            label: Text('เพิ่มเอกสาร (${documentIds.length + newDocs.length})'),
                          ),
                        ],
                      ),
                      photoPreview(),
                      if (newDocs.isNotEmpty)
                        ...newDocs.map((f) => ListTile(
                              dense: true,
                              leading: Icon(Icons.insert_drive_file, color: _accent),
                              title: Text(f.name,
                                  style: const TextStyle(color: Color(0xFF263746))),
                              trailing: IconButton(
                                onPressed: () => setState(() => newDocs.remove(f)),
                                icon: Icon(Icons.close, color: _accent),
                              ),
                            )),
                    ]),
                    const SizedBox(height: 4),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: _accent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: saving ? null : save,
                      icon: const Icon(Icons.save),
                      label: Text(saving ? 'กำลังบันทึก...' : 'บันทึกเพื่อรอการอนุมัติ'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Scaffold(backgroundColor:const Color(0xFF073747),appBar:AppBar(title:Text(widget.existing==null?'เพิ่มข้อมูลห้องสมุดประชาชนอำเภอหนองจิก':'แก้ไขข้อมูลห้องสมุดประชาชนอำเภอหนองจิก'),foregroundColor:Colors.white,flexibleSpace:Container(decoration:BoxDecoration(gradient:LinearGradient(colors:[const Color(0xFF168B9A),Color.lerp(const Color(0xFF168B9A),Colors.white,.35)!])))),body:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:1050),child:Form(key:form,child:ListView(padding:const EdgeInsets.all(22),children:[
      section('ข้อมูลทั่วไป',Icons.info_outline,[TextFormField(style:const TextStyle(color:Color(0xFF263746),fontSize:15),controller:title,decoration:dec('ชื่อห้องสมุด / ชื่อกิจกรรม *',Icons.local_library),validator:(v)=>(v?.trim().isEmpty??true)?'กรุณากรอกชื่อข้อมูล':null),const SizedBox(height:12),TextFormField(style:const TextStyle(color:Color(0xFF263746),fontSize:15),controller:category,decoration:dec('ประเภทข้อมูล / หมวดหมู่',Icons.category)),const SizedBox(height:12),DropdownButtonFormField<String>(value:districts.contains(district)?district:null,decoration:dec('หน่วยงาน / พื้นที่รับผิดชอบ',Icons.location_city),items:(widget.admin?districts:[widget.district]).where((e)=>e.isNotEmpty).map((d)=>DropdownMenuItem(value:d,child:Text(d))).toList(),onChanged:(v)=>setState(()=>district=v??'')),const SizedBox(height:12),TextFormField(style:const TextStyle(color:Color(0xFF263746),fontSize:15,height:1.45),controller:description,maxLines:4,decoration:dec('รายละเอียด / ข้อมูลบริการของห้องสมุด',Icons.description))]),
      section('ข้อมูลอาคารสถานที่',Icons.apartment,[field('building_use','ลักษณะการใช้อาคาร',Icons.business),field('permission_case','กรณีได้รับอนุญาต',Icons.fact_check),field('independence','ความเป็นเอกเทศ',Icons.apartment),field('address','ที่อยู่ / สถานที่ตั้ง',Icons.place)]),
      section('เวลาเปิดทำการ',Icons.access_time,[field('opening_days','วันเปิดทำการ',Icons.calendar_month),field('weekday_hours','วันจันทร์–ศุกร์',Icons.work),field('weekend_hours','วันเสาร์–อาทิตย์',Icons.weekend),field('learner_capacity','ความจุรองรับผู้เข้าใช้บริการ (คน)',Icons.groups),field('parking_capacity','ที่จอดรถรองรับได้ (คัน)',Icons.local_parking)]),
      section('สิ่งอำนวยความสะดวก',Icons.handyman,[field('internet','อินเทอร์เน็ต',Icons.wifi),field('water_supply','น้ำประปา',Icons.water_drop),field('electricity','ไฟฟ้า',Icons.bolt),field('toilet','สุขา',Icons.wc)]),
      section('ครุภัณฑ์',Icons.inventory_2,[field('notebook','Notebook',Icons.laptop),field('desktop','Desktop',Icons.desktop_windows),field('tv','TV',Icons.tv),field('tablet','Tablet',Icons.tablet),field('projector','Projector',Icons.videocam),field('tables','โต๊ะ',Icons.table_restaurant),field('chairs','เก้าอี้',Icons.chair)]),
      section('ประวัติและรางวัล',Icons.workspace_premium,[field('background_history','ประวัติความเป็นมา',Icons.history,lines:4),field('resource_history','ประวัติห้องสมุด / การพัฒนา',Icons.menu_book,lines:4),field('awards','รางวัลที่ได้รับ',Icons.emoji_events,lines:3)]),
      section('รูปภาพและเอกสาร',Icons.photo_library,[Wrap(spacing:10,runSpacing:8,children:[OutlinedButton.icon(style:OutlinedButton.styleFrom(foregroundColor:_accent,side:BorderSide(color:_accent,width:1.2),padding:const EdgeInsets.symmetric(horizontal:14,vertical:12)),onPressed:saving?null:()=>pick(true),icon:const Icon(Icons.add_photo_alternate),label:Text('อัปโหลดรูปภาพ (${photoIds.length+newPhotos.length})')),OutlinedButton.icon(style:OutlinedButton.styleFrom(foregroundColor:_accent,side:BorderSide(color:_accent,width:1.2),padding:const EdgeInsets.symmetric(horizontal:14,vertical:12)),onPressed:saving?null:()=>pick(false),icon:const Icon(Icons.upload_file),label:Text('อัปโหลดเอกสาร (${documentIds.length+newDocs.length})'))]),photoPreview(),...newDocs.map((f)=>ListTile(title:Text(f.name),leading:const Icon(Icons.insert_drive_file),trailing:IconButton(onPressed:()=>setState(()=>newDocs.remove(f)),icon:const Icon(Icons.close))))]),
      section('ผู้ประสานงาน',Icons.contact_phone,[field('contact','ชื่อผู้ประสานงาน',Icons.person),field('phone','เบอร์โทรศัพท์',Icons.phone)]),
      section('พิกัด GPS',Icons.location_on,[field('latitude','Latitude',Icons.north),field('longitude','Longitude',Icons.east),FilledButton.icon(onPressed:saving?null:gps,icon:const Icon(Icons.my_location),label:const Text('ดึงพิกัดอัตโนมัติ'))]),
      Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:const Color(0xFF9BF0DF),borderRadius:BorderRadius.circular(15)),child:const Text('ข้อมูลจะถูกส่งเป็น “รอตรวจสอบ” และจะแสดงต่อสาธารณะหลังแอดมินอนุมัติ')),const SizedBox(height:16),SizedBox(height:58,child:FilledButton.icon(onPressed:saving?null:save,icon:const Icon(Icons.save),label:Text(saving?'กำลังบันทึก...':'บันทึกและส่งให้ห้องสมุดตรวจสอบ')))
    ])))));
  }
}
