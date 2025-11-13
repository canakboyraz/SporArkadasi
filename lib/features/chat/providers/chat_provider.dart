import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/config/supabase_config.dart';
import '../models/message.dart';

// Chat service provider
final chatServiceProvider = Provider<ChatService>((ref) {
  return ChatService();
});

// Messages stream provider
final messagesStreamProvider = StreamProvider.autoDispose.family<List<Message>, String>((ref, activityId) {
  final service = ref.watch(chatServiceProvider);
  return service.getMessagesStream(activityId);
});

class ChatService {
  final _supabase = SupabaseConfig.client;

  // Mesajları stream olarak getir (realtime)
  Stream<List<Message>> getMessagesStream(String activityId) {
    return _supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('activity_id', activityId)
        .order('created_at', ascending: true)
        .map((data) {
          return data.map((json) {
            // Kullanıcı bilgisini ayrıca çek
            return Message.fromJson(json);
          }).toList();
        });
  }

  // Mesaj gönder
  Future<Message> sendMessage({
    required String activityId,
    required String content,
    String type = 'text',
  }) async {
    final userId = _supabase.auth.currentUser!.id;

    final response = await _supabase.from('messages').insert({
      'activity_id': activityId,
      'sender_id': userId,
      'content': content,
      'type': type,
      'created_at': DateTime.now().toIso8601String(),
    }).select().single();

    return Message.fromJson(response);
  }

  // Sistem mesajı gönder
  Future<void> sendSystemMessage({
    required String activityId,
    required String content,
  }) async {
    await _supabase.from('messages').insert({
      'activity_id': activityId,
      'sender_id': '00000000-0000-0000-0000-000000000000', // Sistem kullanıcı ID'si
      'content': content,
      'type': 'system',
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // Mesajları getir (sayfalama ile)
  Future<List<Message>> getMessages({
    required String activityId,
    int limit = 50,
    int offset = 0,
  }) async {
    final response = await _supabase
        .from('messages')
        .select('''
          *,
          sender:users!sender_id(id, full_name, avatar_url)
        ''')
        .eq('activity_id', activityId)
        .order('created_at', ascending: false)
        .range(offset, offset + limit - 1);

    return (response as List).reversed.map((json) => Message.fromJson(json)).toList();
  }

  // Mesajı sil
  Future<void> deleteMessage(String messageId) async {
    await _supabase.from('messages').delete().eq('id', messageId);
  }
}
