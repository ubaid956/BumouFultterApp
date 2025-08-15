import 'package:app/Constants/color.dart';
import 'package:app/Controller/chats/chat_controller.dart';
import 'package:app/Controller/help_message_controller.dart';
import 'package:app/Data/Local/hive_storage.dart';
import 'package:app/Model/Help/help_model.dart';
import 'package:app/Model/user.dart';
import 'package:app/Utils/datetime.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../Widget/custom_text_long_press_widget.dart';
import '../Chat/Widget/help_message_actions.dart';

class HelpChatView extends StatefulWidget {
  final HelpModel help;
  const HelpChatView({super.key, required this.help});

  @override
  State<HelpChatView> createState() => _HelpChatViewState();
}

class _HelpChatViewState extends State<HelpChatView>
    with SingleTickerProviderStateMixin {
  late User user;
  final msgController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  late AnimationController _sendButtonController;
  // Removed unused field _isComposing
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    _sendButtonController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    Get.put(HelpMessagesController());

    // Mark all messages as read when chat is opened
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final controller = Get.find<HelpMessagesController>();
      controller.markAllMessagesAsRead();
    });
    if (widget.help.requestedBy.id == LocalStorage.getUserId) {
      user = widget.help.helper!;
    } else {
      user = widget.help.requestedBy;
    }
    super.initState();
  }

  @override
  void dispose() {
    _sendButtonController.dispose();
    _focusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _scrollToFirstUnread() {
    final controller = Get.find<HelpMessagesController>();
    final firstUnreadIndex = controller.getFirstUnreadMessageIndex();
    if (firstUnreadIndex != null && _scrollController.hasClients) {
      final itemHeight = 80.0;
      final targetPosition = firstUnreadIndex * itemHeight;
      _scrollController.animateTo(
        targetPosition,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );

      // Show feedback to user
      Get.snackbar(
        'Scrolled to unread messages',
        'Found ${controller.unreadCount} unread messages',
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 2),
        backgroundColor: Colors.red.withOpacity(0.1),
        colorText: Colors.red[700],
        icon: const Icon(Icons.notifications, color: Colors.red),
      );
    } else {
      Get.snackbar(
        'No unread messages',
        'All messages have been read',
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 2),
        backgroundColor: Colors.green.withOpacity(0.1),
        colorText: Colors.green[700],
        icon: const Icon(Icons.check_circle, color: Colors.green),
      );
    }
  }

  void _showBulkActionDialog(BuildContext context) {
    final controller = Get.find<HelpMessagesController>();
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Bulk Actions'),
          content: Text(
              'Are you sure you want to delete ${controller.selectedMessages.length} selected messages?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                controller.deleteSelectedMessages();
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  // Extract clean message content without reply prefixes
  String _extractCleanMessage(String message) {
    // Remove "Replying to:" prefix and get the actual new message
    if (message.contains("Replying to:") && message.contains("\n\n")) {
      final parts = message.split("\n\n");
      if (parts.length >= 2) {
        return parts.sublist(1).join("\n\n").trim();
      }
    }
    return message;
  }

  // Get the message being replied to (clean version)
  String _getReplyToMessage(String message) {
    if (message.contains("Replying to:") && message.contains("\n\n")) {
      final parts = message.split("\n\n");
      if (parts.isNotEmpty) {
        return parts[0].replaceFirst("Replying to:", "").trim();
      }
    }
    return "";
  }

  void _handleSend() {
    if (msgController.text.isNotEmpty) {
      final controller = Get.find<HelpMessagesController>();

      if (controller.replyMessage != null) {
        // Get clean message content from the message being replied to
        final replyTo = controller.replyMessage!;
        String replyToContent = _extractCleanMessage(replyTo.message ?? "");

        // If the clean content is empty, use the original message
        if (replyToContent.isEmpty) {
          replyToContent = replyTo.message ?? "";
        }

        // Limit reply preview to avoid very long chains
        if (replyToContent.length > 100) {
          replyToContent = "${replyToContent.substring(0, 100)}...";
        }

        final replyText =
            "Replying to: $replyToContent\n\n${msgController.text}";

        Get.find<ChatController>().sendHelpMessage(
          {
            "helpId": widget.help.id,
            "message": replyText,
            "senderId": LocalStorage.getUserId,
            "replyTo": replyTo.id,
          },
          msgController: msgController,
        );

        controller.clearReplyMessage();
      } else {
        Get.find<ChatController>().sendHelpMessage(
          {
            "helpId": widget.help.id,
            "message": msgController.text,
            "senderId": LocalStorage.getUserId,
          },
          msgController: msgController,
        );
      }

      _scrollToBottom();
      setState(() {
        // Message sent successfully
      });
    }
  }

  String _getInitials() {
    if (user.username != null && user.username!.isNotEmpty) {
      return user.username!.substring(0, 1).toUpperCase();
    } else if (user.firstName != null && user.firstName!.isNotEmpty) {
      if (user.lastName != null && user.lastName!.isNotEmpty) {
        return "${user.firstName!.substring(0, 1)}${user.lastName!.substring(0, 1)}"
            .toUpperCase();
      }
      return user.firstName!.substring(0, 1).toUpperCase();
    }
    return "?";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 2,
        centerTitle: false,
        title: Row(
          children: [
            Hero(
              tag: 'profile_${user.id}',
              child: CircleAvatar(
                backgroundColor: AppColors.primaryLight,
                radius: 20,
                child: Text(
                  _getInitials(),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.username ??
                        "${user.firstName ?? ''} ${user.lastName ?? ''}",
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    widget.help.status.capitalizeFirst ?? widget.help.status,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: widget.help.status == 'active'
                              ? Colors.green
                              : Colors.grey,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          // Connection status indicator
          Obx(() {
            final controller = Get.find<HelpMessagesController>();
            return Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              // decoration: BoxDecoration(
              //   color: controller.isConnected ? Colors.green : Colors.red,
              //   borderRadius: BorderRadius.circular(12),
              // ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    controller.getConnectionStatus(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            );
          }),
          // Enhanced unread messages indicator and scroll button
          Obx(() {
            final controller = Get.find<HelpMessagesController>();
            return Stack(
              children: [
                IconButton(
                  icon: const Icon(Icons.notifications),
                  onPressed: () {
                    _scrollToFirstUnread();
                  },
                  tooltip: controller.unreadCount > 0
                      ? '${controller.unreadCount} unread messages'
                      : 'No unread messages',
                ),
                if (controller.unreadCount > 0)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.red.withOpacity(0.3),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 20,
                        minHeight: 20,
                      ),
                      child: Text(
                        controller.unreadCount.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            );
          }),
          Obx(() {
            final controller = Get.find<HelpMessagesController>();
            return controller.selectionMode
                ? IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => controller.toggleSelectionMode(),
                  )
                : IconButton(
                    icon: const Icon(Icons.select_all),
                    onPressed: () => controller.toggleSelectionMode(),
                  );
          }),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              final controller = Get.find<HelpMessagesController>();
              controller.errorMsg = null;
              controller.getMessages();
            },
          ),
        ],
      ),
      body: GetBuilder<HelpMessagesController>(
        builder: (cntrlr) {
          return Column(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.light
                        ? Colors.grey[100]
                        : Colors.grey[900],
                  ),
                  child: cntrlr.isLoading
                      ? const Center(
                          child: CircularProgressIndicator(),
                        )
                      : cntrlr.errorMsg != null
                          ? _buildErrorState(context, cntrlr)
                          : cntrlr.allMessages.isEmpty
                              ? _buildEmptyState(context, cntrlr)
                              : _buildMessageList(context, cntrlr),
                ),
              ),
              _buildMessageComposer(),
            ],
          );
        },
      ),
      floatingActionButton: Obx(() {
        final controller = Get.find<HelpMessagesController>();
        return controller.selectionMode &&
                controller.selectedMessages.isNotEmpty
            ? FloatingActionButton.extended(
                onPressed: () => _showBulkActionDialog(context),
                backgroundColor: Colors.red,
                icon: const Icon(Icons.delete, color: Colors.white),
                label: Text(
                  'Delete ${controller.selectedMessages.length}',
                  style: const TextStyle(color: Colors.white),
                ),
              )
            : const SizedBox.shrink();
      }),
    );
  }

  Widget _buildErrorState(BuildContext context, HelpMessagesController cntrlr) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.error_outline,
          color: AppColors.error,
          size: 48,
        ),
        const SizedBox(height: 16),
        Text(
          "${cntrlr.errorMsg}".tr,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.error,
              ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: () {
            cntrlr.onInit();
          },
          icon: const Icon(Icons.refresh),
          label: Text("Refresh".tr),
        ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context, HelpMessagesController cntrlr) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.chat_bubble_outline,
          color: AppColors.primary,
          size: 48,
        ),
        const SizedBox(height: 16),
        Text(
          "Start the conversation".tr,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text(
          "No messages yet".tr,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey,
              ),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: () {
            cntrlr.onInit();
          },
          icon: const Icon(Icons.refresh),
          label: Text("Refresh".tr),
        ),
      ],
    );
  }

  Widget _buildMessageList(
      BuildContext context, HelpMessagesController cntrlr) {
    return ListView.builder(
      controller: _scrollController,
      reverse: false, // WhatsApp style: newest at bottom
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
      itemCount: cntrlr.allMessages.length,
      itemBuilder: (BuildContext context, int index) {
        final message = cntrlr.allMessages[index];

        return Column(
          children: [
            // Time separator (WhatsApp style)
            if (cntrlr.shouldShowTimeSeparator(index))
              _buildTimeSeparator(message.createdAt),

            // Unread indicator (WhatsApp style)
            if (!message.isRead &&
                message.sender.id != LocalStorage.getUserId &&
                index == cntrlr.getFirstUnreadMessageIndex())
              _buildUnreadIndicator(),

            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 300),
              builder: (context, value, child) {
                return Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(value < 1 ? (20 - 20 * value) : 0, 0),
                    child: child,
                  ),
                );
              },
              child: VisibilityDetector(
                key: Key(message.id),
                onVisibilityChanged: (info) {
                  if (info.visibleFraction > 0.5 &&
                      !message.isRead &&
                      message.sender.id != LocalStorage.getUserId) {
                    cntrlr.markAsRead(message.id);
                  }
                },
                child: HelpMessageBubble(
                  message: message,
                  previousMessage:
                      index > 0 ? cntrlr.allMessages[index - 1] : null,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // WhatsApp-style time separator
  Widget _buildTimeSeparator(DateTime dateTime) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 1,
              color: Colors.grey.withOpacity(0.3),
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _formatTimeSeparator(dateTime),
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Container(
              height: 1,
              color: Colors.grey.withOpacity(0.3),
            ),
          ),
        ],
      ),
    );
  }

  // WhatsApp-style unread indicator
  Widget _buildUnreadIndicator() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 1,
              color: Colors.grey.withOpacity(0.3),
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border:
                  Border.all(color: Colors.red.withOpacity(0.4), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.red.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'UNREAD MESSAGES',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.red[700],
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              height: 1,
              color: Colors.grey.withOpacity(0.3),
            ),
          ),
        ],
      ),
    );
  }

  // Format time separator like WhatsApp
  String _formatTimeSeparator(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDate = DateTime(dateTime.year, dateTime.month, dateTime.day);

    if (messageDate == today) {
      return 'TODAY';
    } else if (messageDate == today.subtract(const Duration(days: 1))) {
      return 'YESTERDAY';
    } else if (now.difference(dateTime).inDays < 7) {
      return _getDayName(dateTime.weekday);
    } else {
      return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    }
  }

  String _getDayName(int weekday) {
    switch (weekday) {
      case 1:
        return 'MONDAY';
      case 2:
        return 'TUESDAY';
      case 3:
        return 'WEDNESDAY';
      case 4:
        return 'THURSDAY';
      case 5:
        return 'FRIDAY';
      case 6:
        return 'SATURDAY';
      case 7:
        return 'SUNDAY';
      default:
        return '';
    }
  }

  Widget _buildMessageComposer() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          boxShadow: [
            BoxShadow(
              offset: const Offset(0, -2),
              blurRadius: 4,
              color: Colors.black.withOpacity(0.1),
            )
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Improved Reply indicator
            Obx(() {
              final controller = Get.find<HelpMessagesController>();
              if (controller.replyMessage == null) {
                return const SizedBox.shrink();
              }

              final replyMessage = controller.replyMessage!;
              String replyContent =
                  _extractCleanMessage(replyMessage.message ?? "");

              if (replyContent.isEmpty) {
                replyContent = replyMessage.message ?? "";
              }

              final preview = replyContent.length > 60
                  ? '${replyContent.substring(0, 60)}...'
                  : replyContent;

              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.primary.withOpacity(0.1),
                      AppColors.primary.withOpacity(0.05),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.primary.withOpacity(0.3),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header with reply icon and sender info
                    Container(
                      padding: const EdgeInsets.fromLTRB(12, 8, 8, 4),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Icon(
                              Icons.reply,
                              color: AppColors.primary,
                              size: 16,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            "Replying to",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            replyMessage.sender.username ??
                                "${replyMessage.sender.firstName ?? ''} ${replyMessage.sender.lastName ?? ''}"
                                    .trim(),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.primary.withOpacity(0.8),
                            ),
                          ),
                          const Spacer(),
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () => controller.clearReplyMessage(),
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: Icon(
                                  Icons.close,
                                  size: 18,
                                  color: AppColors.primary.withOpacity(0.7),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Message preview
                    Container(
                      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.primary.withOpacity(0.1),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 3,
                            height: 20,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              preview,
                              style: TextStyle(
                                fontSize: 13,
                                color: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.color,
                                fontStyle: FontStyle.italic,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      color: Theme.of(context).brightness == Brightness.light
                          ? Colors.grey[200]
                          : Colors.grey[800],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TextFormField(
                        controller: msgController,
                        focusNode: _focusNode,
                        maxLines: 5,
                        minLines: 1,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          hintText: 'Type a message'.tr,
                          border: InputBorder.none,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onChanged: (value) {
                          setState(() {
                            // Update UI based on text input
                          });
                          if (value.isNotEmpty) {
                            _sendButtonController.forward();
                          } else {
                            _sendButtonController.reverse();
                          }
                        },
                        onTap: () => Future.delayed(
                          const Duration(milliseconds: 300),
                          () => _scrollToBottom(),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  transitionBuilder:
                      (Widget child, Animation<double> animation) {
                    return ScaleTransition(scale: animation, child: child);
                  },
                  child: IconButton.filled(
                    key: const ValueKey('send'),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: _handleSend,
                    icon: const Icon(
                      Icons.send_rounded,
                      color: AppColors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class HelpMessageBubble extends StatelessWidget {
  const HelpMessageBubble({
    super.key,
    required this.message,
    this.previousMessage,
  });

  final HelpMessage message;
  final HelpMessage? previousMessage;

  // Extract clean message content without reply prefixes
  String _extractCleanMessage(String message) {
    if (message.contains("Replying to:") && message.contains("\n\n")) {
      final parts = message.split("\n\n");
      if (parts.length >= 2) {
        return parts.sublist(1).join("\n\n").trim();
      }
    }
    return message;
  }

  // Get the message being replied to (clean version)
  String _getReplyToMessage(String message) {
    if (message.contains("Replying to:") && message.contains("\n\n")) {
      final parts = message.split("\n\n");
      if (parts.isNotEmpty) {
        return parts[0].replaceFirst("Replying to:", "").trim();
      }
    }
    return "";
  }

  // Check if this message is a reply
  bool _isReplyMessage(String message) {
    return message.contains("Replying to:") && message.contains("\n\n");
  }

  @override
  Widget build(BuildContext context) {
    if (message.type == "JOIN") {
      return _buildJoinMessage(context);
    }

    final bool isMyMessage = message.sender.id == LocalStorage.getUserId;
    final bool showAvatar = previousMessage == null ||
        previousMessage!.sender.id != message.sender.id ||
        previousMessage!.type == "JOIN";

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: Row(
        mainAxisAlignment:
            isMyMessage ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Left side: Avatar for receiver messages
          if (!isMyMessage && showAvatar)
            _buildAvatar(context)
          else if (!isMyMessage)
            const SizedBox(width: 40),

          // Message content
          Flexible(
            child: _buildMessageContent(context, isMyMessage),
          ),

          // Right side: Avatar for sender messages
          if (isMyMessage && showAvatar)
            _buildAvatar(context)
          else if (isMyMessage)
            const SizedBox(width: 40),
        ],
      ),
    );
  }

  Widget _buildJoinMessage(BuildContext context) {
    return Align(
      alignment: Alignment.center,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16.0),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.light
                ? Colors.black.withOpacity(0.08)
                : Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            "${message.sender.username} ${"joined the chat".tr}",
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontStyle: FontStyle.italic,
                ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar(BuildContext context) {
    String initials = "?";
    if (message.sender.username != null &&
        message.sender.username!.isNotEmpty) {
      initials = message.sender.username!.substring(0, 1).toUpperCase();
    } else if (message.sender.firstName != null &&
        message.sender.firstName!.isNotEmpty) {
      initials = message.sender.firstName!.substring(0, 1).toUpperCase();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 4.0),
      child: CircleAvatar(
        radius: 16,
        backgroundColor: AppColors.primaryLight,
        child: Text(
          initials,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }

  Widget _buildMessageContent(BuildContext context, bool isMyMessage) {
    final time = message.createdAt.timeAgo;
    final borderRadius = BorderRadius.only(
      topLeft: Radius.circular(isMyMessage ? 20 : 20),
      topRight: Radius.circular(isMyMessage ? 20 : 20),
      bottomLeft: Radius.circular(isMyMessage ? 20 : 4),
      bottomRight: Radius.circular(isMyMessage ? 4 : 20),
    );

    final messageText = message.message ?? "${message.type} ${"message".tr}";
    final isReply = _isReplyMessage(messageText);
    final replyToText = isReply ? _getReplyToMessage(messageText) : "";
    final cleanMessageText =
        isReply ? _extractCleanMessage(messageText) : messageText;

    return Column(
      crossAxisAlignment:
          isMyMessage ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        if (showSenderName() && !isMyMessage)
          Padding(
            padding: const EdgeInsets.only(left: 12, bottom: 4),
            child: Text(
              message.sender.username ??
                  "${message.sender.firstName ?? ''} ${message.sender.lastName ?? ''}",
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[600],
                  ),
            ),
          ),
        // Enhanced unread indicator for individual messages
        if (!message.isRead && !isMyMessage)
          Container(
            margin: const EdgeInsets.only(left: 12, bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.red.withOpacity(0.3), width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'UNREAD',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                        letterSpacing: 0.8,
                      ),
                ),
              ],
            ),
          ),
        Container(
          constraints: const BoxConstraints(
            minWidth: 60,
            maxWidth: 280,
          ),
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            color: isMyMessage
                ? AppColors.primary
                : Theme.of(context).brightness == Brightness.light
                    ? Colors.white
                    : Colors.grey[800],
            boxShadow: [
              BoxShadow(
                offset: const Offset(0, 1),
                blurRadius: 2,
                color: Colors.black.withOpacity(0.1),
              ),
            ],
            border: !message.isRead && !isMyMessage
                ? Border.all(color: Colors.red.withOpacity(0.3), width: 1.5)
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Compact reply indicator inside message bubble
              if (isReply && replyToText.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                  decoration: BoxDecoration(
                    color: isMyMessage
                        ? Colors.white.withOpacity(0.1)
                        : Colors.grey.withOpacity(0.1),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 2,
                        height: 16,
                        decoration: BoxDecoration(
                          color: isMyMessage
                              ? Colors.white.withOpacity(0.7)
                              : AppColors.primary,
                          borderRadius: BorderRadius.circular(1),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.reply,
                        size: 12,
                        color: isMyMessage
                            ? Colors.white.withOpacity(0.7)
                            : AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          replyToText.length > 40
                              ? '${replyToText.substring(0, 40)}...'
                              : replyToText,
                          style: TextStyle(
                            fontSize: 11,
                            color: isMyMessage
                                ? Colors.white.withOpacity(0.8)
                                : Colors.grey[600],
                            fontStyle: FontStyle.italic,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              // Main message content
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
                child: CustomTextLongPressWidget(
                  message: cleanMessageText,
                  textStyle: TextStyle(
                    color: isMyMessage
                        ? Colors.white
                        : Theme.of(context).textTheme.bodyLarge?.color,
                    fontSize: 14,
                  ),
                ),
              ),
              // Time and status
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      time,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontSize: 10,
                            color: isMyMessage
                                ? Colors.white.withOpacity(0.7)
                                : Colors.grey[500],
                          ),
                    ),
                    if (isMyMessage) ...[
                      const SizedBox(width: 4),
                      Obx(() {
                        final controller = Get.find<HelpMessagesController>();
                        final status = controller.messageStatus[message.id];

                        if (status == 'reported') {
                          return Icon(
                            Icons.report,
                            size: 14,
                            color: Colors.orange.withOpacity(0.7),
                          );
                        } else {
                          return Icon(
                            Icons.done_all,
                            size: 14,
                            color: Colors.white.withOpacity(0.7),
                          );
                        }
                      }),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        // Message actions
        Obx(() {
          final controller = Get.find<HelpMessagesController>();
          return controller.selectionMode
              ? Container(
                  margin: const EdgeInsets.only(top: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Checkbox(
                        value: controller.selectedMessages.contains(message.id),
                        onChanged: (value) {
                          controller.selectMessage(message.id);
                        },
                      ),
                    ],
                  ),
                )
              : HelpMessageActions(
                  message: message,
                  controller: controller,
                );
        }),
      ],
    );
  }

  bool showSenderName() {
    if (previousMessage == null) return true;
    if (previousMessage!.type == "JOIN") return true;
    if (previousMessage!.sender.id != message.sender.id) return true;
    return false;
  }
}
