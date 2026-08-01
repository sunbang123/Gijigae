import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../admin/admin_demo_access.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('설정')),
      body: ListView(
        children: [
          ListTile(
            leading: Icon(Icons.notifications_outlined),
            title: Text('알림'),
            subtitle: Text('알림 기능은 T-011에서 연결됩니다.'),
          ),
          ListTile(
            leading: Icon(Icons.volume_up_outlined),
            title: Text('소리'),
            subtitle: Text('기본값: 알림음과 타이머 소리 사용'),
          ),
          if (AdminDemoAccess.isEnabled) ...[
            const Divider(),
            ListTile(
              key: const ValueKey('operator-demo-entry'),
              leading: const Icon(Icons.admin_panel_settings_outlined),
              title: const Text('운영자 콘텐츠 데모'),
              subtitle: const Text('기기 로컬 초안 흐름입니다. 실제 Gemini 권한은 서버가 검증합니다.'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/operator-demo'),
            ),
          ],
        ],
      ),
    );
  }
}
