import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:automate/core/themes/app_theme.dart';
import 'package:automate/features/ai_chatbot/viewmodel/chat_view_model.dart';
import 'package:automate/features/ai_chatbot/model/chat_message.dart';
import 'package:automate/features/ai_chatbot/view/knowledge_documents_sheet.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ChatViewModel>().startListening();
    });

    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.hasClients) {
      if (_scrollController.position.pixels <= 100) {
        final vm = context.read<ChatViewModel>();
        if (vm.hasMoreMessages && !vm.isLoadingMore) {
          vm.loadOlderMessages();
        }
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ChatViewModel>(
      builder: (context, vm, _) {
        return Scaffold(
          backgroundColor: AppTheme.scaffoldBackground,
          appBar: _buildAppBar(vm),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: vm.isLoading
                      ? _buildShimmerLoading()
                      : vm.hasMessages
                      ? _buildMessageList(vm)
                      : _buildEmptyState(vm),
                ),
                _buildInputComposer(vm),
              ],
            ),
          ),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar(ChatViewModel vm) {
    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: AppTheme.scaffoldBackground,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: const Text(
        'AI Assistant',
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppTheme.textPrimary,
        ),
      ),
      centerTitle: true,
      actions: [
        if (vm.hasActiveConversation)
          IconButton(
            tooltip: 'New Conversation',
            icon: const Icon(
              Icons.add_comment_outlined,
              color: AppTheme.textSecondary,
              size: 22,
            ),
            onPressed: vm.isLoading ? null : () => _showNewChatDialog(vm),
          ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, color: AppTheme.textPrimary),
          onSelected: (value) {
            if (value == 'clear_history') {
              _showClearHistoryDialog(vm);
            } else if (value == 'manage_docs') {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (context) => const FractionallySizedBox(
                  heightFactor: 0.75,
                  child: KnowledgeDocumentsSheet(),
                ),
              );
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'manage_docs',
              child: Text(
                'Manage Knowledge Docs (RAG)',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const PopupMenuItem(
              value: 'clear_history',
              child: Text(
                'Clear Chat History',
                style: TextStyle(
                  color: AppTheme.errorRed,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildShimmerLoading() {
    return Shimmer.fromColors(
      baseColor: AppTheme.surface,
      highlightColor: AppTheme.border.withValues(alpha: 0.4),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 5,
        itemBuilder: (context, index) {
          final isEven = index % 2 == 0;
          return Align(
            alignment: isEven ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 220,
              height: 56,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMessageList(ChatViewModel vm) {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      itemCount:
          vm.messages.length +
          (vm.isSending ? 1 : 0) +
          (vm.isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (vm.isLoadingMore && index == 0) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Shimmer.fromColors(
                baseColor: AppTheme.primaryBlue,
                highlightColor: AppTheme.accentOrange,
                child: const Text(
                  'Loading older messages...',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          );
        }
        final adjustedIndex = vm.isLoadingMore ? index - 1 : index;
        if (adjustedIndex == vm.messages.length) {
          return _buildTypingIndicator();
        }
        final message = vm.messages[adjustedIndex];
        return _MessageBubble(message: message, onRetry: vm.retryMessage);
      },
    );
  }

  Widget _buildTypingIndicator() {
    return _TypingIndicator();
  }

  Widget _buildEmptyState(ChatViewModel vm) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 40),
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppTheme.primaryBlue.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppTheme.radiusXl),
            ),
            child: const Icon(
              Icons.auto_awesome,
              color: AppTheme.primaryBlue,
              size: 40,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Welcome to AutoMate Assistant',
            style: AppTheme.headline2.copyWith(
              fontSize: 24,
              color: AppTheme.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Text(
            'I can help you book rental cars, find workshops,\nand answer questions about your bookings.',
            style: AppTheme.bodyLarge.copyWith(
              color: AppTheme.textSecondary,
              height: 1.6,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          Text(
            'Try asking me:',
            style: AppTheme.sectionSubtitle.copyWith(fontSize: 14),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: ChatViewModel.suggestedPrompts.map((prompt) {
              return _SuggestedPromptChip(
                text: prompt,
                onTap: () => _sendSuggestedPrompt(vm, prompt),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  void _sendSuggestedPrompt(ChatViewModel vm, String prompt) {
    vm.sendMessage(prompt);
    _focusNode.requestFocus();
  }

  Widget _buildInputComposer(ChatViewModel vm) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.scaffoldBackground,
        border: Border(
          top: BorderSide(
            color: AppTheme.border.withValues(alpha: 0.5),
            width: 0.5,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Container(
                  constraints: const BoxConstraints(maxHeight: 120),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                    border: Border.all(color: AppTheme.border, width: 1),
                  ),
                  child: TextField(
                    controller: _controller,
                    focusNode: _focusNode,
                    maxLines: null,
                    minLines: 1,
                    textCapitalization: TextCapitalization.sentences,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 16,
                      fontFamily: 'Inter',
                    ),
                    decoration: InputDecoration(
                      hintText: 'Ask me anything...',
                      hintStyle: TextStyle(
                        color: AppTheme.textSecondary.withValues(alpha: 0.7),
                        fontSize: 16,
                        fontFamily: 'Inter',
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                    ),
                    onSubmitted: (_) => _handleSend(vm),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              _SendButton(
                onPressed: _controller.text.trim().isNotEmpty && !vm.isSending
                    ? () => _handleSend(vm)
                    : null,
                isLoading: vm.isSending,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleSend(ChatViewModel vm) {
    final text = _controller.text.trim();
    if (text.isEmpty || vm.isSending) return;

    _controller.clear();
    vm.sendMessage(text);
    setState(() {});
  }

  Future<void> _showNewChatDialog(ChatViewModel vm) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        ),
        title: Text(
          'Start New Chat?',
          style: AppTheme.headline2.copyWith(fontSize: 20),
        ),
        content: Text(
          'Your current conversation will be saved. You can always continue it later.',
          style: AppTheme.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: AppTheme.buttonText.copyWith(
                color: AppTheme.textSecondary,
                fontSize: 14,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'New Chat',
              style: AppTheme.buttonText.copyWith(fontSize: 14),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await vm.startNewConversation();
    }
  }

  Future<void> _showClearHistoryDialog(ChatViewModel vm) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        ),
        title: Text(
          'Clear Chat History?',
          style: AppTheme.headline2.copyWith(fontSize: 20),
        ),
        content: Text(
          'This action permanently deletes your entire chat history from the database. This cannot be undone.',
          style: AppTheme.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: AppTheme.buttonText.copyWith(
                color: AppTheme.textSecondary,
                fontSize: 14,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Confirm',
              style: AppTheme.buttonText.copyWith(
                color: AppTheme.errorRed,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await vm.clearChatHistory();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Chat history cleared permanently.'),
            backgroundColor: AppTheme.successGreen,
          ),
        );
      }
    }
  }
}

/// Individual message bubble widget.
class _MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final Future<void> Function(ChatMessage) onRetry;

  const _MessageBubble({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == MessageRole.user;
    final showError = message.status == MessageStatus.error;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) _buildAvatar(false),
          if (!isUser) const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: isUser
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.75,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isUser ? AppTheme.primaryBlue : AppTheme.surface,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(isUser ? AppTheme.radiusLg : 4),
                      topRight: Radius.circular(isUser ? 4 : AppTheme.radiusLg),
                      bottomLeft: const Radius.circular(AppTheme.radiusLg),
                      bottomRight: const Radius.circular(AppTheme.radiusLg),
                    ),
                    border: isUser
                        ? null
                        : Border.all(
                            color: AppTheme.border.withValues(alpha: 0.5),
                            width: 0.5,
                          ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        message.content,
                        style: TextStyle(
                          color: isUser
                              ? AppTheme.textPrimary
                              : AppTheme.textPrimary,
                          fontSize: 15,
                          fontFamily: 'Inter',
                          height: 1.4,
                        ),
                      ),
                      if (showError) ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Failed to send',
                              style: TextStyle(
                                color: AppTheme.errorRed,
                                fontSize: 12,
                                fontFamily: 'Inter',
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: () => onRetry(message),
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(48, 28),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(
                                'Retry',
                                style: TextStyle(
                                  color: AppTheme.primaryBlue,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  fontFamily: 'Inter',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                _buildTimestamp(message),
              ],
            ),
          ),
          if (isUser) const SizedBox(width: 8),
          if (isUser) _buildAvatar(true),
        ],
      ),
    );
  }

  Widget _buildAvatar(bool isUser) {
    return CircleAvatar(
      radius: 14,
      backgroundColor: isUser
          ? AppTheme.primaryBlue.withValues(alpha: 0.2)
          : AppTheme.accentOrange.withValues(alpha: 0.2),
      child: Icon(
        isUser ? Icons.person : Icons.auto_awesome,
        size: 14,
        color: isUser ? AppTheme.primaryBlue : AppTheme.accentOrange,
      ),
    );
  }

  Widget _buildTimestamp(ChatMessage message) {
    final time = _formatTime(message.timestamp);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        time,
        style: TextStyle(
          color: AppTheme.textSecondary.withValues(alpha: 0.6),
          fontSize: 11,
          fontFamily: 'Inter',
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

/// Typing indicator shown while AI is responding.
class _TypingIndicator extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: AppTheme.accentOrange.withValues(alpha: 0.2),
            child: const Icon(
              Icons.auto_awesome,
              size: 14,
              color: AppTheme.accentOrange,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(AppTheme.radiusLg),
                bottomLeft: Radius.circular(AppTheme.radiusLg),
                bottomRight: Radius.circular(AppTheme.radiusLg),
              ),
              border: Border.all(
                color: AppTheme.border.withValues(alpha: 0.5),
                width: 0.5,
              ),
            ),
            child: _TypingDots(),
          ),
        ],
      ),
    );
  }
}

/// Animated typing dots.
class _TypingDots extends StatefulWidget {
  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            final delay = index * 0.15;
            final value = (_controller.value - delay) % 1.0;
            final opacity = (value < 0.5)
                ? (value * 2).clamp(0.0, 1.0)
                : ((1.0 - value) * 2).clamp(0.0, 1.0);

            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: AppTheme.textSecondary.withValues(
                  alpha: 0.4 + opacity * 0.6,
                ),
                shape: BoxShape.circle,
              ),
            );
          }),
        );
      },
    );
  }
}

/// Suggested prompt chip for empty state.
class _SuggestedPromptChip extends StatelessWidget {
  final String text;
  final VoidCallback onTap;

  const _SuggestedPromptChip({required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(AppTheme.radiusFull),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(
              color: AppTheme.border.withValues(alpha: 0.5),
              width: 0.5,
            ),
            borderRadius: BorderRadius.circular(AppTheme.radiusFull),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.auto_awesome,
                size: 14,
                color: AppTheme.accentOrange,
              ),
              const SizedBox(width: 8),
              Text(
                text,
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 13,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Send button widget.
class _SendButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isLoading;

  const _SendButton({required this.onPressed, required this.isLoading});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        gradient: onPressed != null
            ? const LinearGradient(
                colors: [
                  AppTheme.buttonGradientStart,
                  AppTheme.buttonGradientEnd,
                ],
              )
            : null,
        color: onPressed == null
            ? AppTheme.border.withValues(alpha: 0.3)
            : null,
        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppTheme.radiusFull),
          child: Center(
            child: isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: AppTheme.textPrimary,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(
                    Icons.send_rounded,
                    color: AppTheme.textPrimary,
                    size: 20,
                  ),
          ),
        ),
      ),
    );
  }
}
