import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:logger/logger.dart';
import '../models/notification_model.dart';

/// Service để quản lý thông báo trong Firestore
class FirestoreService {
  static final FirestoreService _instance = FirestoreService._internal();
  factory FirestoreService() => _instance;
  FirestoreService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final Logger _logger = Logger(
    printer: PrettyPrinter(
      methodCount: 1,
      errorMethodCount: 5,
      lineLength: 80,
      colors: true,
      printEmojis: true,
    ),
  );

  CollectionReference get _notificationsCollection =>
      _firestore.collection('notifications');

  /// Lấy tất cả thông báo đang active (Stream - realtime)
  /// ✅ Chỉ dùng 1 where + 1 orderBy để tránh cần composite index
  Stream<List<NotificationModel>> getActiveNotificationsStream() {
    return _notificationsCollection
        .where('isActive', isEqualTo: true)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .timeout(
          const Duration(seconds: 10),
          onTimeout: (sink) {
            _logger.e('Stream timeout - no response from Firestore');
            sink.add(
              null as QuerySnapshot<Object?>,
            ); // Trả về empty để không crash
          },
        )
        .handleError((error) {
          _logger.e('Stream error: $error');
          return Stream.value(null as QuerySnapshot<Object?>);
        })
        .map((snapshot) {
          if (snapshot == null || snapshot.docs.isEmpty) {
            _logger.w('No notifications found or timeout occurred');
            return <NotificationModel>[];
          }

          final notifications = snapshot.docs
              .map((doc) => NotificationModel.fromFirestore(doc))
              .toList();

          // Sort lại theo priority trong memory thay vì Firestore
          notifications.sort((a, b) {
            final priorityCompare = (b.priority ?? 0).compareTo(
              a.priority ?? 0,
            );
            if (priorityCompare != 0) return priorityCompare;

            // Nếu priority bằng nhau, sort theo timestamp
            return (b.timestamp ?? DateTime.now()).compareTo(
              a.timestamp ?? DateTime.now(),
            );
          });

          _logger.i(
            'Loaded ${notifications.length} notifications successfully',
          );
          return notifications;
        });
  }

  /// Lấy tất cả thông báo đang active (Future - một lần)
  Future<List<NotificationModel>> getActiveNotifications() async {
    try {
      final snapshot = await _notificationsCollection
          .where('isActive', isEqualTo: true)
          .orderBy('timestamp', descending: true)
          .get();

      final notifications = snapshot.docs
          .map((doc) => NotificationModel.fromFirestore(doc))
          .toList();

      // Sort theo priority trong memory
      notifications.sort((a, b) {
        final priorityCompare = (b.priority ?? 0).compareTo(a.priority ?? 0);
        if (priorityCompare != 0) return priorityCompare;
        return (b.timestamp ?? DateTime.now()).compareTo(
          a.timestamp ?? DateTime.now(),
        );
      });

      return notifications;
    } catch (e, stack) {
      _logger.e('Error getting notifications', error: e, stackTrace: stack);
      return [];
    }
  }

  /// Lấy một thông báo theo ID
  Future<NotificationModel?> getNotificationById(String id) async {
    try {
      final doc = await _notificationsCollection.doc(id).get();
      if (doc.exists) return NotificationModel.fromFirestore(doc);
      return null;
    } catch (e, stack) {
      _logger.e(
        'Error getting notification by ID',
        error: e,
        stackTrace: stack,
      );
      return null;
    }
  }

  /// Lấy thông báo có priority cao nhất
  Future<NotificationModel?> getHighestPriorityNotification() async {
    try {
      final notifications = await getActiveNotifications();
      if (notifications.isEmpty) return null;

      // Đã được sort theo priority rồi, lấy phần tử đầu tiên
      return notifications.first;
    } catch (e, stack) {
      _logger.e(
        'Error getting highest priority notification',
        error: e,
        stackTrace: stack,
      );
      return null;
    }
  }

  /// Lấy thông báo trong khoảng thời gian
  Stream<List<NotificationModel>> getNotificationsByDateRange(
    DateTime startDate,
    DateTime endDate,
  ) {
    return _notificationsCollection
        .where('isActive', isEqualTo: true)
        .where(
          'timestamp',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startDate),
        )
        .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => NotificationModel.fromFirestore(doc))
              .toList();
        });
  }

  /// Lấy thông báo mới nhất
  Future<NotificationModel?> getLatestNotification() async {
    try {
      final snapshot = await _notificationsCollection
          .where('isActive', isEqualTo: true)
          .orderBy('timestamp', descending: true)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return NotificationModel.fromFirestore(snapshot.docs.first);
      }
      return null;
    } catch (e, stack) {
      _logger.e(
        'Error getting latest notification',
        error: e,
        stackTrace: stack,
      );
      return null;
    }
  }

  /// Thêm thông báo mới
  Future<String?> addNotification(NotificationModel notification) async {
    try {
      final docRef = await _notificationsCollection.add(notification.toMap());
      _logger.i('Notification added with ID: ${docRef.id}');
      return docRef.id;
    } catch (e, stack) {
      _logger.e('Error adding notification', error: e, stackTrace: stack);
      return null;
    }
  }

  /// Cập nhật thông báo
  Future<bool> updateNotification(
    String id,
    Map<String, dynamic> updates,
  ) async {
    try {
      await _notificationsCollection.doc(id).update(updates);
      _logger.i('Notification updated: $id');
      return true;
    } catch (e, stack) {
      _logger.e('Error updating notification', error: e, stackTrace: stack);
      return false;
    }
  }

  /// Xóa thông báo
  Future<bool> deleteNotification(String id) async {
    try {
      await _notificationsCollection.doc(id).delete();
      _logger.w('Notification deleted: $id');
      return true;
    } catch (e, stack) {
      _logger.e('Error deleting notification', error: e, stackTrace: stack);
      return false;
    }
  }

  /// Đánh dấu thông báo là không active (soft delete)
  Future<bool> deactivateNotification(String id) async {
    try {
      await _notificationsCollection.doc(id).update({'isActive': false});
      _logger.i('Notification deactivated: $id');
      return true;
    } catch (e, stack) {
      _logger.e('Error deactivating notification', error: e, stackTrace: stack);
      return false;
    }
  }

  /// Kích hoạt lại thông báo
  Future<bool> activateNotification(String id) async {
    try {
      await _notificationsCollection.doc(id).update({'isActive': true});
      _logger.i('Notification activated: $id');
      return true;
    } catch (e, stack) {
      _logger.e('Error activating notification', error: e, stackTrace: stack);
      return false;
    }
  }

  /// Lấy số lượng thông báo active
  Future<int> getActiveNotificationCount() async {
    try {
      final snapshot = await _notificationsCollection
          .where('isActive', isEqualTo: true)
          .count()
          .get();
      return snapshot.count ?? 0;
    } catch (e, stack) {
      _logger.e(
        'Error getting notification count',
        error: e,
        stackTrace: stack,
      );
      return 0;
    }
  }

  /// Xóa tất cả thông báo
  Future<bool> deleteAllNotifications() async {
    try {
      final snapshot = await _notificationsCollection.get();
      final batch = _firestore.batch();

      for (var doc in snapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      _logger.w('All notifications deleted');
      return true;
    } catch (e, stack) {
      _logger.e(
        'Error deleting all notifications',
        error: e,
        stackTrace: stack,
      );
      return false;
    }
  }
}
