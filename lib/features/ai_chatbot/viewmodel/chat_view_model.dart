import 'package:automate/features/ai_chatbot/model/chat_message.dart';
import 'package:automate/features/ai_chatbot/repository/chat_repository.dart';
import 'package:automate/core/utils/base_view_model.dart';

/// ViewModel managing chat state, messaging, pagination, and conversation lifecycle.
class ChatViewModel extends BaseViewModel {
  final ChatRepository _repository;

  Conversation? _currentConversation;
  List<ChatMessage> _messages = [];
  bool _isSending = false;
  String? _pendingUserMessageId;

  // Pagination state
  bool _isLoadingMore = false;
  bool _hasMoreMessages = true;
  Object? _lastDocument;

  ChatViewModel({ChatRepository? repository})
    : _repository = repository ?? FirebaseChatRepository() {
    _initializeConversation();
  }

  // MARK: - Getters

  Conversation? get currentConversation => _currentConversation;
  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get isSending => _isSending;
  bool get hasMessages => _messages.isNotEmpty;
  bool get hasActiveConversation => _currentConversation != null;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMoreMessages => _hasMoreMessages;

  /// Latest message for auto-scroll reference.
  ChatMessage? get latestMessage =>
      _messages.isNotEmpty ? _messages.last : null;

  // MARK: - Initialization

  Future<void> _initializeConversation() async {
    setLoading(true);
    clearError();

    try {
      _currentConversation = await _repository.getOrCreateActiveConversation();
      if (_currentConversation != null) {
        final pageResult = await _repository.getMessagesPage(
          conversationId: _currentConversation!.id,
          limit: 50,
        );
        _messages = pageResult.messages;
        _lastDocument = pageResult.lastDocument;
        _hasMoreMessages = pageResult.hasMore;
      }
    } catch (e) {
      if (e is ChatException && e.requiresAuth) {
        setError('Please log in to use the chat assistant.');
      } else {
        setError('Failed to load conversation: ${e.toString()}');
      }
    } finally {
      setLoading(false);
      notifyListeners();
    }
  }

  /// Starts real-time message listening.
  void startListening() {
    if (_currentConversation == null) return;

    _repository
        .watchMessages(_currentConversation!.id)
        .listen(
          (messages) {
            if (_messages.isNotEmpty && messages.length > _messages.length) {
              _messages = messages;
              notifyListeners();
            }
          },
          onError: (error) {
            setError('Connection error: ${error.toString()}');
          },
        );
  }

  // MARK: - Pagination

  /// Loads the next batch of older messages (up to 50) using cursor-based pagination.
  Future<void> loadOlderMessages() async {
    if (_isLoadingMore ||
        !_hasMoreMessages ||
        _currentConversation == null ||
        _lastDocument == null) {
      return;
    }

    _isLoadingMore = true;
    notifyListeners();

    try {
      final pageResult = await _repository.getMessagesPage(
        conversationId: _currentConversation!.id,
        limit: 50,
        startAfter: _lastDocument,
      );

      if (pageResult.messages.isNotEmpty) {
        final existingIds = _messages.map((m) => m.id).toSet();
        final newUniqueMessages = pageResult.messages
            .where((m) => !existingIds.contains(m.id))
            .toList();

        if (newUniqueMessages.isNotEmpty) {
          _messages = [...newUniqueMessages, ..._messages];
        }
        _lastDocument = pageResult.lastDocument;
        _hasMoreMessages = pageResult.hasMore;
      } else {
        _hasMoreMessages = false;
      }
    } catch (e) {
      setError('Failed to load older messages.');
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  // MARK: - Messaging

  /// Sends a user message and receives AI response.
  Future<void> sendMessage(String content) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty || _isSending || _currentConversation == null) return;

    _isSending = true;
    clearError();
    notifyListeners();

    try {
      final userMessage = ChatMessage.user(
        id: 'temp_${DateTime.now().millisecondsSinceEpoch}',
        conversationId: _currentConversation!.id,
        content: trimmed,
      );
      _pendingUserMessageId = userMessage.id;
      _messages = [..._messages, userMessage];
      notifyListeners();

      final assistantMessage = await _repository.sendMessage(
        conversationId: _currentConversation!.id,
        content: trimmed,
      );

      _messages = _messages.map((m) {
        if (m.id == _pendingUserMessageId) {
          return m.copyWith(status: MessageStatus.sent);
        }
        return m;
      }).toList();

      _messages = [..._messages, assistantMessage];
      _pendingUserMessageId = null;
    } on ChatException catch (e) {
      _messages = _messages.map((m) {
        if (m.id == _pendingUserMessageId) {
          return m.copyWith(status: MessageStatus.error);
        }
        return m;
      }).toList();

      if (e.requiresAuth) {
        setError('Please log in to send messages.');
      } else {
        setError(e.message);
      }
    } catch (e) {
      _messages = _messages.map((m) {
        if (m.id == _pendingUserMessageId) {
          return m.copyWith(status: MessageStatus.error);
        }
        return m;
      }).toList();
      setError('Failed to send message. Please try again.');
    } finally {
      _isSending = false;
      _pendingUserMessageId = null;
      notifyListeners();
    }
  }

  /// Retries a failed message.
  Future<void> retryMessage(ChatMessage message) async {
    if (message.status != MessageStatus.error || _isSending) return;
    await sendMessage(message.content);
  }

  // MARK: - Conversation Management

  /// Starts a new conversation.
  Future<void> startNewConversation() async {
    setLoading(true);
    clearError();

    try {
      _currentConversation = await _repository.createConversation();
      _messages = [];
      _lastDocument = null;
      _hasMoreMessages = true;
    } on ChatException catch (e) {
      if (e.requiresAuth) {
        setError('Please log in to start a new chat.');
      } else {
        setError('Failed to start new chat: ${e.message}');
      }
    } catch (e) {
      setError('Failed to start new chat. Please try again.');
    } finally {
      setLoading(false);
      notifyListeners();
    }
  }

  /// Clears permanently all chat history for the authenticated user and resets state.
  Future<void> clearChatHistory() async {
    setLoading(true);
    clearError();

    try {
      await _repository.clearAllChatHistory();
      _messages = [];
      _lastDocument = null;
      _hasMoreMessages = true;
      _currentConversation = await _repository.createConversation();
    } catch (e) {
      setError('Failed to clear chat history. Please try again.');
    } finally {
      setLoading(false);
      notifyListeners();
    }
  }

  /// Deletes current conversation and starts fresh.
  Future<void> clearConversation() async {
    if (_currentConversation == null) return;

    setLoading(true);
    clearError();

    try {
      await _repository.deleteConversation(_currentConversation!.id);
      await startNewConversation();
    } catch (e) {
      setError('Failed to clear conversation. Please try again.');
      setLoading(false);
      notifyListeners();
    }
  }

  // MARK: - Suggested Prompts

  static const List<String> suggestedPrompts = [
    'Help me book a rental car for this weekend',
    'Find workshops near Kathmandu for oil change',
    'What are your rental prices?',
    'Show me SUVs available in Pokhara',
  ];
}
