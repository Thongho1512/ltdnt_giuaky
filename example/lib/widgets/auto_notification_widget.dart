import 'package:flutter/material.dart';
import 'package:smart_edge_alert/smart_edge_alert.dart';
import '../services/firestore_service.dart';
import '../models/notification_model.dart';

/// Widget tự động hiển thị thông báo từ Firestore
class AutoNotificationWidget extends StatefulWidget {
  final Widget child;
  final Duration checkInterval;
  final bool showOnStart;

  const AutoNotificationWidget({
    super.key,
    required this.child,
    this.checkInterval = const Duration(seconds: 30),
    this.showOnStart = true,
  });

  @override
  State<AutoNotificationWidget> createState() => _AutoNotificationWidgetState();
}

class _AutoNotificationWidgetState extends State<AutoNotificationWidget> {
  final FirestoreService _firestoreService = FirestoreService();
  String? _lastNotificationId;

  @override
  void initState() {
    super.initState();

    if (widget.showOnStart) {
      // Hiển thị thông báo khi mở app
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showLatestNotification();
      });
    }

    // Lắng nghe thông báo mới từ Firestore
    _listenToNotifications();
  }

  /// Lắng nghe thông báo mới từ Firestore realtime
  void _listenToNotifications() {
    _firestoreService.getActiveNotificationsStream().listen((notifications) {
      if (notifications.isNotEmpty && mounted) {
        final latestNotif = notifications.first;

        // Chỉ hiển thị nếu là thông báo mới
        if (_lastNotificationId != latestNotif.id) {
          _lastNotificationId = latestNotif.id;
          _showNotification(latestNotif);
        }
      }
    });
  }

  /// Hiển thị thông báo mới nhất
  void _showLatestNotification() async {
    final notification = await _firestoreService.getLatestNotification();
    if (notification != null && mounted) {
      _lastNotificationId = notification.id;
      _showNotification(notification);
    }
  }

  /// Hiển thị thông báo
  void _showNotification(NotificationModel notification) {
    // Delay một chút để đảm bảo context đã sẵn sàng
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        SmartEdgeAlert.show(
          context,
          title: notification.title,
          description: notification.description,
          icon: notification.getIconData(),
          backgroundColor: notification.getBackgroundColor(),
          gravity: notification.getGravity(),
          closeButtonColor: Colors.white,
          duration: notification.duration ?? SmartEdgeAlert.lengthLong,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
