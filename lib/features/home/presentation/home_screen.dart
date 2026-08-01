import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('기지개')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            '오늘 몸은 어떤가요?',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          const Text('지금 상태와 가능한 시간을 알려주면 안전한 루틴을 준비할게요.'),
          const SizedBox(height: 24),
          const TextField(
            enabled: false,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: '예: 어깨가 뭉쳤고 앉아서 3분 정도 할 수 있어요.',
              labelText: '컨디션 입력',
            ),
          ),
          const SizedBox(height: 16),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Chip(label: Text('목')),
              Chip(label: Text('어깨')),
              Chip(label: Text('허리')),
              Chip(label: Text('손목')),
              Chip(label: Text('발목')),
              Chip(label: Text('앉아서')),
              Chip(label: Text('3분')),
            ],
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: null,
            icon: Icon(Icons.auto_awesome),
            label: Text('AI 루틴 생성하기'),
          ),
          const SizedBox(height: 12),
          Text(
            '현재 단계에서는 앱 기반만 준비되었습니다. AI 생성 기능은 T-006 이후 활성화됩니다.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
