import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:automate/models/chat_message.dart';

/// Exception thrown when chat operations fail.
class ChatException implements Exception {
  final String message;
  final bool requiresAuth;

  const ChatException(this.message, {this.requiresAuth = false});

  @override
  String toString() => message;
}

/// Repository contract for chat operations.
abstract class ChatRepository {
  String? get currentUserId;

  /// Sends a user message and gets AI response.
  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String content,
  });

  /// Creates a new conversation.
  Future<Conversation> createConversation({String? initialTitle});

  /// Gets or creates the user's active conversation.
  Future<Conversation> getOrCreateActiveConversation();

  /// Watches messages for a conversation in real-time.
  Stream<List<ChatMessage>> watchMessages(String conversationId);

  /// Gets messages for a conversation (one-time fetch).
  Future<List<ChatMessage>> getMessages(String conversationId);

  /// Updates message status (e.g., sending -> sent/error).
  Future<void> updateMessageStatus(
    String conversationId,
    String messageId,
    MessageStatus status,
  );

  /// Deletes a conversation and all its messages.
  Future<void> deleteConversation(String conversationId);

  /// Updates conversation title.
  Future<void> updateConversationTitle(String conversationId, String title);
}

/// Firebase implementation of [ChatRepository].
class FirebaseChatRepository implements ChatRepository {
  final FirebaseFirestore? _firestoreOverride;
  final String? _authUserIdOverride;

  FirebaseChatRepository({
    FirebaseFirestore? firestore,
    String? authUserId,
  })  : _firestoreOverride = firestore,
        _authUserIdOverride = authUserId;

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  @override
  String? get currentUserId => _authUserIdOverride;

  @override
  Future<Conversation> createConversation({String? initialTitle}) async {
    final userId = currentUserId;
    if (userId == null) {
      throw const ChatException('User not authenticated', requiresAuth: true);
    }

    try {
      final now = DateTime.now();
      final conversationRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('conversations')
          .doc();

      final conversation = Conversation(
        id: conversationRef.id,
        userId: userId,
        title: initialTitle ?? 'New Chat',
        createdAt: now,
        updatedAt: now,
        messageCount: 0,
      );

      await conversationRef.set(conversation.toMap());
      return conversation;
    } on FirebaseException catch (e) {
      throw ChatException(
        e.message ?? 'Failed to create conversation.',
      );
    }
  }

  @override
  Future<Conversation> getOrCreateActiveConversation() async {
    final userId = currentUserId;
    if (userId == null) {
      throw const ChatException('User not authenticated', requiresAuth: true);
    }

    try {
      // Try to get the most recent conversation
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('conversations')
          .orderBy('updatedAt', descending: true)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return Conversation.fromMap(
          snapshot.docs.first.data(),
          documentId: snapshot.docs.first.id,
        );
      }

      // Create new if none exists
      return await createConversation();
    } on FirebaseException catch (e) {
      throw ChatException(
        e.message ?? 'Failed to get conversation.',
      );
    }
  }

  @override
  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String content,
  }) async {
    final userId = currentUserId;
    if (userId == null) {
      throw const ChatException('User not authenticated', requiresAuth: true);
    }

    try {
      final now = DateTime.now();
      final conversationRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('conversations')
          .doc(conversationId);
      final messagesRef = conversationRef.collection('messages');

      // Create user message
      final userMessage = ChatMessage.user(
        id: messagesRef.doc().id,
        conversationId: conversationId,
        content: content,
        timestamp: now,
      );

      // Save user message
      await messagesRef.doc(userMessage.id).set(userMessage.toMap());

      // Update conversation metadata
      await conversationRef.update({
        'updatedAt': Timestamp.fromDate(now),
        'messageCount': FieldValue.increment(1),
        'title': _generateTitleFromMessage(content),
      });

      // Simulate AI response (in production, this would call an AI API)
      final aiResponse = await _getAIResponse(content);

      final assistantMessage = ChatMessage.assistant(
        id: messagesRef.doc().id,
        conversationId: conversationId,
        content: aiResponse,
        timestamp: DateTime.now(),
      );

      await messagesRef.doc(assistantMessage.id).set(assistantMessage.toMap());

      // Update conversation again for assistant message
      await conversationRef.update({
        'updatedAt': Timestamp.fromDate(DateTime.now()),
        'messageCount': FieldValue.increment(1),
      });

      return assistantMessage;
    } on FirebaseException catch (e) {
      throw ChatException(
        e.message ?? 'Failed to send message.',
      );
    }
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String conversationId) {
    final userId = currentUserId;
    if (userId == null) {
      return Stream.value(const []);
    }

    return _firestore
        .collection('users')
        .doc(userId)
        .collection('conversations')
        .doc(conversationId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ChatMessage.fromMap(doc.data(), documentId: doc.id))
            .toList());
  }

  @override
  Future<List<ChatMessage>> getMessages(String conversationId) async {
    final userId = currentUserId;
    if (userId == null) {
      throw const ChatException('User not authenticated', requiresAuth: true);
    }

    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .orderBy('timestamp', descending: false)
          .get();

      return snapshot.docs
          .map((doc) => ChatMessage.fromMap(doc.data(), documentId: doc.id))
          .toList();
    } on FirebaseException catch (e) {
      throw ChatException(
        e.message ?? 'Failed to load messages.',
      );
    }
  }

  @override
  Future<void> updateMessageStatus(
    String conversationId,
    String messageId,
    MessageStatus status,
  ) async {
    final userId = currentUserId;
    if (userId == null) {
      throw const ChatException('User not authenticated', requiresAuth: true);
    }

    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .doc(messageId)
          .update({'status': status.value});
    } on FirebaseException catch (e) {
      throw ChatException(
        e.message ?? 'Failed to update message status.',
      );
    }
  }

  @override
  Future<void> deleteConversation(String conversationId) async {
    final userId = currentUserId;
    if (userId == null) {
      throw const ChatException('User not authenticated', requiresAuth: true);
    }

    try {
      // Delete all messages first
      final messagesSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .get();

      final batch = _firestore.batch();
      for (final doc in messagesSnapshot.docs) {
        batch.delete(doc.reference);
      }

      // Delete conversation
      batch.delete(_firestore
          .collection('users')
          .doc(userId)
          .collection('conversations')
          .doc(conversationId));

      await batch.commit();
    } on FirebaseException catch (e) {
      throw ChatException(
        e.message ?? 'Failed to delete conversation.',
      );
    }
  }

  @override
  Future<void> updateConversationTitle(
    String conversationId,
    String title,
  ) async {
    final userId = currentUserId;
    if (userId == null) {
      throw const ChatException('User not authenticated', requiresAuth: true);
    }

    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('conversations')
          .doc(conversationId)
          .update({'title': title});
    } on FirebaseException catch (e) {
      throw ChatException(
        e.message ?? 'Failed to update conversation title.',
      );
    }
  }

  /// Simulates AI response. In production, replace with actual AI API call.
  Future<String> _getAIResponse(String userMessage) async {
    // Simulate network delay
    await Future.delayed(const Duration(milliseconds: 800));

    final lowerMessage = userMessage.toLowerCase();

    // AutoMate-specific responses
    if (lowerMessage.contains('rent') || lowerMessage.contains('car') ||
        lowerMessage.contains('vehicle') || lowerMessage.contains('book')) {
      return 'I can help you find and book the perfect rental car! '
          'Tell me your dates, location, and any preferences (like SUV, sedan, budget), '
          'and I\'ll search our verified fleet for you.';
    }

    if (lowerMessage.contains('service') || lowerMessage.contains('workshop') ||
        lowerMessage.contains('repair') || lowerMessage.contains('maintenance')) {
      return 'Our network has 150+ trusted workshops across Nepal. '
          'What service do you need? Oil change, brake service, tire rotation, or something else? '
          'I can find workshops near you with available packages.';
    }

    if (lowerMessage.contains('hello') || lowerMessage.contains('hi') ||
        lowerMessage.contains('hey') || lowerMessage.contains('namaste')) {
      return 'Namaste! 👋 I\'m your AutoMate assistant. I can help you:\n'
          '• Find and book rental cars\n'
          '• Locate trusted workshops for car service\n'
          '• Answer questions about your bookings\n'
          '• Guide you through the app\n\n'
          'What would you like to do today?';
    }

    if (lowerMessage.contains('booking') || lowerMessage.contains('reservation') ||
        lowerMessage.contains('my bookings')) {
      return 'You can view all your active and past bookings in the "My Bookings" section. '
          'Would you like me to help you with a new booking instead?';
    }

    if (lowerMessage.contains('price') || lowerMessage.contains('cost') ||
        lowerMessage.contains('budget') || lowerMessage.contains('expensive') ||
        lowerMessage.contains('cheap')) {
      return 'Our rental prices start from around NPR 1,500/day for economy cars '
          'and go up to NPR 8,000+/day for premium vehicles. '
          'Service packages vary by workshop. What\'s your budget range?';
    }

    if (lowerMessage.contains('location') || lowerMessage.contains('where') ||
        lowerMessage.contains('kathmandu') || lowerMessage.contains('pokhara') ||
        lowerMessage.contains('nepal')) {
      return 'We have vehicles and workshops across major cities in Nepal including '
          'Kathmandu, Pokhara, Bhaktapur, Lalitpur, and more. '
          'Which city are you interested in?';
    }

    if (lowerMessage.contains('thank') || lowerMessage.contains('thanks')) {
      return 'You\'re welcome! 😊 Is there anything else I can help you with today?';
    }

    if (lowerMessage.contains('bye') || lowerMessage.contains('goodbye') ||
        lowerMessage.contains('see you')) {
      return 'Goodbye! Safe travels with AutoMate. 🚗 Come back anytime you need a ride or service!';
    }

    // Default helpful response
    return 'I\'m here to help with car rentals and automotive services in Nepal. '
        'You can ask me about:\n'
        '• Booking a rental car\n'
        '• Finding a workshop for service\n'
        '• Your existing bookings\n'
        '• Pricing and availability\n\n'
        'What would you like to know?';
  }

  String _generateTitleFromMessage(String message) {
    final words = message.trim().split(RegExp(r'\s+'));
    if (words.length <= 5) return message;
    return '${words.take(5).join(' ')}...';
  }
}

/// Fake repository for testing.
class FakeChatRepository implements ChatRepository {
  final Map<String, Conversation> _conversations = {};
  final Map<String, List<ChatMessage>> _messages = {};
  String? _currentUserId;

  FakeChatRepository({
    String? currentUserId,
    List<Conversation>? conversations,
    Map<String, List<ChatMessage>>? messages,
  }) {
    _currentUserId = currentUserId;
    if (conversations != null) {
      for (final c in conversations) {
        _conversations[c.id] = c;
      }
    }
    if (messages != null) {
      _messages.addAll(messages);
    }
  }

  @override
  String? get currentUserId => _currentUserId;

  @override
  Future<Conversation> createConversation({String? initialTitle}) async {
    final userId = currentUserId;
    if (userId == null) {
      throw const ChatException('User not authenticated', requiresAuth: true);
    }

    final id = 'conv_${DateTime.now().millisecondsSinceEpoch}';
    final now = DateTime.now();
    final conversation = Conversation(
      id: id,
      userId: userId,
      title: initialTitle ?? 'New Chat',
      createdAt: now,
      updatedAt: now,
      messageCount: 0,
    );
    _conversations[id] = conversation;
    _messages[id] = [];
    return conversation;
  }

  @override
  Future<Conversation> getOrCreateActiveConversation() async {
    final conversations = _conversations.values.toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    if (conversations.isNotEmpty) {
      return conversations.first;
    }
    return createConversation();
  }

  @override
  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String content,
  }) async {
    final userId = currentUserId;
    if (userId == null) {
      throw const ChatException('User not authenticated', requiresAuth: true);
    }

    final now = DateTime.now();
    final userMessage = ChatMessage.user(
      id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
      conversationId: conversationId,
      content: content,
      timestamp: now,
    );

    _messages[conversationId]?.add(userMessage);

    // Update conversation
    final conv = _conversations[conversationId];
    if (conv != null) {
      _conversations[conversationId] = conv.copyWith(
        updatedAt: now,
        messageCount: conv.messageCount + 1,
        title: _generateTitleFromMessage(content),
      );
    }

    // Simulate AI response
    await Future.delayed(const Duration(milliseconds: 100));
    final aiResponse = _getAIResponse(content);
    final assistantMessage = ChatMessage.assistant(
      id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
      conversationId: conversationId,
      content: aiResponse,
      timestamp: DateTime.now(),
    );

    _messages[conversationId]?.add(assistantMessage);

    if (conv != null) {
      _conversations[conversationId] = conv.copyWith(
        updatedAt: DateTime.now(),
        messageCount: conv.messageCount + 2,
      );
    }

    return assistantMessage;
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String conversationId) {
    final messages = _messages[conversationId] ?? [];
    return Stream.value(List.from(messages));
  }

  @override
  Future<List<ChatMessage>> getMessages(String conversationId) async {
    return List.from(_messages[conversationId] ?? []);
  }

  @override
  Future<void> updateMessageStatus(
    String conversationId,
    String messageId,
    MessageStatus status,
  ) async {
    final messages = _messages[conversationId];
    if (messages != null) {
      final index = messages.indexWhere((m) => m.id == messageId);
      if (index != -1) {
        _messages[conversationId]![index] = messages[index].copyWith(status: status);
      }
    }
  }

  @override
  Future<void> deleteConversation(String conversationId) async {
    _conversations.remove(conversationId);
    _messages.remove(conversationId);
  }

  @override
  Future<void> updateConversationTitle(String conversationId, String title) async {
    final conv = _conversations[conversationId];
    if (conv != null) {
      _conversations[conversationId] = conv.copyWith(title: title);
    }
  }

  String _getAIResponse(String userMessage) {
    final lowerMessage = userMessage.toLowerCase();

    if (lowerMessage.contains('rent') || lowerMessage.contains('car') ||
        lowerMessage.contains('vehicle') || lowerMessage.contains('book')) {
      return 'I can help you find and book the perfect rental car! '
          'Tell me your dates, location, and any preferences, and I\'ll search our verified fleet.';
    }

    if (lowerMessage.contains('service') || lowerMessage.contains('workshop') ||
        lowerMessage.contains('repair') || lowerMessage.contains('maintenance')) {
      return 'Our network has 150+ trusted workshops across Nepal. '
          'What service do you need? I can find workshops near you with available packages.';
    }

    if (lowerMessage.contains('hello') || lowerMessage.contains('hi') ||
        lowerMessage.contains('hey') || lowerMessage.contains('namaste')) {
      return 'Namaste! 👋 I\'m your AutoMate assistant. I can help you:\n'
          '• Find and book rental cars\n'
          '• Locate trusted workshops for car service\n'
          '• Answer questions about your bookings\n'
          '• Guide you through the app\n\n'
          'What would you like to do today?';
    }

    return 'I\'m here to help with car rentals and automotive services in Nepal. '
        'You can ask me about booking a car, finding a workshop, or your existing bookings. '
        'What would you like to know?';
  }

  String _generateTitleFromMessage(String message) {
    final words = message.trim().split(RegExp(r'\s+'));
    if (words.length <= 5) return message;
    return '${words.take(5).join(' ')}...';
  }
}

/// Extension for copyWith on Conversation
extension ConversationCopyWith on Conversation {
  Conversation copyWith({
    String? id,
    String? userId,
    String? title,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? messageCount,
  }) {
    return Conversation(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      messageCount: messageCount ?? this.messageCount,
    );
  }
}