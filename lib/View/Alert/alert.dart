import 'package:app/Constants/color.dart';
import 'package:app/Controller/alert_controller.dart';
import 'package:app/Model/alert.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:timeago/timeago.dart' as timeago;

class AlertView extends StatefulWidget {
  const AlertView({super.key});

  @override
  State<AlertView> createState() => _AlertViewState();
}

class _AlertViewState extends State<AlertView> with AutomaticKeepAliveClientMixin, WidgetsBindingObserver {
  final AlertController _alertController = Get.find<AlertController>();
  final ScrollController _scrollController = ScrollController();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_scrollListener);
    WidgetsBinding.instance.addObserver(this);
    
    // Refresh data when view is first created
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _alertController.refreshAlerts();
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_scrollListener);
    _scrollController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
  
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Refresh data when app is resumed
      _alertController.refreshAlerts();
    }
  }

  void _scrollListener() {
    if (_scrollController.position.pixels == _scrollController.position.maxScrollExtent) {
      _alertController.loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text('Alerts'.tr, style: const TextStyle(color: AppColors.black)),
        actions: [
          Obx(() {
            if (_alertController.unreadCount > 0) {
              return TextButton(
                onPressed: () => _alertController.markAllAsRead(),
                child: Text('Mark all as read'.tr, 
                  style: const TextStyle(color: AppColors.primary)),
              );
            }
            return const SizedBox.shrink();
          }),
        ],
      ),
      body: Obx(() {
        if (_alertController.isLoading && _alertController.alerts.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (_alertController.alerts.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.notifications_off_outlined, size: 64, color: Colors.grey),
                const SizedBox(height: 16),
                Text('No notifications yet'.tr, 
                  style: const TextStyle(fontSize: 16, color: Colors.grey)),
              ],
            ),
          );
        }
        
        return RefreshIndicator(
          onRefresh: () async {
            await _alertController.getAlerts();
            await _alertController.getUnreadCount();
          },
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.all(8),
            itemCount: _alertController.alerts.length + (_alertController.isLoading ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == _alertController.alerts.length) {
                return const Center(child: Padding(
                  padding: EdgeInsets.all(8.0),
                  child: CircularProgressIndicator(),
                ));
              }
              
              return _buildNotificationItem(_alertController.alerts[index]);
            },
          ),
        );
      }),
    );
  }

  Widget _buildNotificationItem(Alert alert) {
    final IconData iconData = _getIconForType(alert.type);
    final Color iconColor = _getColorForType(alert.type);
    
    return Dismissible(
      key: Key(alert.id),
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      direction: DismissDirection.endToStart,
      confirmDismiss: (direction) async {
        return await showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: Text('Delete Notification'.tr),
              content: Text('Are you sure you want to delete this notification?'.tr),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text('Cancel'.tr),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: Text('Delete'.tr),
                ),
              ],
            );
          },
        );
      },
      onDismissed: (direction) {
        _alertController.deleteAlert(alert.id);
      },
      child: InkWell(
        onTap: () {
          if (!alert.read) {
            _alertController.markAsRead(alert.id);
          }
          _handleAlertTap(alert);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          decoration: BoxDecoration(
            color: alert.read ? Colors.white : Colors.grey[50],
            border: Border(
              bottom: BorderSide(color: Colors.grey[200]!, width: 1),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(iconData, color: iconColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      alert.content,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: alert.read ? FontWeight.normal : FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      timeago.format(alert.createdAt),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              if (!alert.read)
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getIconForType(String type) {
    switch (type) {
      case 'MOMENT':
        return Icons.photo;
      case 'MESSAGE':
        return Icons.message;
      case 'FRIENDSHIP':
        return Icons.people;
      case 'GENERAL':
      default:
        return Icons.notifications;
    }
  }

  Color _getColorForType(String type) {
    switch (type) {
      case 'MOMENT':
        return Colors.purple;
      case 'MESSAGE':
        return Colors.blue;
      case 'FRIENDSHIP':
        return Colors.green;
      case 'GENERAL':
      default:
        return AppColors.primary;
    }
  }

  void _handleAlertTap(Alert alert) {
    // Handle navigation based on notification type and metadata
    if (alert.type == 'MOMENT' && alert.metadata != null) {
      if (alert.metadata!['type'] == 'comment' || alert.metadata!['type'] == 'reply') {
        // Navigate to the specific post with the comment
        final String postId = alert.metadata!['postId'];
        // Implementation depends on your app's navigation structure
        // Get.toNamed('/moments/details', arguments: {'postId': postId});
      }
    } else if (alert.type == 'MESSAGE' && alert.metadata != null) {
      // Navigate to the specific chat
      // Implementation depends on your app's navigation structure
    } else if (alert.type == 'FRIENDSHIP' && alert.metadata != null) {
      // Navigate to the friendship section
      // Implementation depends on your app's navigation structure
    }
  }
}
