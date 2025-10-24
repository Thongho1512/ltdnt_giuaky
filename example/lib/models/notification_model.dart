import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Model để quản lý thông báo từ Firestore
class NotificationModel {
  final String id;
  final String? title;
  final String? description;
  final String? icon;
  final String? backgroundColor;
  final String? gravity;
  final int? duration;
  final int? priority;
  final DateTime? timestamp;
  final bool isActive;

  NotificationModel({
    required this.id,
    this.title,
    this.description,
    this.icon,
    this.backgroundColor,
    this.gravity,
    this.duration,
    this.priority,
    this.timestamp,
    this.isActive = true,
  });

  /// Tạo NotificationModel từ Firestore Document
  factory NotificationModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>?;

    if (data == null) {
      return NotificationModel(id: doc.id);
    }

    return NotificationModel(
      id: doc.id,
      title: data['title'] as String?,
      description: data['description'] as String?,
      icon: data['icon'] as String?,
      backgroundColor: data['backgroundColor'] as String?,
      gravity: data['gravity'] as String?,
      duration: data['duration'] as int?,
      priority: data['priority'] as int?,
      timestamp: data['timestamp'] != null
          ? (data['timestamp'] as Timestamp).toDate()
          : null,
      isActive: data['isActive'] as bool? ?? true,
    );
  }

  /// Chuyển đổi sang Map để lưu vào Firestore
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'icon': icon,
      'backgroundColor': backgroundColor,
      'gravity': gravity,
      'duration': duration,
      'priority': priority,
      'timestamp': timestamp != null
          ? Timestamp.fromDate(timestamp!)
          : FieldValue.serverTimestamp(),
      'isActive': isActive,
    };
  }

  /// Lấy IconData từ tên icon
  IconData getIconData() {
    switch (icon?.toLowerCase()) {
      case 'shopping_cart':
        return Icons.shopping_cart;
      case 'info':
        return Icons.info;
      case 'warning':
        return Icons.warning;
      case 'error':
        return Icons.error;
      case 'check':
      case 'check_circle':
        return Icons.check_circle;
      case 'notification':
      case 'notifications':
        return Icons.notifications;
      case 'star':
        return Icons.star;
      case 'favorite':
        return Icons.favorite;
      case 'settings':
        return Icons.settings;
      default:
        return Icons.notifications;
    }
  }

  /// Lấy Color từ hex string
  Color getBackgroundColor() {
    if (backgroundColor == null || backgroundColor!.isEmpty) {
      return Colors.grey;
    }

    try {
      String colorString = backgroundColor!;
      // Xóa ký tự # nếu có
      if (colorString.startsWith('#')) {
        colorString = colorString.substring(1);
      }
      // Thêm FF (opacity) nếu chưa có
      if (colorString.length == 6) {
        colorString = 'FF$colorString';
      }
      return Color(int.parse(colorString, radix: 16));
    } catch (e) {
      return Colors.grey;
    }
  }

  /// Lấy gravity constant cho SmartEdgeAlert
  int getGravity() {
    if (gravity?.toLowerCase() == 'bottom') {
      return 2; // SmartEdgeAlert.bottom
    }
    return 1; // SmartEdgeAlert.top (default)
  }

  /// Copy with method để tạo instance mới với các thay đổi
  NotificationModel copyWith({
    String? id,
    String? title,
    String? description,
    String? icon,
    String? backgroundColor,
    String? gravity,
    int? duration,
    int? priority,
    DateTime? timestamp,
    bool? isActive,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      icon: icon ?? this.icon,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      gravity: gravity ?? this.gravity,
      duration: duration ?? this.duration,
      priority: priority ?? this.priority,
      timestamp: timestamp ?? this.timestamp,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  String toString() {
    return 'NotificationModel(id: $id, title: $title, priority: $priority, isActive: $isActive)';
  }
}
