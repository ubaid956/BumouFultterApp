import 'dart:convert';
import 'dart:developer';

import 'package:app/Constants/api.dart';
import 'package:app/Controller/auth_controller.dart';
import 'package:app/Data/Network/request_client.dart';
import 'package:app/Model/alert.dart';
import 'package:app/Services/badge_service.dart';
import 'package:dio/dio.dart';
import 'package:get/get.dart' hide Response;

class AlertController extends GetxController {
  static AlertController get to => Get.find();

  // List of alerts
  final RxList<Alert> _alerts = <Alert>[].obs;
  List<Alert> get alerts => _alerts;

  // Count of unread alerts
  final RxInt _unreadCount = 0.obs;
  int get unreadCount => _unreadCount.value;

  // Loading states
  final RxBool _isLoading = false.obs;
  bool get isLoading => _isLoading.value;

  // Pagination metadata
  final RxMap<String, dynamic> _meta = <String, dynamic>{}.obs;
  Map<String, dynamic> get meta => _meta;

  @override
  void onInit() {
    super.onInit();
    getAlerts();
    getUnreadCount();
  }

  // Get all alerts with pagination
  Future<void> getAlerts(
      {int page = 1, int size = 10, bool showLoading = true}) async {
    try {
      if (showLoading) {
        _isLoading.value = true;
      }

      final response = await NetworkClient.get(
        '${Apis.baseUrl}/notifications',
        queryParameters: {
          'page': page,
          'size': size,
        },
      );

      if (response.statusCode == 200) {
        final data = response.data;

        if (page == 1) {
          _alerts.clear();
        }

        final List<Alert> fetchedAlerts = (data['notifications'] as List?)
                ?.map((item) => Alert.fromJson(item))
                ?.toList() ??
            [];

        _alerts.addAll(fetchedAlerts);
        _meta.value = data['meta'] ?? {};
      } else {
        log('Failed to load alerts: ${response.statusCode}');
      }
    } on DioException catch (e) {
      log('DioException getting alerts: ${e.message}');
    } catch (e) {
      log('Error getting alerts: $e');
    } finally {
      _isLoading.value = false;
    }
  }

  // Refresh alerts without showing loading indicator if data exists
  Future<void> refreshAlerts() async {
    // Only show loading indicator if there's no data yet
    await getAlerts(showLoading: _alerts.isEmpty);
    await getUnreadCount();

    // Update app badge count after refreshing alerts
    if (Get.isRegistered<BadgeService>()) {
      Get.find<BadgeService>().updateBadgeCount();
    }
  }

  // Get unread notifications count
  Future<void> getUnreadCount() async {
    try {
      final response = await NetworkClient.get(
        '${Apis.baseUrl}/notifications/unread-count',
      );

      if (response.statusCode == 200) {
        final data = response.data;
        _unreadCount.value = data['count'] ?? 0;

        // Update badge count after getting new unread count
        if (Get.isRegistered<BadgeService>()) {
          Get.find<BadgeService>().updateBadgeCount();
        }
      } else {
        log('Failed to load unread count: ${response.statusCode}');
      }
    } on DioException catch (e) {
      log('DioException getting unread count: ${e.message}');
    } catch (e) {
      log('Error getting unread count: $e');
    }
  }

  // Mark notification as read
  Future<void> markAsRead(String id) async {
    try {
      final response = await NetworkClient.patch(
        '${Apis.baseUrl}/notifications/$id/mark-read',
      );

      if (response.statusCode == 200) {
        // Update the alert in the list
        final index = _alerts.indexWhere((alert) => alert.id == id);
        if (index != -1) {
          final updatedAlert = Alert.fromJson(response.data);
          _alerts[index] = updatedAlert;
          _alerts.refresh();

          // Update unread count
          getUnreadCount();

          // Update app badge count
          if (Get.isRegistered<BadgeService>()) {
            Get.find<BadgeService>().updateBadgeCount();
          }
        }
      } else {
        log('Failed to mark notification as read: ${response.statusCode}');
      }
    } on DioException catch (e) {
      log('DioException marking notification as read: ${e.message}');
    } catch (e) {
      log('Error marking notification as read: $e');
    }
  }

  // Mark all notifications as read
  Future<void> markAllAsRead() async {
    try {
      final response = await NetworkClient.post(
        '${Apis.baseUrl}/notifications/mark-all-read',
      );

      if (response.statusCode == 200) {
        // Update all alerts in the list to read
        for (var i = 0; i < _alerts.length; i++) {
          final alert = _alerts[i];
          _alerts[i] = Alert(
            id: alert.id,
            userId: alert.userId,
            type: alert.type,
            content: alert.content,
            read: true,
            createdAt: alert.createdAt,
            updatedAt: DateTime.now(),
            metadata: alert.metadata,
          );
        }
        _alerts.refresh();

        // Reset unread count
        _unreadCount.value = 0;

        // Update app badge count after marking all as read
        if (Get.isRegistered<BadgeService>()) {
          Get.find<BadgeService>().updateBadgeCount();
        }
      } else {
        log('Failed to mark all notifications as read: ${response.statusCode}');
      }
    } on DioException catch (e) {
      log('DioException marking all notifications as read: ${e.message}');
    } catch (e) {
      log('Error marking all notifications as read: $e');
    }
  }

  // Delete notification
  Future<void> deleteAlert(String id) async {
    try {
      final response = await NetworkClient.delete(
        '${Apis.baseUrl}/notifications/$id',
      );

      if (response.statusCode == 200) {
        // Remove the alert from the list
        _alerts.removeWhere((alert) => alert.id == id);
        _alerts.refresh();

        // Update unread count if needed
        getUnreadCount();
      } else {
        log('Failed to delete notification: ${response.statusCode}');
      }
    } on DioException catch (e) {
      log('DioException deleting notification: ${e.message}');
    } catch (e) {
      log('Error deleting notification: $e');
    }
  }

  // Load more alerts (for pagination)
  Future<void> loadMore() async {
    if (_isLoading.value || !_hasNextPage()) return;

    final nextPage = (_meta['page'] as int) + 1;
    await getAlerts(page: nextPage);
  }

  // Check if there is a next page
  bool _hasNextPage() {
    if (!_meta.containsKey('page') || !_meta.containsKey('totalPages')) {
      return false;
    }

    final currentPage = _meta['page'] as int;
    final totalPages = _meta['totalPages'] as int;

    return currentPage < totalPages;
  }
}
