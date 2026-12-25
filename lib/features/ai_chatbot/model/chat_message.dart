import 'package:cloud_firestore/cloud_firestore.dart';

/// Role of a chat message sender.
enum MessageRole {
  user('user'),
  assistant('assistant');

  final String value;
  const MessageRole(this.value);

  static MessageRole fromString(String raw) {
    return MessageRole.values.firstWhere(
      (r) => r.value == raw.toLowerCase(),
      orElse: () => MessageRole.user,
    );
  }
}

/// Status of a user message during sending.
enum MessageStatus {
  sending('sending'),
  sent('sent'),
  error('error');

  final String value;
  const MessageStatus(this.value);

  static MessageStatus fromString(String raw) {
    return MessageStatus.values.firstWhere(
      (s) => s.value == raw.toLowerCase(),
      orElse: () => MessageStatus.sent,
    );
  }
}

/// Data model representing a single chat message.
class ChatMessage {
  final String id;
  final String conversationId;
  final MessageRole role;
  final String content;
  final DateTime timestamp;
  final MessageStatus? status; // Only for user messages

  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.role,
    required this.content,
    required this.timestamp,
    this.status,
  });

  /// Creates a new user message with sending status.
  factory ChatMessage.user({
    required String id,
    required String conversationId,
    required String content,
    DateTime? timestamp,
  }) {
    return ChatMessage(
      id: id,
      conversationId: conversationId,
      role: MessageRole.user,
      content: content,
      timestamp: timestamp ?? DateTime.now(),
      status: MessageStatus.sending,
    );
  }

  /// Creates a new assistant message.
  factory ChatMessage.assistant({
    required String id,
    required String conversationId,
    required String content,
    DateTime? timestamp,
  }) {
    return ChatMessage(
      id: id,
      conversationId: conversationId,
      role: MessageRole.assistant,
      content: content,
      timestamp: timestamp ?? DateTime.now(),
    );
  }

  /// Serializes to Firestore-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'conversationId': conversationId,
      'role': role.value,
      'content': content,
      'timestamp': Timestamp.fromDate(timestamp),
      if (status != null) 'status': status!.value,
    };
  }

  /// Deserializes from Firestore document or map.
  factory ChatMessage.fromMap(Map<String, dynamic> map, {String? documentId}) {
    return ChatMessage(
      id: (map['id'] as String?) ?? documentId ?? '',
      conversationId: (map['conversationId'] as String?) ?? '',
      role: MessageRole.fromString((map['role'] as String?) ?? 'user'),
      content: (map['content'] as String?) ?? '',
      timestamp: _parseDate(map['timestamp']),
      status: map['status'] != null
          ? MessageStatus.fromString(map['status'] as String)
          : null,
    );
  }

  /// Returns a copy with updated fields.
  ChatMessage copyWith({
    String? id,
    String? conversationId,
    MessageRole? role,
    String? content,
    DateTime? timestamp,
    MessageStatus? status,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      role: role ?? this.role,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      status: status ?? this.status,
    );
  }

  static DateTime _parseDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    return DateTime.now();
  }
}

/// Model representing a conversation metadata.
class Conversation {
  final String id;
  final String userId;
  final String title;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int messageCount;

  const Conversation({
    required this.id,
    required this.userId,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    required this.messageCount,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'messageCount': messageCount,
    };
  }

  factory Conversation.fromMap(Map<String, dynamic> map, {String? documentId}) {
    return Conversation(
      id: (map['id'] as String?) ?? documentId ?? '',
      userId: (map['userId'] as String?) ?? '',
      title: (map['title'] as String?) ?? 'New Chat',
      createdAt: _parseDate(map['createdAt']),
      updatedAt: _parseDate(map['updatedAt']),
      messageCount: (map['messageCount'] as num?)?.toInt() ?? 0,
    );
  }

  static DateTime _parseDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    return DateTime.now();
  }
}
