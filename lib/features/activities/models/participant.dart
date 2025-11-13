class Participant {
  final String id;
  final String activityId;
  final String userId;
  final String status; // 'pending', 'approved', 'rejected'
  final DateTime createdAt;

  // İlişkili kullanıcı bilgisi
  final Map<String, dynamic>? user;

  Participant({
    required this.id,
    required this.activityId,
    required this.userId,
    required this.status,
    required this.createdAt,
    this.user,
  });

  factory Participant.fromJson(Map<String, dynamic> json) {
    return Participant(
      id: json['id'] as String,
      activityId: json['activity_id'] as String,
      userId: json['user_id'] as String,
      status: json['status'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      user: json['user'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'activity_id': activityId,
      'user_id': userId,
      'status': status,
      'created_at': createdAt.toIso8601String(),
    };
  }

  Participant copyWith({
    String? id,
    String? activityId,
    String? userId,
    String? status,
    DateTime? createdAt,
    Map<String, dynamic>? user,
  }) {
    return Participant(
      id: id ?? this.id,
      activityId: activityId ?? this.activityId,
      userId: userId ?? this.userId,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      user: user ?? this.user,
    );
  }

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';
}
