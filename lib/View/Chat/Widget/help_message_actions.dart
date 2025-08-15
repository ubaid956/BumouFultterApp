import 'package:app/Constants/color.dart';
import 'package:app/Controller/help_message_controller.dart';
import 'package:app/Model/Help/help_model.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class HelpMessageActions extends StatelessWidget {
  final HelpMessage message;
  final HelpMessagesController controller;

  const HelpMessageActions({
    super.key,
    required this.message,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildActionButton(
            icon: Icons.delete_outline,
            label: 'Delete'.tr,
            color: Colors.red,
            onTap: () => _showDeleteConfirmation(context),
          ),
          _buildActionButton(
            icon: Icons.reply,
            label: 'Reply'.tr,
            color: AppColors.primary,
            onTap: () => controller.replyToMessage(message),
          ),
          _buildActionButton(
            icon: Icons.report,
            label: 'Report'.tr,
            color: Colors.orange,
            onTap: () => _showReportDialog(context),
          ),
          _buildActionButton(
            icon: Icons.share,
            label: 'Share'.tr,
            color: Colors.green,
            onTap: () => controller.shareMessage(message),
          ),
          _buildActionButton(
            icon: Icons.copy,
            label: 'Copy'.tr,
            color: Colors.blue,
            onTap: () => controller.copyMessage(message),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 20,
                color: color,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  color: color,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Delete Message'.tr),
          content: Text('Are you sure you want to delete this message?'.tr),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Cancel'.tr),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                controller.deleteMessage(message.id);
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: Text('Delete'.tr),
            ),
          ],
        );
      },
    );
  }

  void _showReportDialog(BuildContext context) {
    final reasonController = TextEditingController();

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Report Message'.tr),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Please provide a reason for reporting this message:'.tr),
              const SizedBox(height: 16),
              TextField(
                controller: reasonController,
                decoration: InputDecoration(
                  hintText: 'Enter reason...'.tr,
                  border: const OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Cancel'.tr),
            ),
            TextButton(
              onPressed: () {
                if (reasonController.text.trim().isNotEmpty) {
                  Navigator.of(context).pop();
                  controller.reportMessage(
                      message.id, reasonController.text.trim());
                } else {
                  // Show error for empty reason
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Please provide a reason for reporting'.tr),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              style: TextButton.styleFrom(foregroundColor: Colors.orange),
              child: Text('Report'.tr),
            ),
          ],
        );
      },
    );
  }
}
