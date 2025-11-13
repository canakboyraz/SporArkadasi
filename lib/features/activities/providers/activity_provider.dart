import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/supabase_config.dart';
import '../models/activity.dart';
import '../models/participant.dart';

// Activity service provider
final activityServiceProvider = Provider<ActivityService>((ref) {
  return ActivityService();
});

// Activities list provider
final activitiesProvider = FutureProvider.autoDispose<List<Activity>>((ref) async {
  final service = ref.watch(activityServiceProvider);
  return await service.getActivities();
});

// Single activity provider
final activityProvider = FutureProvider.autoDispose.family<Activity?, String>((ref, activityId) async {
  final service = ref.watch(activityServiceProvider);
  return await service.getActivity(activityId);
});

// User's activities provider
final myActivitiesProvider = FutureProvider.autoDispose<List<Activity>>((ref) async {
  final service = ref.watch(activityServiceProvider);
  return await service.getMyActivities();
});

class ActivityService {
  final _supabase = SupabaseConfig.client;

  // Aktivite oluştur
  Future<Activity> createActivity({
    required String title,
    required String description,
    required String sportType,
    required String skillLevel,
    required String genderPreference,
    required DateTime dateTime,
    required double latitude,
    required double longitude,
    required String locationName,
    required int maxParticipants,
  }) async {
    final userId = _supabase.auth.currentUser!.id;

    final response = await _supabase.from('activities').insert({
      'creator_id': userId,
      'title': title,
      'description': description,
      'sport_type': sportType,
      'skill_level': skillLevel,
      'gender_preference': genderPreference,
      'date_time': dateTime.toIso8601String(),
      'latitude': latitude,
      'longitude': longitude,
      'location_name': locationName,
      'max_participants': maxParticipants,
      'current_participants': 1,
      'status': 'open',
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    }).select().single();

    // Oluşturan kişiyi otomatik katılımcı olarak ekle
    await _supabase.from('participants').insert({
      'activity_id': response['id'],
      'user_id': userId,
      'status': 'approved',
      'created_at': DateTime.now().toIso8601String(),
    });

    return Activity.fromJson(response);
  }

  // Aktiviteleri getir (konum filtrelemesi ile)
  Future<List<Activity>> getActivities({
    double? latitude,
    double? longitude,
    double? radiusKm,
    String? sportType,
  }) async {
    var query = _supabase
        .from('activities')
        .select('''
          *,
          creator:users!creator_id(id, full_name, avatar_url),
          participants:participants(id, user_id, status)
        ''')
        .eq('status', 'open')
        .gte('date_time', DateTime.now().toIso8601String())
        .order('date_time', ascending: true);

    if (sportType != null) {
      query = query.eq('sport_type', sportType);
    }

    final response = await query;
    final activities = (response as List).map((json) => Activity.fromJson(json)).toList();

    // Konum filtrelemesi (basit mesafe hesabı)
    if (latitude != null && longitude != null && radiusKm != null) {
      return activities.where((activity) {
        final distance = _calculateDistance(
          latitude,
          longitude,
          activity.latitude,
          activity.longitude,
        );
        return distance <= radiusKm;
      }).toList();
    }

    return activities;
  }

  // Tek bir aktiviteyi getir
  Future<Activity?> getActivity(String activityId) async {
    try {
      final response = await _supabase
          .from('activities')
          .select('''
            *,
            creator:users!creator_id(id, full_name, avatar_url),
            participants:participants(
              id,
              user_id,
              status,
              user:users(id, full_name, avatar_url)
            )
          ''')
          .eq('id', activityId)
          .single();

      return Activity.fromJson(response);
    } catch (e) {
      return null;
    }
  }

  // Kullanıcının aktivitelerini getir
  Future<List<Activity>> getMyActivities() async {
    final userId = _supabase.auth.currentUser!.id;

    // Oluşturduğum aktiviteler
    final createdActivities = await _supabase
        .from('activities')
        .select('''
          *,
          creator:users!creator_id(id, full_name, avatar_url),
          participants:participants(id, user_id, status)
        ''')
        .eq('creator_id', userId)
        .order('date_time', ascending: false);

    // Katıldığım aktiviteler
    final participantActivities = await _supabase
        .from('participants')
        .select('''
          activity:activities(
            *,
            creator:users!creator_id(id, full_name, avatar_url),
            participants:participants(id, user_id, status)
          )
        ''')
        .eq('user_id', userId)
        .eq('status', 'approved');

    final activities = <Activity>[];

    for (final json in createdActivities) {
      activities.add(Activity.fromJson(json));
    }

    for (final json in participantActivities) {
      if (json['activity'] != null) {
        final activity = Activity.fromJson(json['activity']);
        if (!activities.any((a) => a.id == activity.id)) {
          activities.add(activity);
        }
      }
    }

    activities.sort((a, b) => b.dateTime.compareTo(a.dateTime));
    return activities;
  }

  // Aktiviteye katılım isteği gönder
  Future<void> joinActivity(String activityId) async {
    final userId = _supabase.auth.currentUser!.id;

    await _supabase.from('participants').insert({
      'activity_id': activityId,
      'user_id': userId,
      'status': 'pending',
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // Katılım isteğini onayla/reddet
  Future<void> updateParticipantStatus({
    required String participantId,
    required String status,
  }) async {
    await _supabase.from('participants').update({
      'status': status,
    }).eq('id', participantId);

    // Onaylandıysa aktivitenin katılımcı sayısını artır
    if (status == 'approved') {
      final participant = await _supabase
          .from('participants')
          .select('activity_id')
          .eq('id', participantId)
          .single();

      final activity = await _supabase
          .from('activities')
          .select('current_participants, max_participants')
          .eq('id', participant['activity_id'])
          .single();

      final newCount = (activity['current_participants'] as int) + 1;

      await _supabase.from('activities').update({
        'current_participants': newCount,
        'status': newCount >= (activity['max_participants'] as int) ? 'full' : 'open',
      }).eq('id', participant['activity_id']);
    }
  }

  // Aktiviteden ayrıl
  Future<void> leaveActivity(String activityId) async {
    final userId = _supabase.auth.currentUser!.id;

    await _supabase
        .from('participants')
        .delete()
        .eq('activity_id', activityId)
        .eq('user_id', userId);

    // Katılımcı sayısını azalt
    final activity = await _supabase
        .from('activities')
        .select('current_participants')
        .eq('id', activityId)
        .single();

    await _supabase.from('activities').update({
      'current_participants': (activity['current_participants'] as int) - 1,
      'status': 'open',
    }).eq('id', activityId);
  }

  // Aktiviteyi iptal et
  Future<void> cancelActivity(String activityId) async {
    await _supabase.from('activities').update({
      'status': 'cancelled',
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', activityId);
  }

  // Mesafe hesaplama (Haversine formülü - basitleştirilmiş)
  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371; // km

    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);

    final a = (dLat / 2).sin() * (dLat / 2).sin() +
        _toRadians(lat1).cos() * _toRadians(lat2).cos() *
            (dLon / 2).sin() * (dLon / 2).sin();

    final c = 2 * (a.sqrt()).asin();

    return earthRadius * c;
  }

  double _toRadians(double degree) {
    return degree * 3.141592653589793 / 180;
  }
}
