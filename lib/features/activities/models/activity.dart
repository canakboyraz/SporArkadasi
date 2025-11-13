class Activity {
  final String id;
  final String creatorId;
  final String title;
  final String description;
  final String sportType;
  final String skillLevel;
  final String genderPreference;
  final DateTime dateTime;
  final double latitude;
  final double longitude;
  final String locationName;
  final int maxParticipants;
  final int currentParticipants;
  final String status; // 'open', 'full', 'completed', 'cancelled'
  final DateTime createdAt;
  final DateTime updatedAt;

  // İlişkili veriler (join edilmiş)
  final Map<String, dynamic>? creator;
  final List<Map<String, dynamic>>? participants;

  Activity({
    required this.id,
    required this.creatorId,
    required this.title,
    required this.description,
    required this.sportType,
    required this.skillLevel,
    required this.genderPreference,
    required this.dateTime,
    required this.latitude,
    required this.longitude,
    required this.locationName,
    required this.maxParticipants,
    required this.currentParticipants,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.creator,
    this.participants,
  });

  factory Activity.fromJson(Map<String, dynamic> json) {
    return Activity(
      id: json['id'] as String,
      creatorId: json['creator_id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      sportType: json['sport_type'] as String,
      skillLevel: json['skill_level'] as String,
      genderPreference: json['gender_preference'] as String,
      dateTime: DateTime.parse(json['date_time'] as String),
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      locationName: json['location_name'] as String,
      maxParticipants: json['max_participants'] as int,
      currentParticipants: json['current_participants'] as int,
      status: json['status'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      creator: json['creator'] as Map<String, dynamic>?,
      participants: json['participants'] != null
          ? List<Map<String, dynamic>>.from(json['participants'] as List)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'creator_id': creatorId,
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
      'current_participants': currentParticipants,
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Activity copyWith({
    String? id,
    String? creatorId,
    String? title,
    String? description,
    String? sportType,
    String? skillLevel,
    String? genderPreference,
    DateTime? dateTime,
    double? latitude,
    double? longitude,
    String? locationName,
    int? maxParticipants,
    int? currentParticipants,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    Map<String, dynamic>? creator,
    List<Map<String, dynamic>>? participants,
  }) {
    return Activity(
      id: id ?? this.id,
      creatorId: creatorId ?? this.creatorId,
      title: title ?? this.title,
      description: description ?? this.description,
      sportType: sportType ?? this.sportType,
      skillLevel: skillLevel ?? this.skillLevel,
      genderPreference: genderPreference ?? this.genderPreference,
      dateTime: dateTime ?? this.dateTime,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      locationName: locationName ?? this.locationName,
      maxParticipants: maxParticipants ?? this.maxParticipants,
      currentParticipants: currentParticipants ?? this.currentParticipants,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      creator: creator ?? this.creator,
      participants: participants ?? this.participants,
    );
  }

  bool get isFull => currentParticipants >= maxParticipants;
  bool get isOpen => status == 'open' && !isFull;
  bool get isPast => dateTime.isBefore(DateTime.now());
}
