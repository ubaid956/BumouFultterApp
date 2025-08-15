import 'package:app/Controller/auth_controller.dart';
import 'package:app/Controller/comments_controller.dart';
import 'package:app/Controller/momment_controller.dart';
import 'package:app/Model/comment_reply.dart';
import 'package:app/Model/moment.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../Constants/api.dart';
import '../Data/Network/request_client.dart';
import '../Utils/comon.dart';
import '../Utils/logging.dart';

class CommentReplyController extends GetxController {
  static CommentReplyController get to => Get.find();

  // Track which comment is being replied to
  String? replyingToCommentId;
  String? replyingToUserName;
  
  // Map to track replies being composed for various comments
  final Map<String, TextEditingController> replyControllers = {};
  
  // Reference to the current post ID
  String? currentPostId;

  void startReply(String commentId, String userName, String postId) {
    replyingToCommentId = commentId;
    replyingToUserName = userName;
    currentPostId = postId;
    
    // Create a text controller for this comment if it doesn't exist
    if (!replyControllers.containsKey(commentId)) {
      replyControllers[commentId] = TextEditingController();
    }
    
    update();
  }

  void cancelReply() {
    replyingToCommentId = null;
    replyingToUserName = null;
    update();
  }
  
  TextEditingController getReplyController(String commentId) {
    if (!replyControllers.containsKey(commentId)) {
      replyControllers[commentId] = TextEditingController();
    }
    return replyControllers[commentId]!;
  }
  
  // Add a reply to a comment
  Future<void> addReply(BuildContext context, {
    required String postId,
    required String commentId,
    required String replyText
  }) async {
    try {
      // Call the API to add reply
      var response = await NetworkClient.post(
        '${Apis.moments}/$postId/comment/$commentId/reply',
        data: {
          "reply": replyText,
          "parentCommentId": commentId
        },
      );
      
      Logger.message('Add Reply Response: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        // Clear the reply text controller
        if (replyControllers.containsKey(commentId)) {
          replyControllers[commentId]!.clear();
        }
        
        // Reset the replying state
        replyingToCommentId = null;
        replyingToUserName = null;
        
        // Refresh comments to show the new reply
        await CommentsController.to.onCommentRefresh(postId);
        
        // Show success message
        Get.snackbar("Success", "Reply added successfully");
        
        update();
      } else {
        Get.snackbar("Failed", response.data['message'] ?? "Failed to add reply");
      }
    } on DioException catch (e) {
      if (context.mounted) Common.showDioErrorDialog(context, e: e);
    } catch (error) {
      Logger.message('Error: $error');
      Get.snackbar("Failed", error.toString());
    }
  }

  @override
  void onClose() {
    // Dispose all text controllers
    for (var controller in replyControllers.values) {
      controller.dispose();
    }
    super.onClose();
  }
}
