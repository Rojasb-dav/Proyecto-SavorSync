import '../../models/notification_model.dart';
import 'api_service.dart';
import 'live_sync.dart';

class NotificationService {
  static final _api=ApiService();
  static Future<List<NotificationModel>> list(String owner)=>_api.getNotifications(owner);
  static Future<Map<String,dynamic>> settings() async {
    final response=await _api.dio.get('/inbox/preferences');
    return Map<String,dynamic>.from(response.data as Map);
  }
  static Future<void> configure(String type,String channel,bool enabled,{int? mutedUntil}) async {
    await _api.dio.put('/inbox/preferences',data:{
      'type':type,'channel':channel,'enabled':enabled,'mutedUntil':mutedUntil,
    });
  }
  static Future<void> markAsRead(String id) async {
    await _api.markNotificationRead(id);
  }
  static Future<void> markAllAsRead() async {
    await _api.dio.put('/notifications/read-all');
  }
  static Future<void> deleteNotification(String id) async {
    await _api.dio.delete('/notifications/$id');
  }
  static Future<void> clearAllNotifications() async {
    await _api.dio.delete('/notifications');
  }
  static Future<List<Map<String,dynamic>>> incoming() async {
    final result=await _api.dio.get('/social/privacy');
    return (result.data['incoming'] as List).cast<Map<String,dynamic>>();
  }
  static Future<void> decide(String sender,bool approve) async {
    await _api.dio.put('/social/requests/$sender',queryParameters:{'approve':approve});
    LiveSync.refresh();
  }
}
