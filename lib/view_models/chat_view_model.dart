import 'package:automate/models/chat_message.dart';
import 'package:automate/repositories/chat_repository.dart';
import 'package:automate/view_models/base_view_model.dart';

/// ViewModel managing chat state, messaging, and conversation lifecycle.
class ChatViewModel extends BaseViewModel {
  final ChatRepository _repository;

  Conversation? _currentConversation;
  List<ChatMessage> _messages = [];
  bool _isSending = false;
  String? _pendingUserMessageId;

  ChatViewModel({
    ChatRepository? repository,
  }) : _repository = repository ?? FirebaseChatRepository() {
    _initializeConversation();
  }

  // MARK: - Getters

  Conversation? get currentConversation => _currentConversation;
  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get isSending => _isSending;
  bool get hasMessages => _messages.isNotEmpty;
  bool get hasActiveConversation => _currentConversation != null;

  /// Latest message for auto-scroll reference.
  ChatMessage? get latestMessage => _messages.isNotEmpty ? _messages.last : null;

  // MARK: - Initialization

  Future<void> _initializeConversation() async {
    setLoading(true);
    clearError();

    try {
      _currentConversation = await _repository.getOrCreateActiveConversation();
      if (_currentConversation != null) {
        _messages = await _repository.getMessages(_currentConversation!.id);
      }
    } catch (e) {
      // If auth required, user needs to log in first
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

    _repository.watchMessages(_currentConversation!.id).listen((messages) {
      _messages = messages;
      notifyListeners();
    }, onError: (error) {
      setError('Connection error: ${error.toString()}');
    });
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
      // Optimistically add user message
      final userMessage = ChatMessage.user(
        id: 'temp_${DateTime.now().millisecondsSinceEpoch}',
        conversationId: _currentConversation!.id,
        content: trimmed,
      );
      _pendingUserMessageId = userMessage.id;
      _messages = [..._messages, userMessage];
      notifyListeners();

      // Send to repository (handles AI response)
      final assistantMessage = await _repository.sendMessage(
        conversationId: _currentConversation!.id,
        content: trimmed,
      );

      // Replace temp message with confirmed one (same content, now sent status)
      _messages = _messages.map((m) {
        if (m.id == _pendingUserMessageId) {
          return m.copyWith(status: MessageStatus.sent);
        }
        return m;
      }).toList();

      // Add assistant response
      _messages = [..._messages, assistantMessage];

      _pendingUserMessageId = null;
    } on ChatException catch (e) {
      // Mark user message as error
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