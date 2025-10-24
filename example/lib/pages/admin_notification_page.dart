import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import '../models/notification_model.dart';

/// Trang quản lý thông báo (Admin)
class AdminNotificationPage extends StatefulWidget {
  const AdminNotificationPage({super.key});

  @override
  State<AdminNotificationPage> createState() => _AdminNotificationPageState();
}

class _AdminNotificationPageState extends State<AdminNotificationPage> {
  final FirestoreService _firestoreService = FirestoreService();
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _durationController = TextEditingController(text: '3');
  final _priorityController = TextEditingController(text: '5');

  // Form values
  String _selectedIcon = 'notifications';
  String _selectedColor = '#2196F3';
  String _selectedGravity = 'top';

  // Icon options
  final List<Map<String, dynamic>> _iconOptions = [
    {
      'name': 'notifications',
      'icon': Icons.notifications,
      'label': 'Thông báo',
    },
    {'name': 'shopping_cart', 'icon': Icons.shopping_cart, 'label': 'Giỏ hàng'},
    {'name': 'info', 'icon': Icons.info, 'label': 'Thông tin'},
    {'name': 'warning', 'icon': Icons.warning, 'label': 'Cảnh báo'},
    {'name': 'error', 'icon': Icons.error, 'label': 'Lỗi'},
    {'name': 'check', 'icon': Icons.check_circle, 'label': 'Thành công'},
    {'name': 'star', 'icon': Icons.star, 'label': 'Ngôi sao'},
    {'name': 'favorite', 'icon': Icons.favorite, 'label': 'Yêu thích'},
  ];

  // Color options
  final List<Map<String, String>> _colorOptions = [
    {'name': 'Xanh dương', 'value': '#2196F3'},
    {'name': 'Xanh lá', 'value': '#4CAF50'},
    {'name': 'Đỏ', 'value': '#F44336'},
    {'name': 'Cam', 'value': '#FF9800'},
    {'name': 'Tím', 'value': '#9C27B0'},
    {'name': 'Xanh cyan', 'value': '#00BCD4'},
    {'name': 'Hồng', 'value': '#E91E63'},
    {'name': 'Xám', 'value': '#607D8B'},
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _durationController.dispose();
    _priorityController.dispose();
    super.dispose();
  }

  /// Thêm thông báo mới
  void _addNotification() async {
    if (_formKey.currentState!.validate()) {
      final notification = NotificationModel(
        id: '',
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        icon: _selectedIcon,
        backgroundColor: _selectedColor,
        gravity: _selectedGravity,
        duration: int.tryParse(_durationController.text) ?? 3,
        priority: int.tryParse(_priorityController.text) ?? 5,
        timestamp: DateTime.now(),
        isActive: true,
      );

      final id = await _firestoreService.addNotification(notification);

      if (id != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã thêm thông báo thành công!'),
            backgroundColor: Colors.green,
          ),
        );
        _clearForm();
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Lỗi khi thêm thông báo'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Xóa form
  void _clearForm() {
    _titleController.clear();
    _descriptionController.clear();
    _durationController.text = '3';
    _priorityController.text = '5';
    setState(() {
      _selectedIcon = 'notifications';
      _selectedColor = '#2196F3';
      _selectedGravity = 'top';
    });
  }

  /// Lấy color từ hex
  Color _getColorFromHex(String hexColor) {
    final hex = hexColor.replaceFirst('#', '');
    return Color(int.parse('FF$hex', radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quản lý Thông báo'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Title
              const Text(
                'Tạo thông báo mới',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),

              // Tiêu đề
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Tiêu đề',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.title),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Vui lòng nhập tiêu đề';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Mô tả
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Mô tả',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.description),
                ),
                maxLines: 3,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Vui lòng nhập mô tả';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Icon selection
              const Text(
                'Chọn icon:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _iconOptions.map((option) {
                  final isSelected = _selectedIcon == option['name'];
                  return ChoiceChip(
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(option['icon'] as IconData, size: 18),
                        const SizedBox(width: 4),
                        Text(option['label'] as String),
                      ],
                    ),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _selectedIcon = option['name'] as String;
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Color selection
              const Text(
                'Chọn màu nền:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _colorOptions.map((option) {
                  final isSelected = _selectedColor == option['value'];
                  return ChoiceChip(
                    label: Text(option['name']!),
                    selected: isSelected,
                    backgroundColor: _getColorFromHex(option['value']!),
                    selectedColor: _getColorFromHex(option['value']!),
                    labelStyle: const TextStyle(color: Colors.white),
                    onSelected: (selected) {
                      setState(() {
                        _selectedColor = option['value']!;
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Gravity selection
              const Text(
                'Vị trí hiển thị:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: RadioListTile<String>(
                      title: const Text('Trên cùng'),
                      value: 'top',
                      groupValue: _selectedGravity,
                      onChanged: (value) {
                        setState(() {
                          _selectedGravity = value!;
                        });
                      },
                    ),
                  ),
                  Expanded(
                    child: RadioListTile<String>(
                      title: const Text('Dưới cùng'),
                      value: 'bottom',
                      groupValue: _selectedGravity,
                      onChanged: (value) {
                        setState(() {
                          _selectedGravity = value!;
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Duration và Priority
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _durationController,
                      decoration: const InputDecoration(
                        labelText: 'Thời gian (giây)',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Bắt buộc';
                        }
                        if (int.tryParse(value) == null) {
                          return 'Số không hợp lệ';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _priorityController,
                      decoration: const InputDecoration(
                        labelText: 'Độ ưu tiên',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Bắt buộc';
                        }
                        if (int.tryParse(value) == null) {
                          return 'Số không hợp lệ';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Buttons
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _addNotification,
                      icon: const Icon(Icons.add),
                      label: const Text('Thêm thông báo'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.all(16),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _clearForm,
                      icon: const Icon(Icons.clear),
                      label: const Text('Xóa form'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.all(16),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
