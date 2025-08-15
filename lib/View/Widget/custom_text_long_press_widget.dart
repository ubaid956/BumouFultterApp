// ignore_for_file: must_be_immutable

import 'package:app/Constants/api.dart';
import 'package:app/Controller/chats/chat_messages_controller.dart';
import 'package:app/Data/Network/request_client.dart';
import 'package:app/Model/chats/chat_message.dart';
import 'package:app/Utils/loading_overlays.dart';
import 'package:app/Utils/logging.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:selectable_autolink_text/selectable_autolink_text.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class CustomTextLongPressWidget extends StatelessWidget {
  String? message;
  TextStyle? textStyle;
  ChatMessage? chatMessage;
  ChatMessagesController? controller;
  
  CustomTextLongPressWidget({
    super.key, 
    this.message, 
    this.textStyle, 
    this.chatMessage,
    this.controller
  });

  // Direct API call to delete a message
  Future<void> deleteMessageDirectly(String messageId) async {
    try {
      await kOverlayWithAsync(asyncFunction: () async {
        final response = await NetworkClient.delete('${Apis.messages}/$messageId');
        Logger.message("Delete message direct API call: ${response.statusCode}");
        
        if (response.statusCode == 200) {
          // Successfully deleted
          // Remove from controller's list if controller exists
          if (controller != null) {
            controller!.allMessages.removeWhere((msg) => msg.id == messageId);
            controller!.update(); // Update the UI
          }
        } else {
          // Handle non-200 responses
          String errorMsg = "Failed to delete message";
          if (response.data != null && response.data['message'] != null) {
            errorMsg = response.data['message'];
          }
          if (response.statusCode == 403) {
            errorMsg = "You do not have permission to delete this message";
          }
          Get.snackbar(
            "Error",
            errorMsg,
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.red.withOpacity(0.8),
            colorText: Colors.white,
            duration: Duration(seconds: 3),
          );
          Logger.error("Delete message failed with status: ${response.statusCode}, message: $errorMsg");
        }
      });
    } on DioException catch (e) {
      // Handle Dio exceptions
      String errorMsg = "Failed to delete message";
      if (e.response != null && e.response!.data != null) {
        if (e.response!.data['message'] != null) {
          errorMsg = e.response!.data['message'];
        }
      }
      if (e.response != null && e.response!.statusCode == 403) {
        errorMsg = "You do not have permission to delete this message";
      }
      Get.snackbar(
        "Error",
        errorMsg,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
        duration: Duration(seconds: 3),
      );
      Logger.error("Delete message exception: $errorMsg");
    } catch (e) {
      Get.snackbar(
        "Error",
        "Failed to delete message",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
        duration: Duration(seconds: 3),
      );
      Logger.error("Delete message error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return SelectableAutoLinkText(message ?? "***",
        linkStyle: const TextStyle(color: Colors.blueAccent),
        highlightedLinkStyle: TextStyle(
          color: Colors.blueAccent,
          backgroundColor: Colors.blueAccent.withAlpha(0x33),
        ),
        onTap: (url) => launchUrl(Uri.parse(url)),
        onLongPress: (url) => Share.share(url),
        contextMenuBuilder: (context, editableTextState) {
          final TextEditingValue value = editableTextState.textEditingValue;
          final List<ContextMenuButtonItem> buttonItems = [];
          buttonItems.insertAll(
            0,
            [
              // Reply option
              if (chatMessage != null && controller != null)
                ContextMenuButtonItem(
                  label: '回复',
                  onPressed: () {
                    // Set reply message
                    controller!.setReplyMessage(chatMessage!);
                  },
                ),
              // Delete option
              if (chatMessage != null)
                ContextMenuButtonItem(
                  label: '删除',
                  onPressed: () {
                    // Make sure we have a valid message ID
                    if (chatMessage != null && chatMessage!.id != null) {
                      // Use direct API call instead of controller method
                      deleteMessageDirectly(chatMessage!.id!);
                    }
                  },
                ),
              ContextMenuButtonItem(
                label: '举报',
                onPressed: () {
                  // Implement your logic for handling "举报" here
                  // This example shows a simple dialog
                  showDialog(
                    context: context,
                    builder: (BuildContext context) {
                      return AlertDialog(
                        title: const Text('举报'),
                        content: const Text('您确定要举报此内容吗？'),
                        actions: [
                          TextButton(
                            onPressed: () {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('内容已举报.'),
                                ),
                              );
                            },
                            child: Text('取消'),
                          ),
                          TextButton(
                            onPressed: () {
                              // Add your actual reporting logic here
                              Navigator.pop(context);
                            },
                            child: Text('确定'),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
              ContextMenuButtonItem(
                label: '复制',
                onPressed: () {
                  if (value.selection.baseOffset !=
                      value.selection.extentOffset) {
                    final selectedText = value.selection.baseOffset !=
                            value.selection.extentOffset
                        ? value.text.substring(value.selection.baseOffset,
                            value.selection.extentOffset)
                        : '';
                    final clipboard = ClipboardData(text: selectedText);
                    Clipboard.setData(clipboard);
                  }
                  //   editableTextState.selectAll(SelectionChangedCause.forcePress);
                  // // Access the selected text and copy it to clipboard
                  // final clipboard = ClipboardData(text: value.text);
                  // Clipboard.setData(clipboard);
                },
              ),
              ContextMenuButtonItem(
                label: '分享',
                onPressed: () {
                  // Share the selected text (replace with your sharing logic)
                  final textToShare = value.text;
                  Share.share(textToShare);
                },
              ),
            ],
          );
          return AdaptiveTextSelectionToolbar.buttonItems(
            anchors: editableTextState.contextMenuAnchors,
            buttonItems: buttonItems,
          );
        },
        style: textStyle);
  }
}
