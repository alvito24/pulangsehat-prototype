import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../services/api_notification_service.dart';
import '../services/notification_service.dart';
import '../core/theme.dart';
import '../utils/snackbar_utils.dart';

class NotificationListScreen extends StatefulWidget {
  const NotificationListScreen({super.key});

  @override
  State<NotificationListScreen> createState() => _NotificationListScreenState();
}

class _NotificationListScreenState extends State<NotificationListScreen> {
  final ApiNotificationService _apiService = ApiNotificationService();
  List<dynamic> _notifications = [];
  List<dynamic> _filteredNotifications = [];
  bool _isLoading = true;
  String _selectedFilter = 'Semua'; // Semua, Hari Ini, Kemarin, Minggu Ini

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() => _isLoading = true);

    try {
      final data = await _apiService.getNotifications();
      if (mounted) {
        setState(() {
          _notifications = data;
          _applyFilter();
          _isLoading = false;
        });
      }
    } catch (e, stackTrace) {
      debugPrint("Error loading notifications: $e");
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        setState(() => _isLoading = false);
        SnackBarUtils.showError(context, 'Error loading notifications: $e');
      }
    }
  }

  void _applyFilter() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final weekAgo = today.subtract(const Duration(days: 7));

    setState(() {
      if (_selectedFilter == 'Semua') {
        _filteredNotifications = _notifications;
      } else if (_selectedFilter == 'Hari Ini') {
        _filteredNotifications = _notifications.where((n) {
          final date = DateTime.parse(n['createdAt']).toLocal();
          return date.isAfter(today);
        }).toList();
      } else if (_selectedFilter == 'Kemarin') {
        _filteredNotifications = _notifications.where((n) {
          final date = DateTime.parse(n['createdAt']).toLocal();
          return date.isAfter(yesterday) && date.isBefore(today);
        }).toList();
      } else if (_selectedFilter == 'Minggu Ini') {
        _filteredNotifications = _notifications.where((n) {
          final date = DateTime.parse(n['createdAt']).toLocal();
          return date.isAfter(weekAgo);
        }).toList();
      }
    });
  }

  Future<void> _markAsRead(String id, int index) async {
    try {
      await _apiService.markAsRead(id);
      if (mounted) {
        setState(() {
          _notifications[index]['isRead'] = true;
        });
        // Refresh unread count badge
        NotificationService().refreshUnreadCount();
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

      if (mounted) {
        SnackBarUtils.showSuccess(
          context,
          'Semua notifikasi ditandai sudah dibaca',
          duration: const Duration(seconds: 2),
        );
      }
    } catch (e) {
      debugPrint("Error marking all as read: $e");
    }
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Filter Notifikasi',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildFilterOption('Semua'),
            _buildFilterOption('Hari Ini'),
            _buildFilterOption('Kemarin'),
            _buildFilterOption('Minggu Ini'),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterOption(String filter) {
    final isSelected = _selectedFilter == filter;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedFilter = filter;
          _applyFilter();
        });
        Navigator.pop(context);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryLight : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? AppColors.primary : Colors.grey[300]!,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            if (isSelected)
              const Icon(
                Icons.check_circle,
                color: AppColors.primary,
                size: 20,
              ),
            if (isSelected) const SizedBox(width: 8),
            Text(
              filter,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 15,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? AppColors.primary : AppColors.darkAccent,
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getNotificationIcon(String? type) {
    switch (type) {
      case 'medication_reminder':
        return Icons.medication_outlined;
      case 'medication_missed':
        return Icons.warning_amber_rounded;
      case 'medication_completed':
        return Icons.check_circle_outline;
      case 'low_stock':
        return Icons.inventory_2_outlined;
      default:
        return Icons.notifications_outlined;
    }
  }

  Color _getNotificationColor(String? type, bool isRead) {
    if (isRead) return Colors.grey;

    switch (type) {
      case 'medication_missed':
        return AppColors.error;
      case 'medication_completed':
        return AppColors.success;
      case 'low_stock':
        return Colors.orange;
      default:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Notifikasi',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list_rounded),
            tooltip: 'Filter',
            onPressed: _showFilterDialog,
          ),
          if (_filteredNotifications.any((n) => n['isRead'] != true))
            IconButton(
              icon: const Icon(Icons.done_all_rounded),
              tooltip: 'Tandai semua sudah dibaca',
              onPressed: _markAllAsRead,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _notifications.isEmpty
          ? _buildEmptyState()
          : Column(
              children: [
                // Filter Chips
                if (_notifications.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    color: Colors.white,
                    child: Row(
                      children: [
                        Text(
                          'Filter: ',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _buildFilterChip('Semua'),
                                const SizedBox(width: 8),
                                _buildFilterChip('Hari Ini'),
                                const SizedBox(width: 8),
                                _buildFilterChip('Kemarin'),
                                const SizedBox(width: 8),
                                _buildFilterChip('Minggu Ini'),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Notification List
                Expanded(
                  child: _filteredNotifications.isEmpty
                      ? _buildEmptyFilterState()
                      : RefreshIndicator(
                          onRefresh: _loadNotifications,
                          color: AppColors.primary,
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            itemCount: _filteredNotifications.length,
                            itemBuilder: (ctx, i) {
                              final item = _filteredNotifications[i];
                              final isRead = item['isRead'] == true;
                              final type = item['type'] as String?;

                              // Parse date
                              final date = DateTime.parse(
                                item['createdAt'],
                              ).toLocal();
                              final dateStr = DateFormat(
                                'dd MMM HH:mm',
                              ).format(date);

                              return Container(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isRead
                                        ? Colors.grey[200]!
                                        : AppColors.primary.withValues(
                                            alpha: 0.2,
                                          ),
                                    width: isRead ? 1 : 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.04,
                                      ),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: InkWell(
                                  onTap: () {
                                    if (!isRead) {
                                      _markAsRead(item['id'], i);
                                    }
                                  },
                                  borderRadius: BorderRadius.circular(12),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        // Icon
                                        Container(
                                          width: 44,
                                          height: 44,
                                          decoration: BoxDecoration(
                                            color: _getNotificationColor(
                                              type,
                                              isRead,
                                            ).withValues(alpha: 0.1),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            _getNotificationIcon(type),
                                            color: _getNotificationColor(
                                              type,
                                              isRead,
                                            ),
                                            size: 22,
                                          ),
                                        ),
                                        const SizedBox(width: 12),

                                        // Content
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item['title'],
                                                style:
                                                    GoogleFonts.plusJakartaSans(
                                                      fontSize: 15,
                                                      fontWeight: isRead
                                                          ? FontWeight.w500
                                                          : FontWeight.bold,
                                                      color:
                                                          AppColors.darkAccent,
                                                    ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                item['body'],
                                                style:
                                                    GoogleFonts.plusJakartaSans(
                                                      fontSize: 14,
                                                      color: AppColors
                                                          .textSecondary,
                                                      height: 1.4,
                                                    ),
                                              ),
                                              const SizedBox(height: 8),
                                              Text(
                                                dateStr,
                                                style:
                                                    GoogleFonts.plusJakartaSans(
                                                      fontSize: 12,
                                                      color: Colors.grey[500],
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),

                                        // Unread indicator
                                        if (!isRead)
                                          Container(
                                            width: 10,
                                            height: 10,
                                            margin: const EdgeInsets.only(
                                              top: 4,
                                              left: 8,
                                            ),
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
                            },
                          ),
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_off_outlined,
            size: 80,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 16),
          Text(
            'Tidak ada notifikasi',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Notifikasi akan muncul di sini',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyFilterState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.filter_list_off_rounded,
            size: 80,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 16),
          Text(
            'Tidak ada notifikasi',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'untuk filter "$_selectedFilter"',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _selectedFilter == label;
    return FilterChip(
      label: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: isSelected ? Colors.white : AppColors.darkAccent,
        ),
      ),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _selectedFilter = label;
          _applyFilter();
        });
      },
      backgroundColor: Colors.grey[100],
      selectedColor: AppColors.primary,
      checkmarkColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? AppColors.primary : Colors.grey[300]!,
          width: 1,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    );
  }
}
