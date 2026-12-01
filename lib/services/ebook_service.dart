import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'google_drive_service.dart';

class EbookService {
  final SupabaseClient db = Supabase.instance.client;
  final GoogleDriveService drive = GoogleDriveService();
  static const _visitorKey = 'nongchik_ebook_visitor_v1';

  Future<List<Map<String, dynamic>>> getPublished() async {
    final data = await db.from('public_ebooks').select().order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(data);
  }

  Future<List<Map<String, dynamic>>> getManageable({required bool admin}) async {
    var query = db.from('ebooks').select();
    if (!admin) query = query.eq('created_by', db.auth.currentUser!.id);
    final data = await query.order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(data);
  }

  Future<bool> isAdmin() async {
    final user = db.auth.currentUser;
    if (user == null) return false;
    final row = await db.from('profiles').select('role,is_active').eq('id', user.id).maybeSingle();
    return row?['role'] == 'admin' && row?['is_active'] != false;
  }

  Future<void> addBook({
    required String title,
    required String author,
    required String category,
    required String description,
    required String sourceType,
    String? externalUrl,
    String? pdfDriveId,
    String? coverDriveId,
  }) async {
    final user = db.auth.currentUser;
    if (user == null) throw Exception('กรุณาเข้าสู่ระบบก่อนเพิ่มหนังสือ');
    await db.from('ebooks').insert({
      'title': title.trim(),
      'author': author.trim(),
      'category': category.trim().isEmpty ? 'ทั่วไป' : category.trim(),
      'description': description.trim(),
      'source_type': sourceType,
      'external_url': sourceType == 'link' ? externalUrl?.trim() : null,
      'pdf_drive_id': sourceType == 'upload' ? pdfDriveId : null,
      'cover_drive_id': coverDriveId,
      'status': 'pending',
      'created_by': user.id,
    });
  }

  Future<void> setStatus(String id, String status) async {
    await db.from('ebooks').update({
      'status': status,
      'approved_by': status == 'approved' ? db.auth.currentUser?.id : null,
      'approved_at': status == 'approved' ? DateTime.now().toUtc().toIso8601String() : null,
    }).eq('id', id);
  }

  Future<void> deleteBook(String id) async {
    await db.from('ebooks').delete().eq('id', id);
  }

  /// Returns null when the event is saved; otherwise returns a diagnostic message.
  /// Analytics failures must never block the reader from opening the book.
  Future<String?> recordEvent({required String ebookId, required String eventType}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      var visitorId = prefs.getString(_visitorKey);
      if (visitorId == null || visitorId.length < 12) {
        final random = Random.secure();
        visitorId = '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-${List.generate(4, (_) => random.nextInt(0x7fffffff).toRadixString(36)).join()}';
        await prefs.setString(_visitorKey, visitorId);
      }

      await db.rpc('record_ebook_event', params: {
        'p_ebook_id': ebookId,
        'p_event_type': eventType,
        'p_visitor_id': visitorId,
      });
      return null;
    } catch (e, stack) {
      // Keep the public reading flow working, but expose the exact failure to the UI
      // and browser debug console so analytics issues can be diagnosed.
      debugPrint('E-book analytics failed [$eventType, $ebookId]: $e');
      debugPrintStack(stackTrace: stack);
      return e.toString();
    }
  }

  String coverUrl(String id) => drive.imageUrl(id, thumbnail: true);
  String previewUrl(String id) => 'https://drive.google.com/file/d/${Uri.encodeComponent(id)}/preview';
  String downloadUrl(String id) => drive.downloadUrl(id);
}
