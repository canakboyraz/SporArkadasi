class Message {
  final String id;
  final String activityId;
  final String senderId;
  final String content;
  final String type; // 'text', 'image', 'system'
  final DateTime createdAt;

  // İlişkili kullanıcı bilgisi
  final Map<String, dynamic>? sender;

  Message({
    required this.id,
    required this.activityId,
    required this.senderId,
    required this.content,
    required this.type,
    required this.createdAt,
    this.sender,
  });

  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      id: json['id'] as String,
      activityId: json['activity_id'] as String,
      senderId: json['sender_id'] as String,
      content: json['content'] as String,
      type: json['type'] as String? ?? 'text',
      createdAt: DateTime.parse(json['created_at'] as String),
      sender: json['sender'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'activity_id': activityId,
      'sender_id': senderId,
      'content': content,
      'type': type,
      'created_at': createdAt.toIso8601String(),
    };
  }

  Message copyWith({
    String? id,
    String? activityId,
    String? senderId,
    String? content,
    String? type,
    DateTime? createdAt,
    Map<String, dynamic>? sender,
  }) {
    return Message(
      id: id ?? this.id,
      activityId: activityId ?? this.activityId,
      senderId: senderId ?? this.senderId,
      content: content ?? this.content,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
      sender: sender ?? this.sender,
    );
  }

  bool get isText => type == 'text';
  bool get isImage => type == 'image';
  bool get isSystem => type == 'system';
}
