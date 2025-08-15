import 'dart:developer';

import 'package:flutter_app_badge_control/flutter_app_badge_control.dart';
import 'package:get/get.dart';
import 'package:app/Controller/alert_controller.dart';
import 'package:app/Controller/chats/chat_controller.dart';
import 'package:app/Controller/help_controller.dart';
import 'package:app/Controller/momment_controller.dart';
import 'package:app/Constants/api.dart';
import 'package:app/Data/Network/request_client.dart';
import 'package:dio/dio.dart';

/// A service that manages the app icon badge count by aggregating unread counts
/// from various parts of the application (messages, notifications, moments, etc.)
class BadgeService extends GetxService {
  static BadgeService get to => Get.find();

  // Total badge count across all features
  final RxInt _totalBadgeCount = 0.obs;
  int get totalBadgeCount => _totalBadgeCount.value;

  // Individual counts for different types of unread items
  final RxInt _unreadMessagesCount = 0.obs;
  final RxInt _unreadNotificationsCount = 0.obs;
  final RxInt _unreadMomentsCount = 0.obs;
  final RxInt _unreadHelpCount = 0.obs;

  // Getters for individual counts
  int get unreadMessagesCount => _unreadMessagesCount.value;
  int get unreadNotificationsCount => _unreadNotificationsCount.value;
  int get unreadMomentsCount => _unreadMomentsCount.value;
  int get unreadHelpCount => _unreadHelpCount.value;

  // Flag to track if app badge is supported on the device
  bool _isBadgeSupported = false;

  /// Initialize the service
  /// Returns a Future that completes when initialization is done
  Future<BadgeService> init() async {
    await _checkBadgeSupport();
    _setupControllerListeners();
    await updateBadgeCount();
    return this;
  }

  @override
  void onInit() {
    super.onInit();
    _checkBadgeSupport();

    // Set up refreshing badge count when any relevant controller updates
    _setupControllerListeners();

    // Initial badge count update
    updateBadgeCount();
  }

  /// Checks if the device supports app icon badges
  Future<void> _checkBadgeSupport() async {
    try {
      _isBadgeSupported = await FlutterAppBadgeControl.isAppBadgeSupported();
      log('App badge supported: $_isBadgeSupported');
    } catch (e) {
      log('Error checking badge support: $e');
      _isBadgeSupported = false;
    }
  }

  /// Set up listeners for all controllers to update badge count when data changes
  void _setupControllerListeners() {
    // Listen for alert controller updates
    if (Get.isRegistered<AlertController>()) {
      Get.find<AlertController>().addListener(() {
        _updateNotificationUnreadCount();
      });
    }

    // Listen for chat controller updates
    if (Get.isRegistered<ChatController>()) {
      Get.find<ChatController>().addListener(() {
        _updateChatUnreadCount();
      });
    }

    // Listen for help controller updates
    if (Get.isRegistered<HelpController>()) {
      Get.find<HelpController>().addListener(() {
        _updateHelpUnreadCount();
      });
    }

    // Listen for moment controller updates
    if (Get.isRegistered<MommentController>()) {
      Get.find<MommentController>().addListener(() {
        _fetchMomentUnreadCount();
      });
    }
  }

  /// Updates the total badge count and updates the app icon badge
  Future<void> updateBadgeCount() async {
    // Update all individual counts
    _updateChatUnreadCount();
    _updateNotificationUnreadCount();
    _updateHelpUnreadCount();
    _fetchMomentUnreadCount();
    _fetchUnifiedUnreadCount();
  }

  /// Updates the chat unread count from ChatController
  void _updateChatUnreadCount() {
    if (Get.isRegistered<ChatController>()) {
      final chatController = Get.find<ChatController>();
      int count = 0;
      for (var chatroom in chatController.allChatroom) {
        count += chatroom.unreadCount ?? 0;
      }
      _unreadMessagesCount.value = count;
      _updateTotalBadgeCount();
    }
  }

  /// Updates the notification unread count from AlertController
  void _updateNotificationUnreadCount() {
    if (Get.isRegistered<AlertController>()) {
      _unreadNotificationsCount.value = Get.find<AlertController>().unreadCount;
      _updateTotalBadgeCount();
    }
  }

  /// Updates the help unread count from HelpController
  void _updateHelpUnreadCount() {
    if (Get.isRegistered<HelpController>()) {
      final helpController = Get.find<HelpController>();
      _unreadHelpCount.value = helpController.unreadHelpCount;
      _updateTotalBadgeCount();
    }
  }

  /// Fetch unread moment counts from API
  Future<void> _fetchMomentUnreadCount() async {
    try {
      if (Get.isRegistered<MommentController>()) {
        final momentController = Get.find<MommentController>();
        await momentController.getUnreadMomentsCounts();
        _unreadMomentsCount.value = momentController.totalUnreadCount;
        _updateTotalBadgeCount();
      }
    } catch (e) {
      log('Error fetching moment unread count: $e');
    }
  }

  /// Fetch unified unread count from API
  Future<void> _fetchUnifiedUnreadCount() async {
    try {
      final response = await NetworkClient.get('${Apis.baseUrl}/users/unread-count');
      if (response.statusCode == 200) {
        final data = response.data;
        // Update individual counts
        _unreadNotificationsCount.value = data['notifications'] ?? 0;
        _unreadMessagesCount.value = data['messages'] ?? 0;
        _unreadMomentsCount.value = data['moments'] ?? 0;
        // Update total count
        _totalBadgeCount.value = data['total'] ?? 0;
        // Update the app icon badge
        _updateAppIconBadge();
      }
    } on DioException catch (e) {
      log('Error fetching unified unread count: ${e.message}');
    } catch (e) {
      log('Error fetching unified unread count: $e');
    }
  }

  /// Calculate the total badge count from individual counts
  void _updateTotalBadgeCount() {
    _totalBadgeCount.value = _unreadNotificationsCount.value +
        _unreadMessagesCount.value +
        _unreadMomentsCount.value +
        _unreadHelpCount.value;

    // Update the app icon badge
    _updateAppIconBadge();
  }

  /// Update the app icon badge with the current total count
  Future<void> _updateAppIconBadge() async {
    if (_isBadgeSupported) {
      try {
        if (_totalBadgeCount.value > 0) {
          await FlutterAppBadgeControl.updateBadgeCount(_totalBadgeCount.value);
          log('App badge updated: ${_totalBadgeCount.value}');
        } else {
          await FlutterAppBadgeControl.removeBadge();
          log('App badge removed');
        }
      } catch (e) {
        log('Error updating app badge: $e');
      }
    }
  }

  /// Clear the app icon badge (set to zero)
  Future<void> clearBadge() async {
    if (_isBadgeSupported) {
      try {
        await FlutterAppBadgeControl.removeBadge();
        log('App badge cleared');
      } catch (e) {
        log('Error clearing app badge: $e');
      }
    }
  }

  /// Call this when app comes to foreground to refresh all badge counts
  Future<void> refreshBadgeCount() async {
    log('Refreshing badge count');
    await updateBadgeCount();
  }
}
