// ignore_for_file: use_build_context_synchronously

import 'dart:developer';
import 'dart:io';

import 'package:app/Constants/color.dart';
import 'package:app/Controller/auth_controller.dart';
import 'package:app/Controller/chats/chat_controller.dart';
import 'package:app/Controller/chats/chat_messages_controller.dart';
import 'package:app/Model/chats/chat_message.dart';
import 'package:app/Model/chats/chatroom.dart';
import 'package:app/Utils/datetime.dart';
import 'package:app/Utils/image_picker.dart';
import 'package:app/Utils/loading_overlays.dart';
import 'package:app/Utils/navigations.dart';
import 'package:app/Utils/request_permissions_handler.dart';
import 'package:app/View/Chat/Widget/media_view.dart';
import 'package:app/View/Chat/voice_message.dart';
import 'package:app/View/Widget/k_net_image.dart';
import 'package:app/View/Widget/video_screen.dart';
import 'package:app/View/Widget/video_thumbnail_widget.dart';
import 'package:audio_waveforms/audio_waveforms.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart';
import 'package:path_provider/path_provider.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../Data/Local/hive_storage.dart';
import '../Widget/custom_text_long_press_widget.dart';

class MessageView extends StatefulWidget {
  const MessageView({super.key, required this.chatroom});

  final Chatroom chatroom;

  @override
  State<MessageView> createState() => _MessageViewState();
}

class _MessageViewState extends State<MessageView> {
  final TextEditingController msgController = TextEditingController();

  // AnimationController? controller;
  RecorderController recordCntrlr = RecorderController();

  bool isPlaying = false;
  bool isTextFieldEmpty = false;

  String? tempPath;
  // var selectionMode = false.obs;

  late final ChatMessagesController cntrlr;

  void initialiseControllers() {
    recordCntrlr = RecorderController()
      ..androidEncoder = AndroidEncoder.aac
      ..androidOutputFormat = AndroidOutputFormat.mpeg4
      ..iosEncoder = IosEncoder.kAudioFormatMPEG4AAC
      ..sampleRate = 44100;
  }

  @override
  void initState() {
    // controller = AnimationController(
    //   vsync: this,
    //   duration: const Duration(milliseconds: 600),
    // );
    cntrlr = Get.put(ChatMessagesController());
    Get.put(ChatMessagesController());
    initialiseControllers();
    super.initState();
  }

  @override
  void dispose() {
    recordCntrlr.dispose();
    super.dispose();
  }

  GlobalKey key = GlobalKey();

  @override
  Widget build(BuildContext context) {
    bool isDeletedUser = widget.chatroom.members!.first.id == '';
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Get.back(),
          icon: const Icon(Icons.arrow_back),
        ),
        title: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: () =>
                navigateToUserDetails(widget.chatroom.members!.first.id!),
            child: Row(
              children: [
                Hero(
                  tag: widget.chatroom.id!,
                  child: KCircularCacheImg(
                    imgPath: widget.chatroom.members!.first.profilePicture,
                    radius: 40,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${widget.chatroom.members!.first.firstName} ${widget.chatroom.members!.first.lastName}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
          ),
        ),
        actions: [
          Obx(() {
            return cntrlr.selectionMode.value
                ? IconButton(
                    icon: Icon(Icons.delete),
                    onPressed: cntrlr.deleteSelectedMessages,
                  )
                : SizedBox.shrink();
          }),
          if (!isDeletedUser) ...[
            IconButton(
              onPressed: () {
                Get.find<ChatController>().onNewCall();
              },
              icon: const Icon(Icons.call),
            ),
            IconButton(
              onPressed: () {
                // Handle video call action here
              },
              icon: const Icon(Icons.video_call),
            ),
          ]
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: GetBuilder<ChatMessagesController>(
              builder: (cntrlr) {
                return cntrlr.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : cntrlr.errorMsg != null
                        ? Center(
                            child: Text(cntrlr.errorMsg!,
                                style: Theme.of(context).textTheme.titleMedium))
                        : cntrlr.allMessages.isEmpty
                            ? Center(
                                child: Text('No Messages, Start Chatting'.tr),
                              )
                            : MediaQuery.removePadding(
                                context: context,
                                removeTop: true,
                                removeBottom: true,
                                child: SingleChildScrollView(
                                  reverse: true,
                                  child: ListView.builder(
                                    reverse: true,
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    itemCount: cntrlr.allMessages.length,
                                    itemBuilder: (context, index) {
                                      final message = cntrlr.allMessages[index];
                                      return VisibilityDetector(
                                        key: Key(message.id!),
                                        onVisibilityChanged: (info) {
                                          if (info.visibleFraction == 0) {
                                            print('not visible');
                                          } else {
                                            if (message.readBy.isEmpty) {
                                              cntrlr.markAsRead(
                                                chatroomId: widget.chatroom.id!,
                                                messageId: cntrlr
                                                    .allMessages[index].id!,
                                              );
                                            }
                                          }
                                        },
                                        child: MessageBubble(
                                          message: message,
                                          chatroom: widget.chatroom,
                                          controller: cntrlr,
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              );
              },
            ),
          ),
          Obx(() {
            if (cntrlr.replyMessage.value != null) {
              return Container(
                padding: const EdgeInsets.all(12.0),
                color: Colors.grey.shade100,
                child: Row(
                  children: [
                    Container(
                      width: 4,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    SizedBox(width: 8),
                    Icon(
                      Icons.reply,
                      size: 16,
                      color: Colors.grey.shade600,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Reply to',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          Text(
                            cntrlr.replyMessage.value!.message ?? 'Media',
                            style: TextStyle(color: Colors.black87),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, size: 18),
                      padding: EdgeInsets.zero,
                      constraints: BoxConstraints(),
                      onPressed: () {
                        cntrlr.clearReplyMessage();
                      },
                    ),
                  ],
                ),
              );
            } else {
              return Container();
            }
          }),
          if (!isDeletedUser)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 5),
                child: Row(
                  children: [
                    isPlaying
                        ? IconButton.filled(
                            style: IconButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                iconSize: 20),
                            onPressed: () async {
                              await recordCntrlr.stop();
                              setState(() {
                                isPlaying = false;
                              });
                            },
                            icon: const Icon(Icons.delete_forever_outlined),
                          )
                        : IconButton.filled(
                            style: IconButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                iconSize: 20),
                            onPressed: () {
                              chatBottomSheet(context);
                            },
                            icon: const Icon(Icons.add)),
                    Expanded(
                      child: isPlaying
                          ? AudioWaveforms(
                              size: Size(Get.width / 1.5, 40),
                              recorderController: recordCntrlr,
                              enableGesture: true,
                              waveStyle: const WaveStyle(
                                waveColor: Colors.black,
                                spacing: 8.0,
                                extendWaveform: true,
                                showMiddleLine: false,
                              ),
                            )
                          : TextFormField(
                              controller: msgController,
                              maxLines: 5,
                              minLines: 1,
                              decoration: InputDecoration(
                                hintText: 'Type a message'.tr,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(24),
                                  borderSide: BorderSide(
                                    color: Colors.grey.shade300,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(24),
                                  borderSide: BorderSide(
                                    color: Colors.grey.shade300,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(24),
                                  borderSide: BorderSide(
                                    color: Colors.grey.shade300,
                                  ),
                                ),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                filled: true,
                                fillColor: Colors.white,
                              ),
                              onChanged: (value) => setState(() {}),
                            ),
                    ),
                    msgController.text.isEmpty && !isPlaying
                        ? IconButton.filled(
                            style: IconButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                iconSize: 20),
                            onPressed: () async {
                              bool isAllowed = await RequestPermissionHandler
                                  .checkRequstMicrophonePermission(context);
                              if (!isAllowed) {
                                return;
                              }

                              if (tempPath != null) {
                                await File(tempPath!).delete();
                                tempPath = null;
                              }
                              await recordCntrlr.stop();
                              Directory appDocDirectory =
                                  await getApplicationDocumentsDirectory();
                              tempPath =
                                  '${appDocDirectory.path}/${DateTime.now().toIso8601String()}.m4a';
                              await recordCntrlr.record(path: tempPath);
                              setState(() {
                                isPlaying = true;
                              });
                            },
                            icon: const Icon(Icons.mic_none_outlined))
                        : IconButton.filled(
                            style: IconButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                iconSize: 20),
                            onPressed: () async {
                              if (msgController.text.isNotEmpty) {
                                ChatMessage msg = ChatMessage(
                                  chatMessageStatus: ChatMessageStatus.SENT,
                                  chatMessageType: ChatMessageType.TEXT,
                                  message: msgController.text.trim(),
                                  senderId: LocalStorage.getUserId!,
                                  receiverId: widget.chatroom.members?.first.id,
                                  chatroomId: widget.chatroom.id,
                                  reply_id: cntrlr.replyMessage.value?.id,
                                );
                                log("Sending message with replyToMessageId11: ${msg.reply_id}");
                                Get.find<ChatController>().sendMessage(
                                    msg.toJson(),
                                    msgController: msgController);
                                cntrlr.clearReplyMessage();
                                setState(() {
                                  isPlaying = false;
                                });
                              }
                              if (isPlaying) {
                                if (tempPath == null) {
                                  return;
                                }
                                await recordCntrlr.stop();
                                await kOverlayWithAsync(
                                    asyncFunction: () async {
                                  final url = await AuthController.to
                                      .uploadFile(context,
                                          file: tempPath!, path: 'Message');
                                  await File(tempPath!).delete();
                                  tempPath = null;
                                  ChatMessage msg = ChatMessage(
                                    chatMessageStatus: ChatMessageStatus.SENT,
                                    chatMessageType: ChatMessageType.VOICE,
                                    message: msgController.text.trim(),
                                    senderId: LocalStorage.getUserId!,
                                    receiverId:
                                        widget.chatroom.members?.first.id,
                                    chatroomId: widget.chatroom.id,
                                    file: url,
                                    reply_id: cntrlr.replyMessage.value?.id,
                                  );
                                  log("Sending message with replyToMessageId22: ${msg.reply_id}");
                                  Get.find<ChatController>().sendMessage(
                                      msg.toJson(),
                                      msgController: msgController);
                                  cntrlr.clearReplyMessage();
                                });
                                setState(() {
                                  isPlaying = false;
                                });
                              }
                            },
                            icon: const Icon(
                              Icons.send,
                              color: AppColors.white,
                            ),
                          ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<dynamic> chatBottomSheet(BuildContext context) {
    return Get.bottomSheet(
      SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.all(10),
              decoration: const BoxDecoration(
                borderRadius: BorderRadius.all(Radius.circular(10)),
                color: AppColors.white,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    onTap: () async {
                      Get.back();
                      final filePath = await FilePickerUtils.imageSourcePicker(
                          context, ImageSource.camera);
                      if (filePath != null) {
                        Get.to(() => KMediaView(
                              filePath: filePath,
                              reciverId: widget.chatroom.members!.first.id!,
                              chatId: widget.chatroom.id!,
                              type: 'image',
                            ));
                      }
                    },
                    leading: const Icon(Icons.camera_alt_outlined),
                    title: Text('Camera'.tr),
                  ),
                  ListTile(
                    onTap: () async {
                      Get.back();
                      final img = await FilePickerUtils.pickMedia(context);
                      if (img != null) {
                        final mimeType = lookupMimeType(img);
                        final type = mimeType!.split('/')[0];
                        Get.to(() => KMediaView(
                              filePath: img,
                              reciverId: widget.chatroom.members!.first.id!,
                              chatId: widget.chatroom.id!,
                              type: type,
                            ));
                      }
                    },
                    leading: const Icon(Icons.photo_library_outlined),
                    title: Text('Gallery'.tr),
                  ),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 10),
              decoration: const BoxDecoration(
                  borderRadius: BorderRadius.all(Radius.circular(10)),
                  color: AppColors.white),
              child: ListTile(
                onTap: () => Get.back(),
                title: Text('Cancel'.tr),
              ),
            )
          ],
        ),
      ),
      backgroundColor: AppColors.transparent,
      isDismissible: false,
    );
  }
}

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.chatroom,
    required this.controller,
  });

  final ChatMessage message;
  final Chatroom chatroom;
  final ChatMessagesController controller;

  @override
  Widget build(BuildContext context) {
    bool isMe = message.senderId == LocalStorage.getUserId;

    return GestureDetector(
      onLongPress: () {
        if (!controller.selectionMode.value) {
          controller.toggleSelectionMode();
          controller.selectMessage(message.id!);
        }
      },
      onTap: () {
        if (controller.selectionMode.value) {
          controller.selectMessage(message.id!);
        }
      },
      onHorizontalDragEnd: (details) {
        // Detect left-to-right swipe to initiate reply
        if (details.primaryVelocity! > 0) {
          HapticFeedback.mediumImpact(); // Add haptic feedback
          controller.setReplyMessage(message);
        }
      },
      child: Obx(() {
        bool isSelected = controller.selectedMessages.contains(message.id);
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color:
                isSelected ? Colors.blue.withOpacity(0.2) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment:
                isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              // Replied message display
              if (message.reply_id != null)
                Padding(
                  padding: EdgeInsets.only(
                    left: isMe ? 60 : 16,
                    right: isMe ? 16 : 60,
                    top: 2,
                    bottom: 0,
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(8.0),
                    decoration: BoxDecoration(
                      color: isMe
                          ? AppColors.primary.withOpacity(0.3)
                          : Colors.grey.shade200,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(12),
                        topRight: Radius.circular(12),
                        bottomLeft:
                            isMe ? Radius.circular(12) : Radius.circular(0),
                        bottomRight:
                            isMe ? Radius.circular(0) : Radius.circular(12),
                      ),
                      border: Border.all(
                        color: isMe
                            ? AppColors.primary.withOpacity(0.5)
                            : Colors.grey.shade300,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.reply,
                          size: 16,
                          color:
                              isMe ? AppColors.primary : Colors.grey.shade600,
                        ),
                        SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            controller.getMessageContentById(message.reply_id!),
                            style: TextStyle(
                              color: isMe ? AppColors.primary : Colors.black54,
                              fontStyle: FontStyle.italic,
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Main message container
              Container(
                margin: EdgeInsets.only(
                  left: isMe ? 60 : 12,
                  right: isMe ? 12 : 60,
                  top: message.reply_id != null ? 2 : 8,
                  bottom: 2,
                ),
                decoration: BoxDecoration(
                  color: isMe ? AppColors.primary : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                  border:
                      !isMe ? Border.all(color: Colors.grey.shade200) : null,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Media content
                      if (message.file != null)
                        _buildMediaContent(context, message, isMe),

                      // Text message
                      if (message.message != null &&
                          message.message!.isNotEmpty)
                        Padding(
                          padding:
                              EdgeInsets.all(message.file != null ? 8 : 12),
                          child: CustomTextLongPressWidget(
                            message: message.message ?? "***",
                            chatMessage: message,
                            controller: controller,
                            textStyle: Theme.of(context)
                                .textTheme
                                .bodyMedium!
                                .copyWith(
                                  color:
                                      isMe ? AppColors.white : AppColors.black,
                                  fontSize: 15,
                                ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // Timestamp and read status
              Padding(
                padding: EdgeInsets.only(
                  left: isMe ? 0 : 16,
                  right: isMe ? 16 : 0,
                  top: 2,
                  bottom: 4,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      message.createdAt.timeAgo,
                      style: Theme.of(context).textTheme.bodySmall!.copyWith(
                            color: Colors.grey.shade600,
                            fontSize: 11,
                          ),
                    ),
                    if (isMe && message.readBy.isNotEmpty) ...[
                      SizedBox(width: 4),
                      Icon(
                        Icons.done_all,
                        size: 14,
                        color: Colors.blue,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildMediaContent(
      BuildContext context, ChatMessage message, bool isMe) {
    switch (message.chatMessageType) {
      case ChatMessageType.VIDEO:
        return GestureDetector(
          onTap: () => Get.to(() =>
              VideoPlayerScreen(videoUrl: message.file!, isMessage: true)),
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.05),
            ),
            child: VideoThumbnailWidget(videoUrl: message.file!),
          ),
        );

      case ChatMessageType.IMAGE:
        return GestureDetector(
          onTap: () => Get.to(
              () => FullImageView(imgPath: message.file!, isMessage: true)),
          child: Hero(
            tag: message.file!,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: KCachedImage(
                imgPath: message.file!,
                // fit: BoxFit.cover,
              ),
            ),
          ),
        );

      case ChatMessageType.VOICE:
        return Padding(
          padding: const EdgeInsets.all(4.0),
          child: AudioMessageWidget(msg: message),
        );

      default:
        return const SizedBox();
    }
  }
}
