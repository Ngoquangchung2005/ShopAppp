import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../models/product_model.dart';
import '../../services/auth_service.dart';
import '../../services/product_service.dart';
import '../../theme/app_theme.dart';

class ProfilePage extends StatelessWidget {
  final ProductService productService;

  ProfilePage({super.key, required this.productService});

  final _authService = AuthService();

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return StreamBuilder<List<ProductModel>>(
      stream: productService.streamProducts(),
      builder: (context, snapshot) {
        final products = snapshot.data ?? const [];
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Stack(
                      children: [
                        const CircleAvatar(
                          radius: 48,
                          backgroundColor: AppTheme.softBlue,
                          child: Icon(
                            Icons.person,
                            size: 48,
                            color: AppTheme.primaryBlue,
                          ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            height: 36,
                            width: 36,
                            decoration: const BoxDecoration(
                              color: AppTheme.primaryBlue,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.edit, color: Colors.white, size: 18),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Admin User',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user?.email ?? 'quantrivien@qchungshop.com',
                      style: const TextStyle(color: AppTheme.primaryPurple),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: _InfoStatCard(
                            title: 'Sản phẩm',
                            value: '${products.length}',
                            color: AppTheme.primaryBlue,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: _InfoStatCard(
                            title: 'Đơn hàng',
                            value: '0',
                            color: AppTheme.primaryPurple,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Card(
              child: Column(
                children: const [
                  _SettingRow(icon: Icons.person_outline, title: 'Thông tin cá nhân'),
                  Divider(height: 1),
                  _SettingRow(icon: Icons.notifications_none, title: 'Cài đặt thông báo'),
                  Divider(height: 1),
                  _SettingRow(icon: Icons.security_outlined, title: 'Bảo mật'),
                  Divider(height: 1),
                  _SettingRow(icon: Icons.help_outline, title: 'Trợ giúp'),
                ],
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () async {
                await _authService.signOut();
              },
              icon: const Icon(Icons.logout),
              label: const Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: Text('Đăng xuất'),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.softRed,
                foregroundColor: Colors.redAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _InfoStatCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;

  const _InfoStatCard({
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F7FD),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text(title, style: const TextStyle(color: AppTheme.textSecondary)),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: color),
          ),
        ],
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  final IconData icon;
  final String title;

  const _SettingRow({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: AppTheme.softBlue,
        child: Icon(icon, color: AppTheme.primaryBlue),
      ),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right),
    );
  }
}
