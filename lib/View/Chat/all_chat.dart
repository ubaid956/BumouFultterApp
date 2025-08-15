import 'package:app/Constants/color.dart';
import 'package:app/Controller/chats/chat_controller.dart';
import 'package:app/Controller/friend_controller.dart';
import 'package:app/Data/Local/hive_storage.dart';
import 'package:app/Model/chats/chat_message.dart';
import 'package:app/Model/chats/chatroom.dart';
import 'package:app/Utils/datetime.dart';
import 'package:app/Utils/loading_overlays.dart';
import 'package:app/View/Chat/Widget/delete_chat_confirmation_dialog.dart';
import 'package:app/View/Chat/message.dart';
import 'package:app/View/Friends/all_friend.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:get/get.dart';

import '../Widget/k_net_image.dart';

class ChatRoomView extends StatefulWidget {
  const ChatRoomView({super.key});

  @override
  State<ChatRoomView> createState() => _ChatRoomViewState();
}

class _ChatRoomViewState extends State<ChatRoomView> with SingleTickerProviderStateMixin {
  // Search functionality
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isSearching = false;
  late AnimationController _animationController;
  late Animation<double> _expandAnimation;

  @override
  void initState() {
    super.initState();
    print("initState() in _ChatRoomViewState is being called!");
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _expandAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    _searchController.addListener(_onSearchChanged);
  }
  @override
  void dispose() {
    _animationController.dispose();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text.trim().toLowerCase();
    });
  }

  void _toggleSearch() {
    setState(() {
      _isSearching = !_isSearching;
      if (_isSearching) {
        _animationController.forward();
      } else {
        _animationController.reverse();
        _searchController.clear(); // Clear search query when closing
      }
    });
  }

  // Filter chatrooms based on search query
  List<Chatroom> _filterChatrooms(List<Chatroom> chatrooms) {
    if (_searchQuery.isEmpty) {
      return chatrooms;
    }

    return chatrooms.where((chatroom) {
      final memberName = "${chatroom.members?.first.firstName} ${chatroom.members?.first.lastName}".toLowerCase();
      return memberName.contains(_searchQuery);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
       title: Row(
          children: [
            GetBuilder<ChatController>(
              id: 'connection',
              assignId: true,
              builder: (cntrlr) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: CircleAvatar(
                    radius: 6,
                    backgroundColor:
                        cntrlr.socket.connected ? Colors.green : Colors.red,
                  ),
                );
              },
            ),
            IntrinsicWidth( // Make "Messages" take its natural width
              child: Padding(
                padding: const EdgeInsets.only(left: 8.0, right: 8.0),
                child: Text(
                  'Messages'.tr,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            Expanded( // Allow the AnimatedSwitcher to take the remaining space
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                layoutBuilder: (currentChild, previousChildren) {
                  return Stack(
                    children: <Widget>[
                      if (previousChildren.isNotEmpty) previousChildren.first,
                      if (currentChild != null) currentChild,
                    ],
                  );
                },
                child: _isSearching
                    ? ConstrainedBox( // Limit the maximum width of the TextField
                        key: const ValueKey<bool>(true),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.6,
                        ),
                        child: TextField(
                          controller: _searchController,
                          style: const TextStyle(fontSize: 16),
                          decoration: InputDecoration(
                            hintText: 'Search'.tr,
                            hintStyle: TextStyle(color: Colors.grey.shade600),
                            prefixIcon: Icon(Icons.search, color: Colors.grey.shade600),
                            suffixIcon: IconButton(
                              icon: Icon(Icons.close, color: Colors.grey.shade600),
                              onPressed: _toggleSearch,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(25.0),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(25.0),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(25.0),
                              borderSide: BorderSide(color: AppColors.primary, width: 2.0),
                            ),
                            filled: true,
                            fillColor: Colors.grey.shade100,
                            contentPadding: const EdgeInsets.symmetric(vertical: 14.0, horizontal: 20.0),
                          ),
                        ),
                      )
                    : SizedBox(
                        key: const ValueKey<bool>(false),
                        width: 48.0,
                        height: 48.0,
                        child: IconButton(
                          icon: const Icon(Icons.search, color: Colors.black),
                          onPressed: _toggleSearch,
                        ),
                      ),
              ),
            ),
          ],
        ),
        centerTitle: false,
        actions: [
          GetBuilder<FriendController>(builder: (cntrlr) {
            return Badge(
              isLabelVisible: cntrlr.myRequest.isNotEmpty,
              label: Text(cntrlr.myRequest.length.toString()),
              child: IconButton(
                onPressed: () => Get.to(() => const FriendView()),
                icon: const Icon(Icons.person_add, color: Colors.black),
              ),
            );
          }),
          IconButton(
            onPressed: () {
              Get.find<ChatController>().getAllChatrooms();
            },
            icon: const Icon(Icons.refresh, color: Colors.black),
          ),
        ],
      ),
      body: Column(
        children: [
          // Animated search bar
          // SizeTransition(
          //   sizeFactor: _expandAnimation,
          //   axisAlignment: 1.0,
          //   child: Padding(
          //     padding: const EdgeInsets.all(12.0),
          //     child: TextField(
          //       controller: _searchController,
          //       style: const TextStyle(fontSize: 16),
          //       decoration: InputDecoration(
          //         hintText: 'Search users'.tr,
          //         hintStyle: TextStyle(color: Colors.grey.shade600),
          //         prefixIcon: Icon(Icons.search, color: Colors.grey.shade600),
          //         suffixIcon: IconButton(
          //           icon: Icon(Icons.clear, color: Colors.grey.shade600),
          //           onPressed: () {
          //             _searchController.clear();
          //           },
          //         ),
          //         border: OutlineInputBorder(
          //           borderRadius: BorderRadius.circular(25.0),
          //           borderSide: BorderSide.none,
          //         ),
          //         enabledBorder: OutlineInputBorder(
          //           borderRadius: BorderRadius.circular(25.0),
          //           borderSide: BorderSide.none,
          //         ),
          //         focusedBorder: OutlineInputBorder(
          //           borderRadius: BorderRadius.circular(25.0),
          //           borderSide: BorderSide(color: AppColors.primary, width: 2.0),
          //         ),
          //         filled: true,
          //         fillColor: Colors.grey.shade100,
          //         contentPadding: const EdgeInsets.symmetric(vertical: 14.0, horizontal: 20.0),
          //       ),
          //     ),
          //   ),
          // ),
          // Chatroom list
          Expanded(
            child: GetBuilder<ChatController>(
              builder: (cntrlr) {
                if (cntrlr.isLoading) {
                  return const Center(child: LoadingWidget());
                }

                if (cntrlr.chatroomErrorMsg != null) {
                  return Center(child: Text(cntrlr.chatroomErrorMsg!));
                }

                if (cntrlr.allChatroom.isEmpty) {
                  return Center(child: Text('No Chatrooms'.tr));
                }

                // Filter chatrooms based on search query
                final filteredChatrooms = _filterChatrooms(cntrlr.allChatroom);

                if (filteredChatrooms.isEmpty && _searchQuery.isNotEmpty) {
                  return Center(child: Text('No results found'.tr));
                }

                return ListView.builder(
                  itemCount: filteredChatrooms.length,
                  itemBuilder: (context, index) {
                    Chatroom chatroom = filteredChatrooms[index];
                    bool isMediaMsg = chatroom.messages != null &&
                        chatroom.messages!.isNotEmpty &&
                        chatroom.messages!.first.chatMessageType !=
                            ChatMessageType.TEXT;
                    bool isDeletedUser = chatroom.members!.first.id == '';
                    return Slidable(
                      key: ValueKey(index),
                      endActionPane: ActionPane(
                        motion: const ScrollMotion(),
                        extentRatio: 0.25,
                        openThreshold: 0.1,
                        children: [
                          SlidableAction(
                            onPressed: (ctx) async {
                              if (await DeleteChatConfirmationDialog
                                  .confirm(context)) {
                                cntrlr.deleteChatRoom(chatroom);
                              }
                            },
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            icon: Icons.delete,
                          ),
                        ],
                      ),
                      child: ListTile(
                        shape: const RoundedRectangleBorder(),
                        leading: Hero(
                          tag: chatroom.id!,
                          child: KCircularCacheImg(
                              imgPath: chatroom
                                  .members!.first.profilePicture,
                              radius: 50),
                        ),
                        title: Text(
                          "${chatroom.members?.first.firstName} ${chatroom.members?.first.lastName}",
                          style: TextStyle(
                              decoration: isDeletedUser
                                  ? TextDecoration.lineThrough
                                  : null),
                        ),
                        subtitle: (chatroom.messages != null &&
                                    chatroom.messages!.isNotEmpty) ||
                                isMediaMsg
                            ? buildRecentMessage(
                                chatroom.messages!.first, isMediaMsg)
                            : Text(
                                'Start Chatting'.tr,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (chatroom.unreadCount != null &&
                                chatroom.unreadCount! > 0)
                              Container(
                                padding: const EdgeInsets.all(5),
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  chatroom.unreadCount.toString(),
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12),
                                ),
                              ),
                            Text(chatroom.updatedAt.timeAgo),
                          ],
                        ),
                        onTap: () => Get.to(
                          () => MessageView(chatroom: chatroom),
                          arguments: chatroom.id,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget buildRecentMessage(ChatMessage message, bool isMediaMessage) {
    bool isMyMessage = message.senderId == LocalStorage.getUserId;
    String messageText = isMediaMessage
        ? isMyMessage
            ? 'you sent a '.tr +
                message.chatMessageType!.toShortString.tr +
                ' message'.tr
            : "you received a ".tr +
                message.chatMessageType!.toShortString.tr +
                ' message'.tr
        : message.message!;
    return Row(
      children: [
        if (isMyMessage)
          const Icon(
            Icons.done,
            size: 15,
            color: AppColors.blue,
          ),
        const SizedBox(width: 3),
        Expanded(
          child: Text(
            messageText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}