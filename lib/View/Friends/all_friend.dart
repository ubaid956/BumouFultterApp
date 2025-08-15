import 'dart:async';
import 'package:app/Constants/color.dart';
import 'package:app/Controller/friend_controller.dart';
import 'package:app/Data/Local/hive_storage.dart';
import 'package:app/Model/chats/chatroom.dart';
import 'package:app/Model/enums.dart';
import 'package:app/Utils/loading_overlays.dart';
import 'package:app/Utils/navigations.dart';
import 'package:app/Utils/utils.dart';
import 'package:app/View/Chat/message.dart';
import 'package:app/View/Friends/add_friend.dart';
import 'package:app/View/Friends/pending_friend.dart';
import 'package:app/View/Widget/k_net_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

class FriendView extends StatefulWidget {
  const FriendView({super.key});

  @override
  State<FriendView> createState() => _FriendViewState();
}

class _FriendViewState extends State<FriendView> {
  RxBool isLoading = false.obs;
  final TextEditingController _searchController = TextEditingController();
  RxBool _isSearching = false.obs;
  Timer? _debounce;
  String _lastSearchQuery = '';

  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      FriendController.to.getAllFriends(context);
      FriendController.to.getPendingRequest(context);
      FriendController.to.suggestedFriends(context);
    });
    super.initState();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _performSearch(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (query.isNotEmpty && query.length > 1) {
        _isSearching.value = true;
        _lastSearchQuery = query;
        FriendController.to.searchFriends(context, query, reset: true);
      }
    });
  }

  void _clearSearch() {
    _searchController.clear();
    _isSearching.value = false;
    FriendController.to.clearSearchResults();
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<FriendController>(builder: (cntrlr) {
      return DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: Text('Friends'.tr),
            bottom: TabBar(
              dividerColor: AppColors.white,
              labelStyle: Theme.of(context).textTheme.titleMedium,
              padding: const EdgeInsets.all(10),
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  color: AppColors.primary),
              labelColor: AppColors.white,
              unselectedLabelColor: AppColors.black,
              tabs: [
                Tab(text: 'All Friends'.tr),
                Tab(text: 'Pending'.tr),
                Tab(text: 'Add Friends'.tr),
              ],
              indicatorColor: Colors.transparent,
            ),
          ),
          body: TabBarView(
            children: [
              //! Tab BAr View 1 - All Friends
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    // Search field for All Friends
                    TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search Friends'.tr,
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: Obx(() => _isSearching.value
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: _clearSearch,
                              )
                            : const SizedBox.shrink()),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      onChanged: (value) {
                        if (value.isEmpty) {
                          _clearSearch();
                        } else {
                          _performSearch(value);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    // Search results or All friends list
                    Expanded(
                      child: Obx(() => _isSearching.value
                          ? _buildSearchResultsList(cntrlr)
                          : _buildAllFriendsList(cntrlr)),
                    ),
                  ],
                ),
              ),
              //! Tab BAr View 2
              const PendingFriend(),
              //! Tab BAr View 3
              const AddFriendView()
            ],
          ),
        ),
      );
    });
  }

  Widget _buildAllFriendsList(FriendController cntrlr) {
    if (cntrlr.isLoadingMyFriends) {
      return const Center(child: CircularProgressIndicator());
    }

    if (cntrlr.myFriendErrorMsg != null) {
      return Center(child: Text(cntrlr.myFriendErrorMsg!));
    }

    if (cntrlr.myFriends.isEmpty) {
      return SmartRefresher(
        controller: cntrlr.refreshFriendController,
        enablePullDown: true,
        header: const WaterDropHeader(waterDropColor: AppColors.primary),
        onRefresh: cntrlr.onRefresh,
        onLoading: cntrlr.onLoading,
        child: Center(child: Text('No Friends'.tr)),
      );
    }

    return SmartRefresher(
      controller: cntrlr.refreshFriendController,
      enablePullDown: true,
      header: const WaterDropHeader(waterDropColor: AppColors.primary),
      onRefresh: cntrlr.onRefresh,
      onLoading: cntrlr.onLoading,
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: cntrlr.myFriends.length,
        itemBuilder: (context, index) {
          final user = cntrlr.myFriends[index];
          return _buildFriendListTile(user);
        },
      ),
    );
  }

  Widget _buildSearchResultsList(FriendController cntrlr) {
    if (cntrlr.isSearchingFriends) {
      return const Center(child: CircularProgressIndicator());
    }

    if (cntrlr.searchFriendsErrorMsg != null) {
      return Center(child: Text(cntrlr.searchFriendsErrorMsg!));
    }

    if (cntrlr.searchFriendResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search_off, size: 50, color: Colors.grey),
            const SizedBox(height: 16),
            Text('No results found for "$_lastSearchQuery"'.tr),
          ],
        ),
      );
    }

    return NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification scrollInfo) {
        if (scrollInfo.metrics.pixels == scrollInfo.metrics.maxScrollExtent) {
          // At the bottom of the list, load more if available
          if (cntrlr.hasMoreSearchResults && !cntrlr.isSearchingFriends) {
            cntrlr.loadMoreSearchResults(context, _lastSearchQuery);
          }
          return true;
        }
        return false;
      },
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: cntrlr.searchFriendResults.length +
            (cntrlr.hasMoreSearchResults ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == cntrlr.searchFriendResults.length) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(8.0),
                child: CircularProgressIndicator(),
              ),
            );
          }

          final user = cntrlr.searchFriendResults[index];
          return _buildFriendListTile(user);
        },
      ),
    );
  }

  Widget _buildFriendListTile(user) {
    return ListTile(
      onTap: () => navigateToUserDetails(user.id!),
      leading: KCircularCacheImg(
        imgPath: user.profilePicture,
        radius: 50,
        isBorder: user.userType == UserType.student.name ? true : false,
      ),
      title: Text('${user.firstName} ${user.lastName}'),
      subtitle: Text(user.userType ?? ""),
      trailing: PopupMenuButton(
        itemBuilder: (context) => [
          PopupMenuItem(
            value: 'message',
            child: Row(
              children: [
                const Icon(Icons.chat),
                const SizedBox(width: 10),
                Text('Message'.tr),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'remove',
            child: Row(
              children: [
                const Icon(Icons.delete),
                const SizedBox(width: 10),
                Text('Remove'.tr),
              ],
            ),
          ),
        ],
        onSelected: (value) async {
          if (value == 'remove') {
            await kOverlayWithAsync(asyncFunction: () async {
              await FriendController.to.removeFriend(context, id: user.id!);
            });
          } else if (value == 'message') {
            String chatId =
                AppUtils.buildChatroomId(LocalStorage.getUserId!, user.id!);
            Get.to(
              () =>
                  MessageView(chatroom: Chatroom(id: chatId, members: [user])),
              arguments: chatId,
            );
          }
        },
      ),
    );
  }
}
