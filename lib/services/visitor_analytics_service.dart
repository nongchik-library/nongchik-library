import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Anonymous analytics: stores a random browser token only; never stores names,
/// email addresses, phone numbers, or other personal information.
class VisitorAnalyticsService {
  static const _visitorKey = 'nongchik_learn_hub_anonymous_visitor_v1';
  static const topics = <String, String>{
    'learning_resources': 'แหล่งเรียนรู้',
    'local_wisdom': 'ภูมิปัญญาท้องถิ่น',
    'local_scholars': 'ประวัติชาวบ้าน',
    'community_book_houses': 'บ้านหนังสือชุมชน',
    'subdistrict_learning_centers': 'ศกร.ระดับตำบล',
    'public_library_items': 'ห้องสมุดประชาชน',
    'mobile_market_libraries': 'ห้องสมุดเคลื่อนที่สำหรับชาวตลาด',
    'awareness_media_items': 'สารสร้างการรับรู้',
  };

  static Future<String> _visitorId() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString(_visitorKey);
    if (id == null || id.isEmpty) {
      final random = Random.secure();
      id = '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-${List.generate(4, (_) => random.nextInt(0x7fffffff).toRadixString(36)).join()}';
      await prefs.setString(_visitorKey, id);
    }
    return id;
  }

  static Future<void> recordTopic(String topicKey) async {
    final title = topics[topicKey];
    if (title == null) return;
    await _record(topicKey: topicKey, topicTitle: title);
  }

  static Future<void> recordItem({required String topicKey, required String itemId, required String itemTitle}) async {
    final topicTitle = topics[topicKey];
    if (topicTitle == null || itemId.trim().isEmpty) return;
    await _record(topicKey: topicKey, topicTitle: topicTitle, itemId: itemId, itemTitle: itemTitle);
  }

  static Future<void> _record({required String topicKey, required String topicTitle, String? itemId, String? itemTitle}) async {
    try {
      final visitorId = await _visitorId();
      await Supabase.instance.client.rpc('record_learn_hub_visit', params: {
        'p_topic_key': topicKey,
        'p_topic_title': topicTitle,
        'p_item_id': itemId,
        'p_item_title': itemTitle,
        'p_visitor_id': visitorId,
      });
    } catch (_) {
      // Analytics must never interrupt public learning content.
    }
  }
}
