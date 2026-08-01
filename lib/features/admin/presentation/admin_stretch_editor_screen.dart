import 'package:flutter/material.dart';

import '../data/admin_demo_catalog_store.dart';
import '../data/admin_stretch_draft_client.dart';
import '../domain/admin_stretch_draft.dart';

class AdminStretchEditorScreen extends StatefulWidget {
  const AdminStretchEditorScreen({
    required this.draftClient,
    required this.catalogStore,
    this.initialDraft,
    this.onApplied,
    super.key,
  });

  factory AdminStretchEditorScreen.demo({Key? key}) {
    return AdminStretchEditorScreen(
      draftClient: const DemoAdminStretchDraftClient(),
      catalogStore: LazySharedPreferencesAdminDemoCatalogStore(),
      key: key,
    );
  }

  final AdminStretchDraftClient draftClient;
  final AdminDemoCatalogStore catalogStore;
  final AdminStretchDraft? initialDraft;
  final ValueChanged<AdminStretchDraft>? onApplied;

  @override
  State<AdminStretchEditorScreen> createState() =>
      _AdminStretchEditorScreenState();
}

class _AdminStretchEditorScreenState extends State<AdminStretchEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _promptController = TextEditingController();
  final _idController = TextEditingController();
  final _nameController = TextEditingController();
  final _defaultDurationController = TextEditingController(text: '20');
  final _minDurationController = TextEditingController(text: '10');
  final _maxDurationController = TextEditingController(text: '60');
  final _instructionsController = TextEditingController();
  final _safetyController = TextEditingController();
  final _accessibilityController = TextEditingController();
  final _contraindicationsController = TextEditingController();
  final _assetPathController = TextEditingController(
    text: 'assets/lottie/stretch_demo_placeholder.json',
  );

  String _bodyPart = '목';
  String _posture = 'seated';
  String _difficulty = 'gentle';
  String _source = 'operator-manual';
  bool _isGenerating = false;
  bool _isApplying = false;
  AdminStretchDraft? _preview;
  String? _statusMessage;
  List<AdminStretchDraft> _savedDrafts = const [];
  bool _isLoadingSavedDrafts = true;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialDraft;
    if (initial != null) _writeDraft(initial);
    _loadSavedDrafts();
  }

  @override
  void dispose() {
    _promptController.dispose();
    _idController.dispose();
    _nameController.dispose();
    _defaultDurationController.dispose();
    _minDurationController.dispose();
    _maxDurationController.dispose();
    _instructionsController.dispose();
    _safetyController.dispose();
    _accessibilityController.dispose();
    _contraindicationsController.dispose();
    _assetPathController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('스트레칭 콘텐츠 관리'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Chip(
              avatar: Icon(Icons.admin_panel_settings_outlined, size: 18),
              label: Text('운영자 데모'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildSecurityNotice(context),
                  const SizedBox(height: 16),
                  _buildAiDraftCard(context),
                  const SizedBox(height: 16),
                  _buildEditorCard(context),
                  const SizedBox(height: 16),
                  _buildPreviewCard(context),
                  if (_statusMessage != null) ...[
                    const SizedBox(height: 12),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _statusMessage!,
                        key: const Key('admin-status-message'),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  _buildSavedDraftsCard(context),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSecurityNotice(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.lock_outline),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                '이 빌드 플래그는 로컬 데모 화면의 노출만 제어합니다. '
                '실제 Gemini 권한은 관리자 서버의 인증·역할 검증으로만 결정되며, '
                '앱에는 Gemini 키나 관리자 비밀 토큰을 저장하지 않습니다.',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAiDraftCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '1. AI로 초안 만들기',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            const Text(
              '데모 모드에서는 네트워크 없이 결정적인 예시 초안을 만듭니다. '
              '실제 Gemini 호출이나 콘텐츠 게시는 발생하지 않습니다.',
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('admin-prompt'),
              controller: _promptController,
              minLines: 2,
              maxLines: 4,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: '초안 요청',
                hintText: '예: 오래 타이핑한 뒤 손목을 가볍게 푸는 동작',
                helperText: '10~500자',
              ),
            ),
            const SizedBox(height: 8),
            _buildDropdown(
              key: const Key('admin-request-body-part'),
              label: '대상 부위',
              value: _bodyPart,
              items: _bodyParts,
              onChanged: (value) => setState(() => _bodyPart = value),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('admin-generate-draft'),
              onPressed: _isGenerating ? null : _generateDraft,
              icon: _isGenerating
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome),
              label: Text(_isGenerating ? '초안 생성 중…' : 'AI 초안 생성'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEditorCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '2. 운영자 검토·수정',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('admin-draft-id'),
                controller: _idController,
                maxLength: 72,
                decoration: const InputDecoration(
                  labelText: '동작 ID',
                  helperText: 'stretch_ 뒤에 영문 소문자·숫자·밑줄 3~64자',
                ),
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: (value) =>
                    AdminStretchDraft.idPattern.hasMatch(value ?? '')
                    ? null
                    : '서버 규격에 맞는 stretch_ ID를 입력하세요.',
              ),
              const SizedBox(height: 12),
              _requiredField(
                key: const Key('admin-draft-name'),
                controller: _nameController,
                label: '표시 이름',
                minLength: 2,
                maxLength: 40,
              ),
              const SizedBox(height: 12),
              _buildDropdown(
                key: const Key('admin-edit-body-part'),
                label: '신체 부위',
                value: _bodyPart,
                items: _bodyParts,
                onChanged: (value) => setState(() => _bodyPart = value),
              ),
              const SizedBox(height: 12),
              _buildDropdown(
                key: const Key('admin-posture'),
                label: '자세',
                value: _posture,
                items: const {'seated': '앉아서', 'standing': '서서'},
                onChanged: (value) => setState(() => _posture = value),
              ),
              const SizedBox(height: 12),
              _buildDropdown(
                key: const Key('admin-difficulty'),
                label: '난이도',
                value: _difficulty,
                items: const {'gentle': '가볍게 (안전 검수 범위)'},
                onChanged: (value) => setState(() => _difficulty = value),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _durationField(
                      key: const Key('admin-min-duration'),
                      controller: _minDurationController,
                      label: '최소(초)',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _durationField(
                      key: const Key('admin-default-duration'),
                      controller: _defaultDurationController,
                      label: '기본(초)',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _durationField(
                      key: const Key('admin-max-duration'),
                      controller: _maxDurationController,
                      label: '최대(초)',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _requiredField(
                key: const Key('admin-instructions'),
                controller: _instructionsController,
                label: '동작 설명',
                minLines: 3,
                maxLines: 5,
                minLength: 10,
                maxLength: 240,
              ),
              const SizedBox(height: 12),
              _requiredField(
                key: const Key('admin-safety-note'),
                controller: _safetyController,
                label: '안전 안내',
                minLines: 2,
                maxLines: 4,
                minLength: 10,
                maxLength: 200,
              ),
              const SizedBox(height: 12),
              _requiredField(
                key: const Key('admin-accessibility-label'),
                controller: _accessibilityController,
                label: '접근성 설명',
                minLines: 2,
                maxLines: 4,
                minLength: 10,
                maxLength: 200,
              ),
              const SizedBox(height: 12),
              _contraindicationsField(
                key: const Key('admin-contraindications'),
                controller: _contraindicationsController,
              ),
              const SizedBox(height: 12),
              _requiredField(
                key: const Key('admin-asset-path'),
                controller: _assetPathController,
                label: '예정 Lottie 에셋 경로',
                validator: (value) =>
                    AdminStretchDraft.assetPathPattern.hasMatch(
                      value?.trim() ?? '',
                    )
                    ? null
                    : 'assets/lottie/stretch_*.json 형식이어야 합니다.',
              ),
              const SizedBox(height: 8),
              const Text(
                '검수 전 예정 경로입니다. 실제 파일 존재·라이선스·동작 정확성을 '
                '검수하기 전에는 사용자용 승인 카탈로그에 연결하면 안 됩니다.',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                key: const Key('admin-preview-draft'),
                onPressed: _previewDraft,
                icon: const Icon(Icons.preview_outlined),
                label: const Text('미리보기 갱신'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPreviewCard(BuildContext context) {
    final preview = _preview;
    return Card(
      key: const Key('admin-preview-card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '3. 미리보기·데모 적용',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            if (preview == null)
              const Text('초안을 생성하거나 입력한 뒤 미리보기를 갱신해 주세요.')
            else ...[
              Row(
                children: [
                  CircleAvatar(child: Text(preview.name.characters.first)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          preview.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          '${_bodyParts[preview.bodyPart] ?? preview.bodyPart} · '
                          '${preview.defaultDurationSeconds}초 · ${preview.id}',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(preview.instructions),
              const SizedBox(height: 12),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text('안전: ${preview.safetyNote}'),
                ),
              ),
              const SizedBox(height: 8),
              Text('접근성: ${preview.accessibilityLabel}'),
              const SizedBox(height: 8),
              Text('예정 에셋(파일 미검수): ${preview.assetPath}'),
              const SizedBox(height: 8),
              const Text(
                '상태: 기기 로컬 데모 초안 · 사용자용 승인 카탈로그 미게시',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              FilledButton.tonalIcon(
                key: const Key('admin-apply-demo'),
                onPressed: _isApplying ? null : _applyToDemoCatalog,
                icon: _isApplying
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.publish_outlined),
                label: Text(_isApplying ? '저장 중…' : '기기에 데모 초안 저장 (미게시)'),
              ),
              const SizedBox(height: 8),
              Text(
                '적용 경로: ${widget.catalogStore.catalogPath}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSavedDraftsCard(BuildContext context) {
    return Card(
      key: const Key('admin-saved-drafts-card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '기기에 저장된 데모 초안',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            const Text(
              '이 기기에서만 재확인할 수 있습니다. 사용자용 승인 카탈로그와는 '
              '분리되어 있으며 자동 게시되지 않습니다.',
            ),
            const SizedBox(height: 12),
            if (_isLoadingSavedDrafts)
              const Center(child: CircularProgressIndicator())
            else if (_savedDrafts.isEmpty)
              const Text('저장된 데모 초안이 없습니다.')
            else
              for (final draft in _savedDrafts) ...[
                ListTile(
                  key: ValueKey('admin-saved-draft-${draft.id}'),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.inventory_2_outlined),
                  title: Text(draft.name),
                  subtitle: Text(
                    '${draft.bodyPart} · ${draft.defaultDurationSeconds}초\n${draft.id}',
                  ),
                  isThreeLine: true,
                  trailing: const Chip(label: Text('미게시')),
                  onTap: () => _openSavedDraft(draft),
                ),
                if (draft != _savedDrafts.last) const Divider(),
              ],
          ],
        ),
      ),
    );
  }

  Future<void> _generateDraft() async {
    final prompt = _promptController.text.trim();
    final duration = int.tryParse(_defaultDurationController.text);
    if (duration == null) {
      _showError('기본 시간을 10~60초 숫자로 입력해 주세요.');
      return;
    }
    final request = AdminStretchDraftRequest(
      prompt: prompt,
      bodyPart: _bodyPart,
      posture: _posture,
      targetDurationSeconds: duration,
    );
    final requestErrors = request.validationErrors();
    if (requestErrors.isNotEmpty) {
      _showError(requestErrors.first);
      return;
    }
    setState(() {
      _isGenerating = true;
      _statusMessage = null;
    });
    try {
      final draft = await widget.draftClient.generate(request);
      if (!mounted) return;
      setState(() {
        _writeDraft(draft);
        _preview = draft;
        _statusMessage = 'AI 초안을 만들었습니다. 내용을 검토한 뒤 적용하세요.';
      });
    } on AdminDraftClientException catch (error) {
      if (mounted) _showError(error.message);
    } on Object {
      if (mounted) _showError('초안을 만들 수 없습니다. 잠시 후 다시 시도해 주세요.');
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  void _previewDraft() {
    final draft = _readValidatedDraft();
    if (draft == null) return;
    setState(() {
      _preview = draft;
      _statusMessage = '미리보기를 갱신했습니다.';
    });
  }

  Future<void> _applyToDemoCatalog() async {
    final draft = _readValidatedDraft();
    if (draft == null) return;
    setState(() {
      _isApplying = true;
      _statusMessage = null;
    });
    try {
      await widget.catalogStore.upsert(draft);
      final savedDrafts = await widget.catalogStore.list();
      if (!mounted) return;
      setState(() {
        _preview = draft;
        _savedDrafts = savedDrafts;
        _statusMessage =
            '기기에 데모 초안을 저장했습니다. ${savedDrafts.length}개 · 사용자용 승인 카탈로그 미게시';
      });
      widget.onApplied?.call(draft);
    } on Object {
      if (mounted) _showError('로컬 데모 카탈로그에 적용하지 못했습니다.');
    } finally {
      if (mounted) setState(() => _isApplying = false);
    }
  }

  Future<void> _loadSavedDrafts() async {
    try {
      final savedDrafts = await widget.catalogStore.list();
      if (!mounted) return;
      setState(() {
        _savedDrafts = savedDrafts;
        _isLoadingSavedDrafts = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _isLoadingSavedDrafts = false;
        _statusMessage = '기기에 저장된 데모 초안을 불러오지 못했습니다.';
      });
    }
  }

  void _openSavedDraft(AdminStretchDraft draft) {
    setState(() {
      _writeDraft(draft);
      _preview = draft;
      _statusMessage = '${draft.name} 데모 초안을 불러왔습니다. 아직 미게시 상태입니다.';
    });
  }

  AdminStretchDraft? _readValidatedDraft() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      _showError('필수 입력값을 확인해 주세요.');
      return null;
    }
    final draft = AdminStretchDraft(
      id: _idController.text.trim(),
      name: _nameController.text.trim(),
      bodyPart: _bodyPart,
      posture: _posture,
      difficulty: _difficulty,
      defaultDurationSeconds: int.parse(_defaultDurationController.text),
      minDurationSeconds: int.parse(_minDurationController.text),
      maxDurationSeconds: int.parse(_maxDurationController.text),
      instructions: _instructionsController.text.trim(),
      safetyNote: _safetyController.text.trim(),
      accessibilityLabel: _accessibilityController.text.trim(),
      contraindications: _contraindicationsController.text
          .split(RegExp(r'[\n,]'))
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList(growable: false),
      assetPath: _assetPathController.text.trim(),
      source: _source,
    );
    final errors = draft.validationErrors();
    if (errors.isNotEmpty) {
      _showError(errors.first);
      return null;
    }
    return draft;
  }

  void _writeDraft(AdminStretchDraft draft) {
    _idController.text = draft.id;
    _nameController.text = draft.name;
    _bodyPart = draft.bodyPart;
    _posture = draft.posture;
    _difficulty = draft.difficulty;
    _defaultDurationController.text = '${draft.defaultDurationSeconds}';
    _minDurationController.text = '${draft.minDurationSeconds}';
    _maxDurationController.text = '${draft.maxDurationSeconds}';
    _instructionsController.text = draft.instructions;
    _safetyController.text = draft.safetyNote;
    _accessibilityController.text = draft.accessibilityLabel;
    _contraindicationsController.text = draft.contraindications.join('\n');
    _assetPathController.text = draft.assetPath;
    _source = draft.source;
  }

  void _showError(String message) {
    setState(() => _statusMessage = message);
  }

  Widget _requiredField({
    required Key key,
    required TextEditingController controller,
    required String label,
    int minLines = 1,
    int maxLines = 1,
    int minLength = 1,
    int? maxLength,
    FormFieldValidator<String>? validator,
  }) {
    return TextFormField(
      key: key,
      controller: controller,
      minLines: minLines,
      maxLines: maxLines,
      maxLength: maxLength,
      decoration: InputDecoration(
        labelText: label,
        helperText: maxLength == null ? null : '$minLength~$maxLength자',
      ),
      validator: (value) {
        final trimmed = value?.trim() ?? '';
        if (trimmed.length < minLength) return '최소 $minLength자 입력해 주세요.';
        if (maxLength != null && trimmed.length > maxLength) {
          return '최대 $maxLength자까지 입력할 수 있습니다.';
        }
        return validator?.call(value);
      },
    );
  }

  Widget _contraindicationsField({
    required Key key,
    required TextEditingController controller,
  }) {
    return TextFormField(
      key: key,
      controller: controller,
      minLines: 2,
      maxLines: 4,
      decoration: const InputDecoration(
        labelText: '금기 사항 (한 줄에 하나)',
        helperText: '1~4개, 각 3~100자',
      ),
      validator: (value) {
        final items = (value ?? '')
            .split(RegExp(r'[\n,]'))
            .map((item) => item.trim())
            .where((item) => item.isNotEmpty)
            .toList(growable: false);
        if (items.isEmpty || items.length > 4) return '금기 사항은 1~4개여야 합니다.';
        if (items.any((item) => item.length < 3 || item.length > 100)) {
          return '각 금기 사항은 3~100자여야 합니다.';
        }
        if (items.toSet().length != items.length) return '중복 항목을 제거해 주세요.';
        return null;
      },
    );
  }

  Widget _durationField({
    required Key key,
    required TextEditingController controller,
    required String label,
  }) {
    return TextFormField(
      key: key,
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: label),
      validator: (value) {
        final duration = int.tryParse(value ?? '');
        return duration == null || duration < 10 || duration > 60
            ? '10~60'
            : null;
      },
    );
  }

  Widget _buildDropdown({
    required Key key,
    required String label,
    required String value,
    required Map<String, String> items,
    required ValueChanged<String> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      key: ValueKey('$key-$value'),
      initialValue: items.containsKey(value) ? value : items.keys.first,
      decoration: InputDecoration(labelText: label),
      items: items.entries
          .map(
            (entry) =>
                DropdownMenuItem(value: entry.key, child: Text(entry.value)),
          )
          .toList(growable: false),
      onChanged: (selected) {
        if (selected != null) onChanged(selected);
      },
    );
  }

  static const _bodyParts = {
    '목': '목',
    '어깨': '어깨',
    '등': '등',
    '허리': '허리',
    '엉덩이': '엉덩이',
    '손목': '손목',
    '종아리': '종아리',
    '발목': '발목',
    '전신': '전신',
  };
}
