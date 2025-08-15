import 'dart:async';
import 'dart:convert';

import 'package:app/Controller/alert_controller.dart';
import 'package:app/Model/alert.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:timezone/data/latest.dart' as tz;

// // this will be used for notification id, So you can update your custom notification with this id.
const notificationId = 888;

class NotificationsService {
  final FlutterLocalNotificationsPlugin localNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Future<void> initialize() async {
    tz.initializeTimeZones();

    await localNotificationsPlugin.initialize(
      InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestSoundPermission: true,
          requestBadgePermission: true,
          requestAlertPermission: true,
        ),
      ),
      onDidReceiveNotificationResponse: (message) async {
        print("Notification tapped: $message");
        _handleNotificationTap(message.payload);
      },
    );
  }

  Future<void> show(Map<String, dynamic> message) async {
    // Extract title and body from the incoming Aliyun Push message payload
    String title = message['title'] ?? 'New Notification';
    String body = message['content'] ?? 'You have received a new message';
    String type = message['type'] ?? 'GENERAL';
    
    // Generate a unique notification ID to avoid overwriting existing notifications
    int uniqueId = DateTime.now().millisecondsSinceEpoch.remainder(100000);
    
    // Store notification data for handling when tapped
    String payload = json.encode(message);
    
    // Process the notification in the AlertController if it's available
    _processNotificationForAlerts(message);

    await localNotificationsPlugin.show(
      uniqueId,
      title,
      body,
      NotificationDetails(
        android: const AndroidNotificationDetails(
          'channel_id_4',
          'Full Screen Channel',
          channelDescription: 'This is used for important notifications',
          priority: Priority.high,
          importance: Importance.high,
          fullScreenIntent: true,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
        ),
      ),
      payload: payload,
    );
  }
  
  void _handleNotificationTap(String? payload) {
    if (payload == null) return;
    
    try {
      final Map<String, dynamic> data = json.decode(payload);
      
      // If AlertController is initialized, mark notification as read
      if (Get.isRegistered<AlertController>() && data.containsKey('id')) {
        final alertController = Get.find<AlertController>();
        alertController.markAsRead(data['id']);
      }
      
      // Navigate based on notification type
      if (data['type'] == 'MOMENT' && data['metadata'] != null) {
        // Navigate to moment detail page
        // Implementation depends on app's navigation structure
      } else if (data['type'] == 'MESSAGE' && data['metadata'] != null) {
        // Navigate to specific chat
        // Implementation depends on app's navigation structure
      } else if (data['type'] == 'FRIENDSHIP' && data['metadata'] != null) {
        // Navigate to friendship section
        // Implementation depends on app's navigation structure
      }
    } catch (e) {
      debugPrint('Error handling notification tap: $e');
    }
  }
  
  void _processNotificationForAlerts(Map<String, dynamic> message) {
    try {
      if (!Get.isRegistered<AlertController>()) {
        debugPrint('AlertController not registered yet');
        return;
      }
      
      final alertController = Get.find<AlertController>();
      
      // Force a refresh of alerts and unread count
      alertController.getAlerts();
      alertController.getUnreadCount();
    } catch (e) {
      debugPrint('Error processing notification for alerts: $e');
    }
  }
}
