import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:smart_edge_alert/smart_edge_alert.dart';
import 'firebase_options.dart';
import 'services/firestore_service.dart';
import 'models/notification_model.dart';
import 'pages/admin_notification_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print('✅ Firebase initialized successfully');
  } catch (e) {
    print('❌ Error initializing Firebase: $e');
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Edge Alert with Firestore',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
        cardTheme: CardThemeData(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      home: const MyHomePage(title: 'Smart Edge Alert + Firestore'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  final String title;
  const MyHomePage({super.key, required this.title});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final FirestoreService _firestoreService = FirestoreService();
  List<NotificationModel> _notifications = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Load dữ liệu sau khi UI đã render
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadNotifications();
    });
  }

  /// Load thông báo từ Firestore (dùng Future thay vì Stream)
  Future<void> _loadNotifications() async {
    if (!mounted) return;

    setState(() => _isLoading = true);

    try {
      print('🔍 Loading notifications...');

      final notifications = await _firestoreService
          .getActiveNotifications()
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              print('⏱️ Timeout loading notifications');
              return [];
            },
          );

      if (mounted) {
        setState(() {
          _notifications = notifications;
          _isLoading = false;
        });
        print('✅ Loaded ${notifications.length} notifications');
      }
    } catch (e) {
      print('❌ Error loading notifications: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        _showErrorSnackBar('Lỗi tải thông báo: $e');
      }
    }
  }

  void _showNotificationFromFirestore(NotificationModel notification) {
    if (!mounted) return;

    print('📢 Displaying: ${notification.title}');

    SmartEdgeAlert.show(
      context,
      title: notification.title ?? 'Thông báo',
      description: notification.description ?? '',
      icon: notification.getIconData(),
      backgroundColor: notification.getBackgroundColor(),
      gravity: notification.getGravity(),
      closeButtonColor: Colors.white,
      duration: notification.duration ?? SmartEdgeAlert.lengthLong,
    );
  }

  Future<void> _showHighestPriorityNotification() async {
    if (_notifications.isEmpty) {
      _showInfoSnackBar('Không có thông báo nào');
      return;
    }

    // Đã được sort theo priority rồi, lấy phần tử đầu tiên
    final notification = _notifications.first;
    print(
      '✅ Showing highest priority: ${notification.title} (P${notification.priority})',
    );
    _showNotificationFromFirestore(notification);
  }

  Future<void> _showLatestNotification() async {
    if (_notifications.isEmpty) {
      _showInfoSnackBar('Không có thông báo nào');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final notification = await _firestoreService.getLatestNotification();
      setState(() => _isLoading = false);

      if (notification != null) {
        print('✅ Showing latest: ${notification.title}');
        _showNotificationFromFirestore(notification);
      } else {
        _showInfoSnackBar('Không có thông báo nào');
      }
    } catch (e) {
      setState(() => _isLoading = false);
      _showErrorSnackBar('Lỗi: $e');
    }
  }

  Future<void> _showAllNotifications() async {
    if (_notifications.isEmpty) {
      _showInfoSnackBar('Không có thông báo nào');
      return;
    }

    _showInfoSnackBar('Đang hiển thị ${_notifications.length} thông báo...');
    print('📢 Showing ${_notifications.length} notifications');

    for (int i = 0; i < _notifications.length; i++) {
      if (!mounted) break;

      _showNotificationFromFirestore(_notifications[i]);

      if (i < _notifications.length - 1) {
        await Future.delayed(const Duration(milliseconds: 2000));
      }
    }
  }

  void _showRandomNotification() {
    if (_notifications.isEmpty) {
      _showInfoSnackBar('Không có thông báo nào');
      return;
    }

    final random =
        DateTime.now().millisecondsSinceEpoch % _notifications.length;
    final notification = _notifications[random];

    print('🎲 Random: ${notification.title}');
    _showNotificationFromFirestore(notification);
  }

  Future<void> _addSampleNotification() async {
    final samples = [
      NotificationModel(
        id: '',
        title: 'Khuyến mãi flash sale',
        description: 'Giảm giá 70% trong 2 giờ. Nhanh tay đặt hàng!',
        icon: 'shopping_cart',
        backgroundColor: '#FF5722',
        gravity: 'top',
        duration: 5,
        priority: 10,
        timestamp: DateTime.now(),
        isActive: true,
      ),
      NotificationModel(
        id: '',
        title: 'Đơn hàng thành công',
        description: 'Đơn hàng #12345 của bạn đã được xác nhận',
        icon: 'check',
        backgroundColor: '#4CAF50',
        gravity: 'bottom',
        duration: 3,
        priority: 8,
        timestamp: DateTime.now(),
        isActive: true,
      ),
      NotificationModel(
        id: '',
        title: 'Cảnh báo hệ thống',
        description: 'Hệ thống sẽ bảo trì vào lúc 2h sáng',
        icon: 'warning',
        backgroundColor: '#FF9800',
        gravity: 'top',
        duration: 4,
        priority: 7,
        timestamp: DateTime.now(),
        isActive: true,
      ),
    ];

    final random = DateTime.now().millisecondsSinceEpoch % samples.length;
    final notification = samples[random];

    setState(() => _isLoading = true);
    final id = await _firestoreService.addNotification(notification);
    setState(() => _isLoading = false);

    if (id != null) {
      print('✅ Added: $id');
      _showSuccessSnackBar('Đã thêm thông báo mới!');
      // Reload lại danh sách
      _loadNotifications();
    } else {
      _showErrorSnackBar('Lỗi khi thêm thông báo');
    }
  }

  Future<void> _deleteNotification(String id, String title) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận xóa'),
        content: Text('Bạn có chắc muốn xóa thông báo "$title"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isLoading = true);
      final success = await _firestoreService.deleteNotification(id);
      setState(() => _isLoading = false);

      if (success) {
        _showSuccessSnackBar('Đã xóa thông báo');
        _loadNotifications();
      } else {
        _showErrorSnackBar('Lỗi khi xóa thông báo');
      }
    }
  }

  void _openAdminPage() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AdminNotificationPage()),
    ).then((_) => _loadNotifications()); // Reload khi quay lại
  }

  void _showInfoSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.info_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.blue,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadNotifications,
            tooltip: 'Tải lại',
          ),
          IconButton(
            icon: const Icon(Icons.admin_panel_settings),
            onPressed: _openAdminPage,
            tooltip: 'Quản lý',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Đang tải...'),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadNotifications,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildInfoCard(),
                    const SizedBox(height: 20),
                    _buildDisplaySection(),
                    const SizedBox(height: 20),
                    _buildManagementSection(),
                    const SizedBox(height: 20),
                    _buildNotificationList(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildInfoCard() {
    return Card(
      color: Colors.blue.shade50,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(
              Icons.notifications_active,
              size: 48,
              color: Colors.blue,
            ),
            const SizedBox(height: 12),
            Text(
              'Tổng số thông báo',
              style: TextStyle(fontSize: 16, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 4),
            Text(
              '${_notifications.length}',
              style: const TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDisplaySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '📢 Hiển thị thông báo',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: _showHighestPriorityNotification,
          icon: const Icon(Icons.priority_high),
          label: const Text('Priority cao nhất'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red.shade600,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.all(16),
            minimumSize: const Size.fromHeight(50),
          ),
        ),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          onPressed: _showLatestNotification,
          icon: const Icon(Icons.new_releases),
          label: const Text('Thông báo mới nhất'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green.shade600,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.all(16),
            minimumSize: const Size.fromHeight(50),
          ),
        ),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          onPressed: _showRandomNotification,
          icon: const Icon(Icons.shuffle),
          label: const Text('Thông báo ngẫu nhiên'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.orange.shade600,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.all(16),
            minimumSize: const Size.fromHeight(50),
          ),
        ),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          onPressed: _showAllNotifications,
          icon: const Icon(Icons.all_inclusive),
          label: const Text('Hiển thị tất cả lần lượt'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.purple.shade600,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.all(16),
            minimumSize: const Size.fromHeight(50),
          ),
        ),
      ],
    );
  }

  Widget _buildManagementSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '⚙️ Quản lý',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _addSampleNotification,
                icon: const Icon(Icons.add_circle),
                label: const Text('Thêm mẫu'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal.shade600,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(16),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _openAdminPage,
                icon: const Icon(Icons.settings),
                label: const Text('Admin'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo.shade600,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(16),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildNotificationList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '📋 Danh sách thông báo',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        if (_notifications.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                children: [
                  Icon(Icons.inbox, size: 64, color: Colors.grey.shade400),
                  const SizedBox(height: 12),
                  Text(
                    'Chưa có thông báo nào',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _addSampleNotification,
                    icon: const Icon(Icons.add),
                    label: const Text('Thêm thông báo mẫu'),
                  ),
                ],
              ),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _notifications.length,
            itemBuilder: (context, index) {
              final notif = _notifications[index];
              return _buildNotificationCard(notif);
            },
          ),
      ],
    );
  }

  Widget _buildNotificationCard(NotificationModel notif) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _showNotificationFromFirestore(notif),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: notif.getBackgroundColor(),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(notif.getIconData(), color: Colors.white, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notif.title ?? 'Không có tiêu đề',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notif.description ?? 'Không có mô tả',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 14,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _buildBadge(
                          Icons.flag,
                          'P${notif.priority ?? 0}',
                          Colors.red.shade100,
                          Colors.red.shade700,
                        ),
                        const SizedBox(width: 8),
                        _buildBadge(
                          Icons.timer,
                          '${notif.duration ?? 0}s',
                          Colors.blue.shade100,
                          Colors.blue.shade700,
                        ),
                        const SizedBox(width: 8),
                        _buildBadge(
                          notif.gravity == 'bottom'
                              ? Icons.arrow_downward
                              : Icons.arrow_upward,
                          notif.gravity ?? 'top',
                          Colors.green.shade100,
                          Colors.green.shade700,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  IconButton(
                    icon: const Icon(Icons.play_arrow, color: Colors.blue),
                    onPressed: () => _showNotificationFromFirestore(notif),
                    tooltip: 'Hiển thị',
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () =>
                        _deleteNotification(notif.id, notif.title ?? ''),
                    tooltip: 'Xóa',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBadge(
    IconData icon,
    String text,
    Color bgColor,
    Color textColor,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: textColor),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: textColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
