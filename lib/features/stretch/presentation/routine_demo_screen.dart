import 'package:flutter/material.dart';

import '../data/stretch_catalog.dart';
import '../domain/local_routine_generator.dart';
import '../domain/routine_generation.dart';
import '../domain/stretch_exercise.dart';

class RoutineDemoScreen extends StatefulWidget {
  const RoutineDemoScreen({super.key, this.catalog, this.catalogLoader});

  final StretchCatalog? catalog;
  final AssetStretchCatalogLoader? catalogLoader;

  @override
  State<RoutineDemoScreen> createState() => _RoutineDemoScreenState();
}

class _RoutineDemoScreenState extends State<RoutineDemoScreen> {
  late Future<StretchCatalog> _catalogFuture;

  @override
  void initState() {
    super.initState();
    _setCatalogFuture();
  }

  @override
  void didUpdateWidget(covariant RoutineDemoScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.catalog != widget.catalog ||
        oldWidget.catalogLoader != widget.catalogLoader) {
      _setCatalogFuture();
    }
  }

  void _setCatalogFuture() {
    final catalog = widget.catalog;
    _catalogFuture = catalog != null
        ? Future.value(catalog)
        : (widget.catalogLoader ?? AssetStretchCatalogLoader()).load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('기지개 데모')),
      body: FutureBuilder<StretchCatalog>(
        future: _catalogFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const _CatalogError();
          }
          final catalog = snapshot.data;
          if (catalog == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (catalog.exercises.isEmpty) {
            return const _CatalogError();
          }
          return RoutineDemoForm(catalog: catalog);
        },
      ),
    );
  }
}

class RoutineDemoForm extends StatefulWidget {
  const RoutineDemoForm({required this.catalog, super.key});

  final StretchCatalog catalog;

  @override
  State<RoutineDemoForm> createState() => _RoutineDemoFormState();
}

class _RoutineDemoFormState extends State<RoutineDemoForm> {
  static const _durations = <int>[60, 180, 300, 600];
  static const _postures = <(String, String)>[
    ('seated', '앉아서'),
    ('standing', '서서'),
    ('any', '상관없음'),
  ];

  final _memoController = TextEditingController();
  final _selectedBodyParts = <String>{};
  final _scrollController = ScrollController();
  final _resultKey = GlobalKey();
  LocalRoutineGenerator? _generator;
  String _posture = 'seated';
  int _durationSeconds = 180;
  RoutineGenerationOutcome? _outcome;

  @override
  void initState() {
    super.initState();
    _createGenerator();
  }

  @override
  void didUpdateWidget(covariant RoutineDemoForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.catalog != widget.catalog) _createGenerator();
  }

  @override
  void dispose() {
    _memoController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _createGenerator() {
    _outcome = null;
    _generator = widget.catalog.exercises.isEmpty
        ? null
        : LocalRoutineGenerator(
            exercises: widget.catalog.exercises,
            catalogSchemaVersion: widget.catalog.schemaVersion,
          );
  }

  void _generateRoutine() {
    final generator = _generator;
    if (generator == null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final memo = _memoController.text.trim();
    setState(() {
      _outcome = generator.generate(
        RoutineGenerationRequest(
          text: memo.isEmpty ? null : memo,
          bodyParts: Set.unmodifiable(_selectedBodyParts),
          posture: _posture == 'any' ? null : _posture,
          targetDurationSeconds: _durationSeconds,
          inferPostureFromText: _posture != 'any',
        ),
      );
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final resultContext = _resultKey.currentContext;
      if (!mounted || resultContext == null) return;
      Scrollable.ensureVisible(
        resultContext,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        alignment: 0.05,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_generator == null) return const _CatalogError();
    final theme = Theme.of(context);
    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        _OfflineIntro(theme: theme),
        const SizedBox(height: 24),
        Text(
          '지금 필요한 기지개를 골라보세요',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '선택한 조건으로 승인된 동작만 조합해 바로 미리 보여드려요.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 20),
        TextField(
          key: const ValueKey('condition-memo'),
          controller: _memoController,
          maxLength: 500,
          maxLines: 3,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            labelText: '몸 상태 한 줄 메모 (선택)',
            hintText: '예: 오래 타이핑해서 손목이 뻐근해요',
            prefixIcon: Icon(Icons.edit_note),
          ),
        ),
        const SizedBox(height: 8),
        const _SectionLabel(label: '집중할 부위', helper: '여러 개 선택 가능'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final bodyPart in LocalRoutineGenerator.bodyParts)
              FilterChip(
                key: ValueKey('body-part-$bodyPart'),
                label: Text(bodyPart),
                selected: _selectedBodyParts.contains(bodyPart),
                onSelected: (selected) {
                  setState(() {
                    selected
                        ? _selectedBodyParts.add(bodyPart)
                        : _selectedBodyParts.remove(bodyPart);
                  });
                },
              ),
          ],
        ),
        const SizedBox(height: 24),
        const _SectionLabel(label: '가능한 자세'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final posture in _postures)
              ChoiceChip(
                key: ValueKey('posture-${posture.$1}'),
                avatar: Icon(
                  posture.$1 == 'standing'
                      ? Icons.accessibility_new
                      : posture.$1 == 'seated'
                      ? Icons.chair_alt_outlined
                      : Icons.tune,
                  size: 18,
                ),
                label: Text(posture.$2),
                selected: _posture == posture.$1,
                onSelected: (_) => setState(() => _posture = posture.$1),
              ),
          ],
        ),
        const SizedBox(height: 24),
        const _SectionLabel(label: '운동 시간'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final duration in _durations)
              ChoiceChip(
                key: ValueKey('duration-$duration'),
                label: Text('${duration ~/ 60}분'),
                selected: _durationSeconds == duration,
                onSelected: (_) {
                  setState(() => _durationSeconds = duration);
                },
              ),
          ],
        ),
        const SizedBox(height: 28),
        FilledButton.icon(
          key: const ValueKey('generate-local-routine'),
          onPressed: _generateRoutine,
          icon: const Icon(Icons.preview_outlined),
          label: const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Text('내 루틴 미리보기'),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          '이 데모는 네트워크나 Gemini를 사용하지 않습니다.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (_outcome != null) ...[
          const SizedBox(height: 24),
          SizedBox(
            key: _resultKey,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: switch (_outcome!) {
                RoutineReady ready => _RoutineSummary(
                  key: ValueKey(ready.routine.id),
                  ready: ready,
                  catalog: widget.catalog,
                ),
                RoutineBlocked blocked => _BlockedNotice(
                  key: const ValueKey('routine-blocked'),
                  message: blocked.message,
                ),
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _OfflineIntro extends StatelessWidget {
  const _OfflineIntro({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: theme.colorScheme.secondaryContainer,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.offline_bolt_outlined,
              color: theme.colorScheme.onSecondaryContainer,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '오프라인 데모',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onSecondaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '운영자가 승인한 스트레칭 카탈로그만 사용해 휴대폰 안에서 루틴을 만들어요.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label, this.helper});

  final String label;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        if (helper != null) ...[
          const SizedBox(width: 8),
          Text(helper!, style: Theme.of(context).textTheme.bodySmall),
        ],
      ],
    );
  }
}

class _RoutineSummary extends StatelessWidget {
  const _RoutineSummary({
    required this.ready,
    required this.catalog,
    super.key,
  });

  final RoutineReady ready;
  final StretchCatalog catalog;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final byId = <String, StretchExercise>{
      for (final exercise in catalog.exercises) exercise.id: exercise,
    };
    return Semantics(
      key: const ValueKey('routine-summary'),
      container: true,
      liveRegion: true,
      label: '루틴 생성 완료',
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ColoredBox(
              color: theme.colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            ready.routine.title,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                        Chip(
                          avatar: const Icon(Icons.phone_android, size: 16),
                          label: const Text('로컬'),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${ready.routine.steps.length}개 동작 · ${_formatDuration(ready.totalDurationSeconds)}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      ready.routine.rationale ?? '',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
              child: Text(
                '루틴 순서',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            for (final step in ready.routine.steps)
              _RoutineStepTile(
                position: step.position,
                durationSeconds: step.durationSeconds,
                exercise: byId[step.exerciseId]!,
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.health_and_safety_outlined, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          ready.safetyNotice,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return remainingSeconds == 0 ? '$minutes분' : '$minutes분 $remainingSeconds초';
  }
}

class _RoutineStepTile extends StatelessWidget {
  const _RoutineStepTile({
    required this.position,
    required this.durationSeconds,
    required this.exercise,
  });

  final int position;
  final int durationSeconds;
  final StretchExercise exercise;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(radius: 16, child: Text('${position + 1}')),
      title: Text(exercise.name),
      subtitle: Text(
        '${exercise.bodyPart} · ${exercise.posture == 'seated' ? '앉아서' : '서서'}',
      ),
      trailing: Text('$durationSeconds초'),
    );
  }
}

class _BlockedNotice extends StatelessWidget {
  const _BlockedNotice({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Card(
        color: colors.errorContainer,
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.warning_amber_rounded, color: colors.onErrorContainer),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '지금은 스트레칭을 쉬어주세요',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: colors.onErrorContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      message,
                      style: TextStyle(color: colors.onErrorContainer),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CatalogError extends StatelessWidget {
  const _CatalogError();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 40),
            const SizedBox(height: 12),
            Text(
              '스트레칭 데이터를 불러오지 못했어요.',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            const Text('앱을 다시 시작해 주세요.', textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
