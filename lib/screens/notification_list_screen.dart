import 'package:flutter/material.dart';
import '../services/api_notification_service.dart';
import '../core/theme.dart';
import 'package:intl/intl.dart';
import '../services/notification_service.dart';

class NotificationListScreen extends StatefulWidget {
  const NotificationListScreen({super.key});

  @override
  State<NotificationListScreen> createState() => _NotificationListScreenState();
}

class _NotificationListScreenState extends State<NotificationListScreen> {
  final ApiNotificationService _apiService = ApiNotificationService();
  List<dynamic> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    try {
      final data = await _apiService.getNotifications();
      if (mounted) {
        setState(() {
          _notifications = data;
          _isLoading = false;
        });
      }
    } catch (e, stackTrace) {
      debugPrint("Error loading notifications: $e");
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading notifications: $e')),
        );
      }
    }
  }

  Future<void> _markAsRead(String id, int index) async {
    try {
      await _apiService.markAsRead(id);
      if (mounted) {
        setState(() {
          _notifications[index]['isRead'] = true;
        });
      }
    } catch (e) {
       debugPrint("Error marking as read: $e");
    }
  }

  Future<void> _markAllAsRead() async {
     try {
       await _apiService.markAllAsRead();
       _loadNotifications();
       NotificationService().refreshUnreadCount();
     } catch (e) {
       debugPrint("Error marking all as read: $e");
     }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi'),
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all),
            tooltip: 'Tandai semua sudah dibaca',
            onPressed: _markAllAsRead,
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _notifications.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _loadNotifications,
                  child: ListView.separated(
                    itemCount: _notifications.length,
                    separatorBuilder: (ctx, i) => const Divider(height: 1),
                    itemBuilder: (ctx, i) {
                      final item = _notifications[i];
                      final isRead = item['isRead'] == true;
                      
                      // Parse date
                      final date = DateTime.parse(item['createdAt']).toLocal();
                      final dateStr = DateFormat('dd MMM HH:mm').format(date);

                      return ListTile(
                        tileColor: isRead ? null : AppColors.primaryLight.withOpacity(0.1),
                        leading: CircleAvatar(
                          backgroundColor: isRead ? Colors.grey[200] : AppColors.primaryLight,
                          child: Icon(
                            Icons.notifications,
                            color: isRead ? Colors.grey : AppColors.primary,
                          ),
                        ),
                        title: Text(
                          item['title'],
                          style: TextStyle(
                            fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item['body']),
                            const SizedBox(height: 4),
                            Text(dateStr, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                          ],
                        ),
                        onTap: () {
                          if (!isRead) {
                            _markAsRead(item['id'], i).then((_) {
                               NotificationService().refreshUnreadCount();
                            });
                          }
                          // Handle navigation if data exists
                          // if (item['data'] != null && item['data']['scheduleId'] != null) ...
                        },
                      );
                    },
                  ),
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_off_outlined, size: 64, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text('Tidak ada notifikasi', style: TextStyle(color: Colors.grey[600])),
        ],
      ),
    );
  }
}
