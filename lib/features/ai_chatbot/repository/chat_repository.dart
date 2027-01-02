import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter/foundation.dart';
import 'package:automate/features/ai_chatbot/model/chat_message.dart';
import 'package:automate/features/ai_chatbot/repository/knowledge_repository.dart';

/// Exception thrown when chat operations fail.
class ChatException implements Exception {
  final String message;
  final bool requiresAuth;

  const ChatException(this.message, {this.requiresAuth = false});

  @override
  String toString() => message;
}

/// Result object for cursor-based pagination of messages.
class PaginatedMessagesResult {
  final List<ChatMessage> messages;
  final Object? lastDocument;
  final bool hasMore;

  const PaginatedMessagesResult({
    required this.messages,
    this.lastDocument,
    required this.hasMore,
  });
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

  /// Gets a paginated page of messages (latest 50 first, cursor-based).
  Future<PaginatedMessagesResult> getMessagesPage({
    required String conversationId,
    int limit = 50,
    Object? startAfter,
  });

  /// Updates message status (e.g., sending -> sent/error).
  Future<void> updateMessageStatus(
    String conversationId,
    String messageId,
    MessageStatus status,
  );

  /// Deletes a conversation and all its messages.
  Future<void> deleteConversation(String conversationId);

  /// Permanently deletes all chat history and conversations for the authenticated user.
  Future<void> clearAllChatHistory();

  /// Updates conversation title.
  Future<void> updateConversationTitle(String conversationId, String title);
}

/// Result of RAG prompt construction for Gemini generation and testing.
class RagPrompt {
  final String systemInstruction;
  final List<Content> contents;
  final List<String> includedChunkLabels;
  final int historyMessageCount;

  const RagPrompt({
    required this.systemInstruction,
    required this.contents,
    required this.includedChunkLabels,
    required this.historyMessageCount,
  });
}

/// Firebase implementation of [ChatRepository].
class FirebaseChatRepository implements ChatRepository {
  static const double defaultSimilarityThreshold = 0.2;
  static const int defaultMaxContextChars = 8000;

  final FirebaseFirestore? _firestoreOverride;
  final String? _authUserIdOverride;
  final KnowledgeRepository? _knowledgeRepositoryOverride;
  final double similarityThreshold;
  final int maxContextChars;
  final bool enablePromptLogging;

  FirebaseChatRepository({
    FirebaseFirestore? firestore,
    String? authUserId,
    KnowledgeRepository? knowledgeRepository,
    this.similarityThreshold = defaultSimilarityThreshold,
    this.maxContextChars = defaultMaxContextChars,
    bool? enablePromptLogging,
  })  : _firestoreOverride = firestore,
        _authUserIdOverride = authUserId,
        _knowledgeRepositoryOverride = knowledgeRepository,
        enablePromptLogging = enablePromptLogging ?? kDebugMode;

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  @override
  String? get currentUserId =>
      _authUserIdOverride ?? FirebaseAuth.instance.currentUser?.uid;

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
      throw ChatException(e.message ?? 'Failed to create conversation.');
    }
  }

  @override
  Future<Conversation> getOrCreateActiveConversation() async {
    final userId = currentUserId;
    if (userId == null) {
      throw const ChatException('User not authenticated', requiresAuth: true);
    }

    try {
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

      return await createConversation();
    } on FirebaseException catch (e) {
      throw ChatException(e.message ?? 'Failed to get conversation.');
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

      final userMessage = ChatMessage.user(
        id: messagesRef.doc().id,
        conversationId: conversationId,
        content: content,
        timestamp: now,
      );

      await messagesRef.doc(userMessage.id).set(userMessage.toMap());

      await conversationRef.update({
        'updatedAt': Timestamp.fromDate(now),
        'messageCount': FieldValue.increment(1),
        'title': _generateTitleFromMessage(content),
      });

      final aiResponse = await _getAIResponse(
        conversationId,
        content,
        excludeMessageId: userMessage.id,
      );

      final assistantMessage = ChatMessage.assistant(
        id: messagesRef.doc().id,
        conversationId: conversationId,
        content: aiResponse,
        timestamp: DateTime.now(),
      );

      await messagesRef.doc(assistantMessage.id).set(assistantMessage.toMap());

      await conversationRef.update({
        'updatedAt': Timestamp.fromDate(DateTime.now()),
        'messageCount': FieldValue.increment(1),
      });

      return assistantMessage;
    } on FirebaseException catch (e) {
      throw ChatException(e.message ?? 'Failed to send message.');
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
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ChatMessage.fromMap(doc.data(), documentId: doc.id))
              .toList(),
        );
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
      throw ChatException(e.message ?? 'Failed to load messages.');
    }
  }

  @override
  Future<PaginatedMessagesResult> getMessagesPage({
    required String conversationId,
    int limit = 50,
    Object? startAfter,
  }) async {
    final userId = currentUserId;
    if (userId == null) {
      throw const ChatException('User not authenticated', requiresAuth: true);
    }

    try {
      Query<Map<String, dynamic>> query = _firestore
          .collection('users')
          .doc(userId)
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .orderBy('timestamp', descending: true)
          .limit(limit);

      if (startAfter != null && startAfter is DocumentSnapshot) {
        query = query.startAfterDocument(startAfter);
      }

      final snapshot = await query.get();
      final messages = snapshot.docs
          .map((doc) => ChatMessage.fromMap(doc.data(), documentId: doc.id))
          .toList()
          .reversed
          .toList();

      final lastDoc = snapshot.docs.isNotEmpty ? snapshot.docs.last : null;
      final hasMore = snapshot.docs.length == limit;

      return PaginatedMessagesResult(
        messages: messages,
        lastDocument: lastDoc,
        hasMore: hasMore,
      );
    } on FirebaseException catch (e) {
      throw ChatException(e.message ?? 'Failed to load messages page.');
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
      throw ChatException(e.message ?? 'Failed to update message status.');
    }
  }

  @override
  Future<void> deleteConversation(String conversationId) async {
    final userId = currentUserId;
    if (userId == null) {
      throw const ChatException('User not authenticated', requiresAuth: true);
    }

    try {
      final conversationRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('conversations')
          .doc(conversationId);

      final messagesSnapshot = await conversationRef.collection('messages').get();

      WriteBatch batch = _firestore.batch();
      int opCount = 0;

      for (final doc in messagesSnapshot.docs) {
        batch.delete(doc.reference);
        opCount++;
        if (opCount >= 400) {
          await batch.commit();
          batch = _firestore.batch();
          opCount = 0;
        }
      }

      batch.delete(conversationRef);
      opCount++;

      if (opCount > 0) {
        await batch.commit();
      }
    } on FirebaseException catch (e) {
      throw ChatException(e.message ?? 'Failed to delete conversation.');
    }
  }

  @override
  Future<void> clearAllChatHistory() async {
    final userId = currentUserId;
    if (userId == null) {
      throw const ChatException('User not authenticated', requiresAuth: true);
    }

    try {
      final conversationsSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('conversations')
          .get();

      WriteBatch batch = _firestore.batch();
      int opCount = 0;

      for (final convDoc in conversationsSnapshot.docs) {
        final messagesSnapshot = await convDoc.reference
            .collection('messages')
            .get();
        for (final msgDoc in messagesSnapshot.docs) {
          batch.delete(msgDoc.reference);
          opCount++;
          if (opCount >= 400) {
            await batch.commit();
            batch = _firestore.batch();
            opCount = 0;
          }
        }
        batch.delete(convDoc.reference);
        opCount++;
        if (opCount >= 400) {
          await batch.commit();
          batch = _firestore.batch();
          opCount = 0;
        }
      }
      if (opCount > 0) {
        await batch.commit();
      }
    } on FirebaseException catch (e) {
      throw ChatException(e.message ?? 'Failed to clear chat history.');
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
      throw ChatException(e.message ?? 'Failed to update conversation title.');
    }
  }

  static const String unrelatedQuestionFallback =
      'I am AutoMate AI, an assistant for car rentals and automotive services in Nepal. '
      'I cannot answer non-vehicle or unrelated questions. How can I help you with your vehicle needs today?';

  static String lowSimilarityFallback(String userMessage) =>
      'I\'m sorry, but the uploaded documents do not cover your question about "$userMessage". '
      'Please ask a question related to your uploaded documents, vehicle rentals, or automotive services.';

  Future<String> _getAIResponse(
    String conversationId,
    String userMessage, {
    String? excludeMessageId,
    double? minSimilarity,
  }) async {
    if (isUnrelatedQuestion(userMessage)) {
      return unrelatedQuestionFallback;
    }

    final threshold = minSimilarity ?? similarityThreshold;
    const apiKey = String.fromEnvironment('GEMINI_API_KEY');
    if (apiKey.isNotEmpty) {
      try {
        final knowledgeRepo = _knowledgeRepositoryOverride ??
            KnowledgeRepository(
              firestore: _firestore,
              authUserId: currentUserId,
            );

        // 1. Retrieve top 4 relevant chunks with document name and page number metadata
        final scoredChunks = await knowledgeRepo.retrieveRelevantChunks(
          userMessage,
          topK: 4,
          minSimilarity: threshold,
        );

        // 2. Similarity threshold & grounding fallback
        if (scoredChunks.isEmpty) {
          return lowSimilarityFallback(userMessage);
        }

        // 3. Fetch last 5 prior conversation messages for multi-turn context
        List<ChatMessage> lastMessages = [];
        try {
          final userId = currentUserId;
          if (userId != null) {
            final messagesSnapshot = await _firestore
                .collection('users')
                .doc(userId)
                .collection('conversations')
                .doc(conversationId)
                .collection('messages')
                .orderBy('timestamp', descending: true)
                .limit(6)
                .get();
            lastMessages = messagesSnapshot.docs
                .map((doc) => ChatMessage.fromMap(doc.data(), documentId: doc.id))
                .where((msg) => msg.id != excludeMessageId)
                .take(5)
                .toList()
                .reversed
                .toList();
          }
        } catch (e) {
          // Ignore history fetch error
        }

        // 4. Construct prompt with system instructions, retrieved chunks with doc name & page,
        // last 5 conversation messages, current question, and context-limit pruning.
        final ragPrompt = buildRagPrompt(
          userMessage: userMessage,
          scoredChunks: scoredChunks,
          historyMessages: lastMessages,
          maxContextChars: maxContextChars,
        );

        if (enablePromptLogging) {
          debugPrint(
            '[AutoMate RAG Dev Log] Prompt constructed | '
            'Chunks: ${ragPrompt.includedChunkLabels.length} | '
            'History: ${ragPrompt.historyMessageCount}\n'
            '--- SYSTEM INSTRUCTION ---\n${ragPrompt.systemInstruction}\n'
            '--- CURRENT QUESTION ---\n$userMessage',
          );
        }

        final model = GenerativeModel(
          model: 'gemini-3.5-flash-lite',
          apiKey: apiKey,
          systemInstruction: Content.text(ragPrompt.systemInstruction),
        );

        final response = await model.generateContent(ragPrompt.contents);
        if (response.text != null && response.text!.trim().isNotEmpty) {
          return response.text!.trim();
        }
      } catch (e) {
        // Fall back to rule-based response if API call fails
      }
    }

    await Future.delayed(const Duration(milliseconds: 800));

    final lowerMessage = userMessage.toLowerCase();

    if (lowerMessage.contains('rent') ||
        lowerMessage.contains('car') ||
        lowerMessage.contains('vehicle') ||
        lowerMessage.contains('book')) {
      return 'I can help you find and book the perfect rental car! '
          'Tell me your dates, location, and any preferences (like SUV, sedan, budget), '
          'and I\'ll search our verified fleet for you.';
    }

    if (lowerMessage.contains('service') ||
        lowerMessage.contains('workshop') ||
        lowerMessage.contains('repair') ||
        lowerMessage.contains('maintenance')) {
      return 'Our network has 150+ trusted workshops across Nepal. '
          'What service do you need? Oil change, brake service, tire rotation, or something else? '
          'I can find workshops near you with available packages.';
    }

    if (lowerMessage.contains('hello') ||
        lowerMessage.contains('hi') ||
        lowerMessage.contains('hey') ||
        lowerMessage.contains('namaste')) {
      return 'Namaste! 👋 I\'m your AutoMate assistant. I can help you:\n'
          '• Find and book rental cars\n'
          '• Locate trusted workshops for car service\n'
          '• Answer questions about your bookings\n'
          '• Guide you through the app\n\n'
          'What would you like to do today?';
    }

    if (lowerMessage.contains('booking') ||
        lowerMessage.contains('reservation') ||
        lowerMessage.contains('my bookings')) {
      return 'You can view all your active and past bookings in the "My Bookings" section. '
          'Would you like me to help you with a new booking instead?';
    }

    if (lowerMessage.contains('price') ||
        lowerMessage.contains('cost') ||
        lowerMessage.contains('budget') ||
        lowerMessage.contains('expensive') ||
        lowerMessage.contains('cheap')) {
      return 'Our rental prices start from around NPR 1,500/day for economy cars '
          'and go up to NPR 8,000+/day for premium vehicles. '
          'Service packages vary by workshop. What\'s your budget range?';
    }

    if (lowerMessage.contains('location') ||
        lowerMessage.contains('where') ||
        lowerMessage.contains('kathmandu') ||
        lowerMessage.contains('pokhara') ||
        lowerMessage.contains('nepal')) {
      return 'We have vehicles and workshops across major cities in Nepal including '
          'Kathmandu, Pokhara, Bhaktapur, Lalitpur, and more. '
          'Which city are you interested in?';
    }

    if (lowerMessage.contains('thank') || lowerMessage.contains('thanks')) {
      return 'You\'re welcome! 😊 Is there anything else I can help you with today?';
    }

    if (lowerMessage.contains('bye') ||
        lowerMessage.contains('goodbye') ||
        lowerMessage.contains('see you')) {
      return 'Goodbye! Safe travels with AutoMate. 🚗 Come back anytime you need a ride or service!';
    }

    return 'I\'m here to help with car rentals and automotive services in Nepal. '
        'You can ask me about:\n'
        '• Booking a rental car\n'
        '• Finding a workshop for service\n'
        '• Your existing bookings\n'
        '• Pricing and availability\n\n'
        'What would you like to know?';
  }

  /// Builds a grounded RAG prompt including system instructions, labelled chunks,
  /// up to the last 5 conversation messages, and the current question.
  /// Prunes lowest-ranked chunks first if the total prompt exceeds [maxContextChars].
  RagPrompt buildRagPrompt({
    required String userMessage,
    required List<ScoredChunk> scoredChunks,
    List<ChatMessage> historyMessages = const [],
    int maxContextChars = defaultMaxContextChars,
  }) {
    const baseSystemInstruction =
        'You are AutoMate AI, an expert assistant for a peer-to-peer vehicle rental and automotive servicing platform in Nepal. '
        'You must ground your answers strictly in the provided document context below. '
        'Always cite the source document name and page number for any information used. '
        'Never fabricate document content, source document names, or page numbers. '
        'If the retrieved documents do not contain the answer, state clearly that the uploaded documents do not cover the question. '
        'If the question is unrelated to vehicles, rentals, or automotive services, politely decline and redirect to vehicle topics.';

    final recentHistory = historyMessages.length > 5
        ? historyMessages.sublist(historyMessages.length - 5)
        : List<ChatMessage>.from(historyMessages);

    final historyCharCount = recentHistory.fold<int>(
      0,
      (acc, msg) => acc + msg.content.length + 12,
    );

    final List<ScoredChunk> rankedChunks = List<ScoredChunk>.from(scoredChunks)
      ..sort((a, b) => b.similarity.compareTo(a.similarity));

    final List<String> chunkStrings = rankedChunks
        .map((c) => '[Document: ${c.documentName}, Page: ${c.pageNumber}] ${c.text}')
        .toList();

    const contextHeader = '\n\nRetrieved Document Context:\n';
    const contextFooter =
        '\n\nInstructions: Answer the user\'s question using only the above context. '
        'Cite the document name and page number for each fact used. '
        'Never fabricate document content, sources, or page numbers.';

    // Prune lowest-ranked chunks first if prompt exceeds context limit.
    while (chunkStrings.isNotEmpty) {
      final testContext = chunkStrings.map((c) => '- $c').join('\n');
      final totalLength = baseSystemInstruction.length +
          contextHeader.length +
          testContext.length +
          contextFooter.length +
          historyCharCount +
          userMessage.length +
          20;
      if (totalLength <= maxContextChars) {
        break;
      }
      chunkStrings.removeLast();
    }

    String systemInstruction = baseSystemInstruction;
    if (chunkStrings.isNotEmpty) {
      systemInstruction +=
          '$contextHeader${chunkStrings.map((c) => '- $c').join('\n')}$contextFooter';
    }

    final List<Content> contents = [];
    for (final msg in recentHistory) {
      if (msg.role == MessageRole.user) {
        contents.add(Content.text('User: ${msg.content}'));
      } else if (msg.role == MessageRole.assistant) {
        contents.add(Content.model([TextPart(msg.content)]));
      }
    }
    contents.add(Content.text('Current Question: $userMessage'));

    return RagPrompt(
      systemInstruction: systemInstruction,
      contents: contents,
      includedChunkLabels: chunkStrings,
      historyMessageCount: recentHistory.length,
    );
  }

  String _generateTitleFromMessage(String message) {
    final words = message.trim().split(RegExp(r'\s+'));
    if (words.length <= 5) return message;
    return '${words.take(5).join(' ')}...';
  }

  bool isUnrelatedQuestion(String message) {
    final lower = message.toLowerCase();
    const unrelatedKeywords = [
      'recipe',
      'cooking',
      'bake',
      'cake',
      'calculus',
      'algebra',
      'president',
      'movie',
      'football score',
      'world cup',
      'weather in paris',
      'python code',
      'javascript',
      'quantum physics',
      'poem',
      'horoscope',
      'stock market',
    ];
    for (final keyword in unrelatedKeywords) {
      if (lower.contains(keyword)) return true;
    }
    return false;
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

    _messages[conversationId] ??= [];
    _messages[conversationId]!.add(userMessage);

    final conv = _conversations[conversationId];
    if (conv != null) {
      _conversations[conversationId] = conv.copyWith(
        updatedAt: now,
        messageCount: conv.messageCount + 1,
        title: _generateTitleFromMessage(content),
      );
    }

    await Future.delayed(const Duration(milliseconds: 100));
    final aiResponse = _getAIResponse(content);
    final assistantMessage = ChatMessage.assistant(
      id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
      conversationId: conversationId,
      content: aiResponse,
      timestamp: DateTime.now(),
    );

    _messages[conversationId]!.add(assistantMessage);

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
  Future<PaginatedMessagesResult> getMessagesPage({
    required String conversationId,
    int limit = 50,
    Object? startAfter,
  }) async {
    final allMessages = _messages[conversationId] ?? [];
    final sorted = List<ChatMessage>.from(allMessages)
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    int startIndex = 0;
    if (startAfter != null && startAfter is int) {
      startIndex = startAfter;
    }

    final endIndex = (startIndex + limit < sorted.length)
        ? startIndex + limit
        : sorted.length;
    final pageSlice = sorted.sublist(startIndex, endIndex).reversed.toList();
    final hasMore = endIndex < sorted.length;

    return PaginatedMessagesResult(
      messages: pageSlice,
      lastDocument: endIndex,
      hasMore: hasMore,
    );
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
        _messages[conversationId]![index] = messages[index].copyWith(
          status: status,
        );
      }
    }
  }

  @override
  Future<void> deleteConversation(String conversationId) async {
    _conversations.remove(conversationId);
    _messages.remove(conversationId);
  }

  @override
  Future<void> clearAllChatHistory() async {
    _conversations.clear();
    _messages.clear();
  }

  @override
  Future<void> updateConversationTitle(
    String conversationId,
    String title,
  ) async {
    final conv = _conversations[conversationId];
    if (conv != null) {
      _conversations[conversationId] = conv.copyWith(title: title);
    }
  }

  String _getAIResponse(String userMessage) {
    final lowerMessage = userMessage.toLowerCase();

    if (lowerMessage.contains('rent') ||
        lowerMessage.contains('car') ||
        lowerMessage.contains('vehicle') ||
        lowerMessage.contains('book')) {
      return 'I can help you find and book the perfect rental car! '
          'Tell me your dates, location, and any preferences, and I\'ll search our verified fleet.';
    }

    if (lowerMessage.contains('service') ||
        lowerMessage.contains('workshop') ||
        lowerMessage.contains('repair') ||
        lowerMessage.contains('maintenance')) {
      return 'Our network has 150+ trusted workshops across Nepal. '
          'What service do you need? I can find workshops near you with available packages.';
    }

    if (lowerMessage.contains('hello') ||
        lowerMessage.contains('hi') ||
        lowerMessage.contains('hey') ||
        lowerMessage.contains('namaste')) {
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
