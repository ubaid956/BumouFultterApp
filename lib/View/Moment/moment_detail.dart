import 'package:app/Constants/color.dart';
import 'package:app/Controller/comment_reply_controller.dart';
import 'package:app/Controller/comments_controller.dart';
import 'package:app/Controller/momment_controller.dart';
import 'package:app/Model/moment.dart';
import 'package:app/Utils/datetime.dart';
import 'package:app/Utils/input_utils.dart';
import 'package:app/Utils/loading_overlays.dart';
import 'package:app/View/Moment/Widget/like_button.dart';
import 'package:app/View/Widget/k_net_image.dart';
import 'package:app/View/Widget/overflow.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:video_player/video_player.dart';

class MomentDetail extends StatefulWidget {
  const MomentDetail(
      {super.key, required this.moment, this.isForComment = false});
  final Moment moment;
  final bool isForComment;

  @override
  State<MomentDetail> createState() => _MomentDetailState();
}

class _MomentDetailState extends State<MomentDetail> {
  bool? isLikedMe = false;
  @override
  void initState() {
    Get.put(CommentsController());
    Get.put(CommentReplyController());
    isLikedMe = widget.moment.isLikeByMe;
    super.initState();
  }

  final TextEditingController commentCntrlr = TextEditingController();

  List<Widget> _buildReplies(
      BuildContext context, List<Comment> comments, String parentCommentId) {
    final replies = comments
        .where((comment) =>
            comment.isReply == true &&
            comment.parentCommentId == parentCommentId)
        .toList();

    return replies.map((reply) {
      return Padding(
        padding: const EdgeInsets.only(left: 40.0, top: 8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(left: 20.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Reply indicator line
                  Container(
                    width: 2,
                    height: 30,
                    color: Theme.of(context).primaryColor.withOpacity(0.5),
                    margin: const EdgeInsets.only(right: 8.0),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: KCircularCacheImg(
                        imgPath: reply.user?.profilePicture, radius: 25),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.grey.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${reply.user?.firstName} ${reply.user?.lastName}',
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(reply.createdAt!.timeAgo,
                                  style: Theme.of(context).textTheme.bodySmall),
                              PopupMenuButton<int>(
                                onSelected: (value) async {
                                  if (value == 1) {
                                    // Delete comment action
                                    await kOverlayWithAsync(
                                      asyncFunction: () async {
                                        await CommentsController.to
                                            .deleteComment(
                                          context,
                                          postId: widget.moment.id!,
                                          commentId: reply.id!,
                                        );
                                        CommentsController.to.onCommentRefresh(
                                            widget.moment.id!);
                                      },
                                    );
                                  } else if (value == 2) {
                                    // Report comment action
                                    Get.snackbar("Reported",
                                        "Comment has been reported.");
                                  } else if (value == 3) {
                                    // Reply to comment
                                    CommentReplyController.to.startReply(
                                        reply.id!,
                                        '${reply.user?.firstName} ${reply.user?.lastName}',
                                        widget.moment.id!);
                                  }
                                },
                                itemBuilder: (context) {
                                  return [
                                    PopupMenuItem<int>(
                                      value: 1,
                                      child: Text(
                                        'Delete'.tr,
                                        style: const TextStyle(
                                            color: AppColors.error),
                                      ),
                                    ),
                                    PopupMenuItem<int>(
                                      value: 2,
                                      child: Text('Report'.tr),
                                    ),
                                    PopupMenuItem<int>(
                                      value: 3,
                                      child: Text('Reply'.tr),
                                    ),
                                  ];
                                },
                              ),
                            ],
                          ),
                          Text(reply.text ?? ''),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Reply button for replies (nested replies)
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 16.0, top: 2.0),
                // child: GestureDetector(
                //   onTap: () {
                //     CommentReplyController.to.startReply(
                //         reply.id!,
                //         '${reply.user?.firstName} ${reply.user?.lastName}',
                //         widget.moment.id!);
                //   },
                //   child: Text(
                //     'Reply'.tr,
                //     style: TextStyle(
                //       color: Theme.of(context).primaryColor,
                //       fontSize: 11,
                //       fontWeight: FontWeight.bold,
                //     ),
                //   ),
                // ),
              ),
            ),
            // Potentially handle nested replies here if needed
            // For now we'll just handle one level of replies
          ],
        ),
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => unfocusKeyboard(context),
      child: Scaffold(
        appBar: AppBar(title: Text('Moment'.tr)),
        body: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: KCircularCacheImg(
                          imgPath: widget.moment.user?.profilePicture,
                          radius: 40),
                      title: Text(
                        '${widget.moment.user?.firstName} ${widget.moment.user?.lastName}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      subtitle: Text(
                        widget.moment.user?.userType?.tr ?? '',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      trailing: Text(widget.moment.createdAt.dateTimeString),
                    ),
                    if (widget.moment.text != null)
                      Text(
                        widget.moment.text!,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    if (widget.moment.mediaAttachments != null &&
                        widget.moment.mediaAttachments!.isNotEmpty)
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: widget.moment.mediaAttachments?.length,
                        itemBuilder: (context, index) {
                          final media = widget.moment.mediaAttachments![index];
                          return Column(
                            children: [
                              if (media.type == MediaType.image)
                                KCachedImage(imgPath: media.url),
                              if (media.type == MediaType.video)
                                VideoPlayer(VideoPlayerController.networkUrl(
                                    Uri.parse(media.url!))),
                            ],
                          );
                        },
                      ),
                    // if (widget.moment.imageUrl != null) KCachedImage(imgPath: widget.moment.imageUrl),
                    // if (widget.moment.videoUrl != null)
                    //   VideoPlayer(
                    //     VideoPlayerController.networkUrl(Uri.parse(widget.moment.videoUrl!)),
                    //   ),
                    const SizedBox(height: 10),
                    // Row(crossAxisAlignment: CrossAxisAlignment.start, children: [

                    //   // KCommentBox(moment: widget.moment),
                    // ]),
                    Row(
                      children: [
                        IconButton(
                          style: IconButton.styleFrom(
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            padding: const EdgeInsets.all(1),
                            minimumSize: Size.zero,
                          ),
                          onPressed: () async {
                            await MommentController.to
                                .likePost(context, postId: widget.moment.id!);
                            setState(() {
                              isLikedMe = !isLikedMe!;
                            });
                          },
                          icon: isLikedMe!
                              ? const Icon(Icons.favorite, color: AppColors.red)
                              : const Icon(Icons.favorite_border),
                        ),
                        if (widget.moment.numberOfLikes != 0)
                          KNumbOfLike(moment: widget.moment),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const KOverflowWidget(child: Divider()),
                    const SizedBox(height: 8),
                    // const SizedBox(height: 10),
                    GetBuilder<CommentsController>(builder: (contrlr) {
                      return ListView.separated(
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 10),
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: contrlr.comments.length,
                          itemBuilder: (context, index) {
                            final comment = contrlr.comments[index];

                            // Check if this is a reply
                            if (comment.isReply == true) {
                              // This is a reply, we should find its parent comment and display it under that
                              // But for now, let's skip it in the top-level list
                              // We'll handle replies in their parent comments
                              return const SizedBox.shrink();
                            }

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Parent comment
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 8),
                                      child: KCircularCacheImg(
                                          imgPath: comment.user?.profilePicture,
                                          radius: 35),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color:
                                              AppColors.grey.withOpacity(0.2),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    '${comment.user?.firstName} ${comment.user?.lastName}',
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .titleSmall,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Text(comment.createdAt.timeAgo,
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .bodySmall),
                                                PopupMenuButton<int>(
                                                  onSelected: (value) async {
                                                    if (value == 1) {
                                                      // Delete comment action
                                                      await kOverlayWithAsync(
                                                        asyncFunction:
                                                            () async {
                                                          await CommentsController
                                                              .to
                                                              .deleteComment(
                                                            context,
                                                            postId: widget
                                                                .moment.id!,
                                                            commentId:
                                                                comment.id!,
                                                          );
                                                          contrlr
                                                              .onCommentRefresh(
                                                                  widget.moment
                                                                      .id!);
                                                        },
                                                      );
                                                    } else if (value == 2) {
                                                      // Report comment action
                                                      Get.snackbar("Reported",
                                                          "Comment has been reported.");
                                                    } else if (value == 3) {
                                                      // Reply to comment
                                                      CommentReplyController.to
                                                          .startReply(
                                                              comment.id!,
                                                              '${comment.user?.firstName} ${comment.user?.lastName}',
                                                              widget
                                                                  .moment.id!);
                                                    }
                                                  },
                                                  itemBuilder: (context) {
                                                    return [
                                                      PopupMenuItem<int>(
                                                        value: 1,
                                                        child: Text(
                                                          'Delete'.tr,
                                                          style: const TextStyle(
                                                              color: AppColors
                                                                  .error),
                                                        ),
                                                      ),
                                                      PopupMenuItem<int>(
                                                        value: 2,
                                                        child:
                                                            Text('Report'.tr),
                                                      ),
                                                      PopupMenuItem<int>(
                                                        value: 3,
                                                        child: Text('Reply'.tr),
                                                      ),
                                                    ];
                                                  },
                                                ),
                                              ],
                                            ),
                                            Text(comment.text ?? ''),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                // Reply button outside the popup menu for easier access
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: Padding(
                                    padding: const EdgeInsets.only(
                                        right: 16.0, top: 4.0),
                                    child: GestureDetector(
                                      onTap: () {
                                        CommentReplyController.to.startReply(
                                            comment.id!,
                                            '${comment.user?.firstName} ${comment.user?.lastName}',
                                            widget.moment.id!);
                                      },
                                      child: Text(
                                        'Reply'.tr,
                                        style: TextStyle(
                                          color: Theme.of(context).primaryColor,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                // Display replies to this comment
                                Column(
                                  children: _buildReplies(
                                      context, contrlr.comments, comment.id!),
                                ),
                              ],
                            );
                          });
                    }),
                  ],
                ),
              ),
            ),
            GetBuilder<CommentReplyController>(
              builder: (replyController) {
                // If we're replying to a comment, show a different input field
                if (replyController.replyingToCommentId != null) {
                  return SafeArea(
                    top: false,
                    child: Padding(
                      padding:
                          const EdgeInsets.only(left: 15, right: 15, bottom: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Replying to ${replyController.replyingToUserName}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).primaryColor,
                                ),
                              ),
                              const Spacer(),
                              TextButton(
                                onPressed: () {
                                  replyController.cancelReply();
                                },
                                child: Text('Cancel'.tr),
                              )
                            ],
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller:
                                      replyController.getReplyController(
                                          replyController.replyingToCommentId!),
                                  autofocus: true,
                                  decoration: InputDecoration(
                                    hintText: 'Write a reply...'.tr,
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: () {
                                  final replyText = replyController
                                      .getReplyController(
                                          replyController.replyingToCommentId!)
                                      .text;

                                  if (replyText.isNotEmpty) {
                                    kOverlayWithAsync(asyncFunction: () async {
                                      await replyController.addReply(
                                        context,
                                        postId: widget.moment.id!,
                                        commentId: replyController
                                            .replyingToCommentId!,
                                        replyText: replyText,
                                      );
                                    });
                                  }
                                },
                                icon: const Icon(Icons.send),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                } else {
                  // Regular comment input field (when not replying)
                  return SafeArea(
                    top: false,
                    child: Padding(
                      padding:
                          const EdgeInsets.only(left: 15, right: 15, bottom: 8),
                      child: Row(children: [
                        Expanded(
                          child: TextFormField(
                            autofocus: widget.isForComment,
                            controller: commentCntrlr,
                            decoration: InputDecoration(
                              hintText: 'Add your comment'.tr,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () async {
                            if (commentCntrlr.text.isNotEmpty) {
                              kOverlayWithAsync(asyncFunction: () async {
                                await CommentsController.to.addComment(context,
                                    comment: commentCntrlr.text,
                                    postId: widget.moment.id!);
                                await CommentsController.to
                                    .onCommentRefresh(widget.moment.id!);
                                commentCntrlr.clear();
                              });
                            }
                          },
                          icon: const Icon(Icons.send),
                        ),
                      ]),
                    ),
                  );
                }
              },
            ),
          ],
        ),
        // bottomNavigationBar:
      ),
    );
  }
}
