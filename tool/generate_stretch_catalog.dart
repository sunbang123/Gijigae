import 'dart:convert';
import 'dart:io';

const _catalogVersion = 1;
const _frameRate = 30;
const _endFrame = 90;

void main() {
  final catalogDirectory = Directory('assets/catalog')
    ..createSync(recursive: true);
  final lottieDirectory = Directory('assets/lottie')
    ..createSync(recursive: true);

  final expectedNames = <String>{};
  for (final exercise in exercises) {
    final filename = '${exercise.id}.json';
    expectedNames.add(filename);
    final file = File('${lottieDirectory.path}/$filename');
    file.writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(_animationFor(exercise)),
    );
  }

  for (final entity in lottieDirectory.listSync()) {
    if (entity is File &&
        entity.path.endsWith('.json') &&
        !expectedNames.contains(entity.uri.pathSegments.last)) {
      entity.deleteSync();
    }
  }

  final catalog = <String, Object?>{
    'catalogId': 'gijigae-core',
    'schemaVersion': _catalogVersion,
    'generatedBy': 'tool/generate_stretch_catalog.dart',
    'licenseId': 'project-owned',
    'source': 'generated-in-repository',
    'exercises': exercises.map((exercise) => exercise.toJson()).toList(),
  };
  File(
    '${catalogDirectory.path}/stretch_catalog.v1.json',
  ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(catalog));

  stdout.writeln('Generated ${exercises.length} exercises and Lottie assets.');
}

Map<String, Object?> _animationFor(ExerciseSpec exercise) {
  final pose = _poseFor(exercise.motion);
  final seated = exercise.posture == 'seated';
  final hipY = seated ? 276.0 : 278.0;

  return <String, Object?>{
    'v': '5.12.2',
    'fr': _frameRate,
    'ip': 0,
    'op': _endFrame,
    'w': 512,
    'h': 512,
    'nm': exercise.id,
    'ddd': 0,
    'assets': <Object?>[],
    'markers': <Object?>[],
    'layers': <Object?>[
      _backgroundLayer(),
      if (seated) _chairLayer(),
      _lineLayer(
        index: 2,
        name: 'Left leg',
        position: [244, hipY],
        length: seated ? 105 : 145,
        startRotation: pose.leftLegStart,
        middleRotation: pose.leftLegMiddle,
      ),
      _lineLayer(
        index: 3,
        name: 'Right leg',
        position: [268, hipY],
        length: seated ? 105 : 145,
        startRotation: pose.rightLegStart,
        middleRotation: pose.rightLegMiddle,
      ),
      _lineLayer(
        index: 4,
        name: 'Torso',
        position: [256, 164],
        length: 118,
        startRotation: pose.torsoStart,
        middleRotation: pose.torsoMiddle,
        verticalPath: true,
        width: 16,
      ),
      _lineLayer(
        index: 5,
        name: 'Left arm',
        position: [232, 176],
        length: 112,
        startRotation: pose.leftArmStart,
        middleRotation: pose.leftArmMiddle,
        width: 13,
      ),
      _lineLayer(
        index: 6,
        name: 'Right arm',
        position: [280, 176],
        length: 112,
        startRotation: pose.rightArmStart,
        middleRotation: pose.rightArmMiddle,
        width: 13,
      ),
      _headLayer(pose),
      _accentLayer(exercise.bodyPart),
    ],
    'meta': <String, Object?>{
      'exerciseId': exercise.id,
      'bodyPart': exercise.bodyPart,
      'posture': exercise.posture,
      'licenseId': 'project-owned',
      'source': 'generated-in-repository',
    },
  };
}

Map<String, Object?> _backgroundLayer() => <String, Object?>{
  'ddd': 0,
  'ind': 1,
  'ty': 4,
  'nm': 'Background',
  'sr': 1,
  'ks': _staticTransform([256, 256]),
  'ao': 0,
  'shapes': <Object?>[
    {
      'ty': 'rc',
      'd': 1,
      's': {
        'a': 0,
        'k': [472, 472],
      },
      'p': {
        'a': 0,
        'k': [0, 0],
      },
      'r': {'a': 0, 'k': 44},
      'nm': 'Card',
    },
    {
      'ty': 'fl',
      'c': {
        'a': 0,
        'k': [0.93, 0.98, 0.96, 1],
      },
      'o': {'a': 0, 'k': 100},
      'r': 1,
      'nm': 'Background fill',
    },
  ],
  'ip': 0,
  'op': _endFrame,
  'st': 0,
  'bm': 0,
};

Map<String, Object?> _chairLayer() => <String, Object?>{
  'ddd': 0,
  'ind': 10,
  'ty': 4,
  'nm': 'Chair',
  'sr': 1,
  'ks': _staticTransform([256, 0]),
  'ao': 0,
  'shapes': <Object?>[
    _pathShape([
      [-105, 298],
      [105, 298],
      [105, 426],
    ]),
    _strokeShape([0.55, 0.61, 0.59, 1], 12),
  ],
  'ip': 0,
  'op': _endFrame,
  'st': 0,
  'bm': 0,
};

Map<String, Object?> _lineLayer({
  required int index,
  required String name,
  required List<num> position,
  required num length,
  required num startRotation,
  required num middleRotation,
  bool verticalPath = false,
  num width = 14,
}) => <String, Object?>{
  'ddd': 0,
  'ind': index,
  'ty': 4,
  'nm': name,
  'sr': 1,
  'ks': {
    'o': {'a': 0, 'k': 100},
    'r': _animatedNumber(startRotation, middleRotation),
    'p': {
      'a': 0,
      'k': [...position, 0],
    },
    'a': {
      'a': 0,
      'k': [0, 0, 0],
    },
    's': {
      'a': 0,
      'k': [100, 100, 100],
    },
  },
  'ao': 0,
  'shapes': <Object?>[
    _pathShape([
      [0, 0],
      verticalPath ? [0, length] : [length, 0],
    ]),
    _strokeShape([0.17, 0.48, 0.41, 1], width),
  ],
  'ip': 0,
  'op': _endFrame,
  'st': 0,
  'bm': 0,
};

Map<String, Object?> _headLayer(Pose pose) => <String, Object?>{
  'ddd': 0,
  'ind': 7,
  'ty': 4,
  'nm': 'Head',
  'sr': 1,
  'ks': {
    'o': {'a': 0, 'k': 100},
    'r': _animatedNumber(pose.headRotationStart, pose.headRotationMiddle),
    'p': _animatedVector(
      [256 + pose.headXStart, 112 + pose.headYStart, 0],
      [256 + pose.headXMiddle, 112 + pose.headYMiddle, 0],
    ),
    'a': {
      'a': 0,
      'k': [0, 0, 0],
    },
    's': {
      'a': 0,
      'k': [100, 100, 100],
    },
  },
  'ao': 0,
  'shapes': <Object?>[
    {
      'ty': 'el',
      'd': 1,
      's': {
        'a': 0,
        'k': [66, 66],
      },
      'p': {
        'a': 0,
        'k': [0, 0],
      },
      'nm': 'Head ellipse',
    },
    {
      'ty': 'fl',
      'c': {
        'a': 0,
        'k': [0.96, 0.72, 0.53, 1],
      },
      'o': {'a': 0, 'k': 100},
      'r': 1,
      'nm': 'Skin',
    },
    _strokeShape([0.17, 0.48, 0.41, 1], 7),
  ],
  'ip': 0,
  'op': _endFrame,
  'st': 0,
  'bm': 0,
};

Map<String, Object?> _accentLayer(String bodyPart) => <String, Object?>{
  'ddd': 0,
  'ind': 8,
  'ty': 4,
  'nm': 'Motion cue - $bodyPart',
  'sr': 1,
  'ks': _staticTransform([256, 448]),
  'ao': 0,
  'shapes': <Object?>[
    {
      'ty': 'el',
      'd': 1,
      's': {
        'a': 1,
        'k': _keyframes([22, 22], [42, 42]),
      },
      'p': {
        'a': 0,
        'k': [0, 0],
      },
      'nm': 'Breathing cue',
    },
    {
      'ty': 'st',
      'c': {
        'a': 0,
        'k': [0.95, 0.58, 0.24, 1],
      },
      'o': {'a': 0, 'k': 65},
      'w': {'a': 0, 'k': 7},
      'lc': 2,
      'lj': 2,
      'nm': 'Cue stroke',
    },
  ],
  'ip': 0,
  'op': _endFrame,
  'st': 0,
  'bm': 0,
};

Map<String, Object?> _pathShape(List<List<num>> vertices) => <String, Object?>{
  'ty': 'sh',
  'ks': {
    'a': 0,
    'k': {
      'i': List.generate(vertices.length, (_) => [0, 0]),
      'o': List.generate(vertices.length, (_) => [0, 0]),
      'v': vertices,
      'c': false,
    },
  },
  'nm': 'Path',
};

Map<String, Object?> _strokeShape(List<num> color, num width) =>
    <String, Object?>{
      'ty': 'st',
      'c': {'a': 0, 'k': color},
      'o': {'a': 0, 'k': 100},
      'w': {'a': 0, 'k': width},
      'lc': 2,
      'lj': 2,
      'ml': 4,
      'nm': 'Stroke',
    };

Map<String, Object?> _staticTransform(List<num> position) => <String, Object?>{
  'o': {'a': 0, 'k': 100},
  'r': {'a': 0, 'k': 0},
  'p': {
    'a': 0,
    'k': [...position, 0],
  },
  'a': {
    'a': 0,
    'k': [0, 0, 0],
  },
  's': {
    'a': 0,
    'k': [100, 100, 100],
  },
};

Map<String, Object?> _animatedNumber(num start, num middle) =>
    <String, Object?>{
      'a': 1,
      'k': _keyframes([start], [middle]),
    };

Map<String, Object?> _animatedVector(List<num> start, List<num> middle) =>
    <String, Object?>{'a': 1, 'k': _keyframes(start, middle)};

List<Map<String, Object?>> _keyframes(List<num> start, List<num> middle) => [
  {
    't': 0,
    's': start,
    'e': middle,
    'i': {
      'x': [0.667],
      'y': [1],
    },
    'o': {
      'x': [0.333],
      'y': [0],
    },
  },
  {
    't': 45,
    's': middle,
    'e': start,
    'i': {
      'x': [0.667],
      'y': [1],
    },
    'o': {
      'x': [0.333],
      'y': [0],
    },
  },
  {'t': _endFrame, 's': start},
];

Pose _poseFor(String motion) => switch (motion) {
  'chin_tuck' => const Pose(headXMiddle: -12),
  'neck_left' => const Pose(
    headXMiddle: -16,
    headYMiddle: 8,
    headRotationMiddle: -18,
  ),
  'neck_right' => const Pose(
    headXMiddle: 16,
    headYMiddle: 8,
    headRotationMiddle: 18,
  ),
  'neck_turn' => const Pose(headXMiddle: 13, headRotationMiddle: 10),
  'shoulder_roll' => const Pose(
    leftArmMiddle: 145,
    rightArmMiddle: 35,
    headYMiddle: -5,
  ),
  'cross_left' => const Pose(leftArmMiddle: 8, rightArmMiddle: 95),
  'cross_right' => const Pose(leftArmMiddle: 85, rightArmMiddle: 172),
  'chest_open' => const Pose(
    leftArmStart: 150,
    leftArmMiddle: 180,
    rightArmStart: 30,
    rightArmMiddle: 0,
  ),
  'upper_back' => const Pose(
    leftArmMiddle: 15,
    rightArmMiddle: 165,
    torsoMiddle: 7,
  ),
  'twist_left' => const Pose(
    leftArmStart: 180,
    leftArmMiddle: 165,
    rightArmStart: 0,
    rightArmMiddle: -15,
    torsoMiddle: -10,
  ),
  'twist_right' => const Pose(
    leftArmStart: 180,
    leftArmMiddle: 195,
    rightArmStart: 0,
    rightArmMiddle: 15,
    torsoMiddle: 10,
  ),
  'side_left' => const Pose(
    leftArmMiddle: -118,
    rightArmMiddle: 85,
    torsoMiddle: -14,
    headXMiddle: -10,
  ),
  'side_right' => const Pose(
    leftArmMiddle: 95,
    rightArmMiddle: -62,
    torsoMiddle: 14,
    headXMiddle: 10,
  ),
  'forward_reach' => const Pose(
    leftArmMiddle: 5,
    rightArmMiddle: 175,
    torsoMiddle: 18,
    headYMiddle: 18,
  ),
  'figure_four_left' => const Pose(
    leftLegStart: 130,
    leftLegMiddle: 22,
    rightLegStart: 48,
    rightLegMiddle: 48,
  ),
  'figure_four_right' => const Pose(
    leftLegStart: 132,
    leftLegMiddle: 132,
    rightLegStart: 50,
    rightLegMiddle: 158,
  ),
  'wrist_left_flex' => const Pose(
    leftArmStart: 155,
    leftArmMiddle: 175,
    rightArmStart: 25,
    rightArmMiddle: 10,
  ),
  'wrist_right_flex' => const Pose(
    leftArmStart: 155,
    leftArmMiddle: 170,
    rightArmStart: 25,
    rightArmMiddle: 5,
  ),
  'wrist_left_extend' => const Pose(
    leftArmStart: 150,
    leftArmMiddle: 125,
    rightArmStart: 30,
    rightArmMiddle: 15,
  ),
  'wrist_right_extend' => const Pose(
    leftArmStart: 150,
    leftArmMiddle: 165,
    rightArmStart: 30,
    rightArmMiddle: 55,
  ),
  'overhead' => const Pose(
    leftArmStart: 135,
    leftArmMiddle: -105,
    rightArmStart: 45,
    rightArmMiddle: -75,
    headYMiddle: -8,
  ),
  'calf_left' => const Pose(
    leftLegStart: 112,
    leftLegMiddle: 126,
    rightLegStart: 68,
    rightLegMiddle: 58,
    torsoMiddle: 6,
  ),
  'calf_right' => const Pose(
    leftLegStart: 112,
    leftLegMiddle: 122,
    rightLegStart: 68,
    rightLegMiddle: 54,
    torsoMiddle: 6,
  ),
  'ankle_circle' => const Pose(
    leftLegStart: 145,
    leftLegMiddle: 120,
    rightLegStart: 35,
    rightLegMiddle: 60,
  ),
  _ => const Pose(),
};

class Pose {
  const Pose({
    this.headXStart = 0,
    this.headXMiddle = 0,
    this.headYStart = 0,
    this.headYMiddle = 0,
    this.headRotationStart = 0,
    this.headRotationMiddle = 0,
    this.torsoStart = 0,
    this.torsoMiddle = 0,
    this.leftArmStart = 130,
    this.leftArmMiddle = 130,
    this.rightArmStart = 50,
    this.rightArmMiddle = 50,
    this.leftLegStart = 112,
    this.leftLegMiddle = 112,
    this.rightLegStart = 68,
    this.rightLegMiddle = 68,
  });

  final num headXStart;
  final num headXMiddle;
  final num headYStart;
  final num headYMiddle;
  final num headRotationStart;
  final num headRotationMiddle;
  final num torsoStart;
  final num torsoMiddle;
  final num leftArmStart;
  final num leftArmMiddle;
  final num rightArmStart;
  final num rightArmMiddle;
  final num leftLegStart;
  final num leftLegMiddle;
  final num rightLegStart;
  final num rightLegMiddle;
}

class ExerciseSpec {
  const ExerciseSpec({
    required this.id,
    required this.name,
    required this.bodyPart,
    required this.posture,
    required this.motion,
    required this.instructions,
    required this.accessibilityLabel,
    required this.contraindications,
    this.defaultDurationSeconds = 20,
    this.minDurationSeconds = 10,
    this.maxDurationSeconds = 30,
  });

  final String id;
  final String name;
  final String bodyPart;
  final String posture;
  final String motion;
  final String instructions;
  final String accessibilityLabel;
  final List<String> contraindications;
  final int defaultDurationSeconds;
  final int minDurationSeconds;
  final int maxDurationSeconds;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'bodyPart': bodyPart,
    'posture': posture,
    'difficulty': 'gentle',
    'defaultDurationSeconds': defaultDurationSeconds,
    'minDurationSeconds': minDurationSeconds,
    'maxDurationSeconds': maxDurationSeconds,
    'instructions': instructions,
    'safetyNote': '편안한 범위에서 천천히 움직이고 통증, 저림, 어지럼이 느껴지면 즉시 중단하세요.',
    'accessibilityLabel': accessibilityLabel,
    'contraindications': contraindications,
    'assetPath': 'assets/lottie/$id.json',
    'licenseId': 'project-owned',
    'source': 'generated-in-repository',
  };
}

const exercises = <ExerciseSpec>[
  ExerciseSpec(
    id: 'stretch_neck_chin_tuck',
    name: '턱 당기기',
    bodyPart: '목',
    posture: 'seated',
    motion: 'chin_tuck',
    instructions: '등을 세우고 시선은 정면에 둔 채 턱을 수평으로 부드럽게 뒤로 당깁니다.',
    accessibilityLabel: '앉은 자세에서 턱을 수평으로 천천히 뒤로 당겼다가 돌아옵니다.',
    contraindications: ['최근 목 수술 또는 급성 목 외상', '동작 중 팔 저림이나 심한 두통'],
  ),
  ExerciseSpec(
    id: 'stretch_neck_side_left',
    name: '왼쪽 목 옆 늘리기',
    bodyPart: '목',
    posture: 'seated',
    motion: 'neck_left',
    instructions: '왼쪽 귀를 왼쪽 어깨 쪽으로 천천히 기울이고 어깨는 내린 상태를 유지합니다.',
    accessibilityLabel: '앉은 자세에서 고개를 왼쪽으로 천천히 기울였다가 가운데로 돌아옵니다.',
    contraindications: ['급성 목 통증 또는 경추 손상', '어지럼이나 팔 저림'],
  ),
  ExerciseSpec(
    id: 'stretch_neck_side_right',
    name: '오른쪽 목 옆 늘리기',
    bodyPart: '목',
    posture: 'seated',
    motion: 'neck_right',
    instructions: '오른쪽 귀를 오른쪽 어깨 쪽으로 천천히 기울이고 어깨는 내린 상태를 유지합니다.',
    accessibilityLabel: '앉은 자세에서 고개를 오른쪽으로 천천히 기울였다가 가운데로 돌아옵니다.',
    contraindications: ['급성 목 통증 또는 경추 손상', '어지럼이나 팔 저림'],
  ),
  ExerciseSpec(
    id: 'stretch_neck_turn',
    name: '목 좌우 돌리기',
    bodyPart: '목',
    posture: 'seated',
    motion: 'neck_turn',
    instructions: '턱의 높이를 유지하며 통증 없는 범위에서 고개를 좌우로 천천히 돌립니다.',
    accessibilityLabel: '앉은 자세에서 고개를 왼쪽과 오른쪽으로 천천히 돌립니다.',
    contraindications: ['급성 목 통증 또는 경추 손상', '회전 시 어지럼이나 시야 이상'],
  ),
  ExerciseSpec(
    id: 'stretch_shoulder_roll',
    name: '어깨 돌리기',
    bodyPart: '어깨',
    posture: 'seated',
    motion: 'shoulder_roll',
    instructions: '양쪽 어깨를 귀 쪽으로 올린 뒤 뒤쪽과 아래쪽으로 천천히 원을 그립니다.',
    accessibilityLabel: '앉은 자세에서 양쪽 어깨로 천천히 뒤쪽 원을 그립니다.',
    contraindications: ['최근 어깨 수술 또는 탈구', '팔을 움직일 때 날카로운 통증'],
  ),
  ExerciseSpec(
    id: 'stretch_shoulder_cross_left',
    name: '왼팔 가슴 앞으로 당기기',
    bodyPart: '어깨',
    posture: 'seated',
    motion: 'cross_left',
    instructions: '왼팔을 가슴 앞으로 보내고 오른팔로 팔꿈치 위쪽을 가볍게 받쳐 몸 쪽으로 당깁니다.',
    accessibilityLabel: '앉은 자세에서 왼팔을 가슴 앞을 가로질러 부드럽게 당깁니다.',
    contraindications: ['왼쪽 어깨 급성 손상 또는 탈구', '팔의 감각 저하'],
  ),
  ExerciseSpec(
    id: 'stretch_shoulder_cross_right',
    name: '오른팔 가슴 앞으로 당기기',
    bodyPart: '어깨',
    posture: 'seated',
    motion: 'cross_right',
    instructions: '오른팔을 가슴 앞으로 보내고 왼팔로 팔꿈치 위쪽을 가볍게 받쳐 몸 쪽으로 당깁니다.',
    accessibilityLabel: '앉은 자세에서 오른팔을 가슴 앞을 가로질러 부드럽게 당깁니다.',
    contraindications: ['오른쪽 어깨 급성 손상 또는 탈구', '팔의 감각 저하'],
  ),
  ExerciseSpec(
    id: 'stretch_chest_open_seated',
    name: '앉아서 가슴 열기',
    bodyPart: '어깨',
    posture: 'seated',
    motion: 'chest_open',
    instructions: '등을 세우고 양팔을 옆으로 열어 손바닥이 앞을 향하게 한 뒤 날개뼈를 가볍게 모읍니다.',
    accessibilityLabel: '앉은 자세에서 양팔을 옆으로 열어 가슴 앞쪽을 부드럽게 폅니다.',
    contraindications: ['급성 어깨 또는 가슴 통증', '최근 흉부 수술'],
  ),
  ExerciseSpec(
    id: 'stretch_upper_back_reach',
    name: '등 위쪽 밀어내기',
    bodyPart: '등',
    posture: 'seated',
    motion: 'upper_back',
    instructions: '두 손을 앞으로 뻗고 등을 살짝 둥글게 하며 날개뼈 사이를 부드럽게 넓힙니다.',
    accessibilityLabel: '앉은 자세에서 두 팔을 앞으로 뻗고 등 위쪽을 부드럽게 둥글게 만듭니다.',
    contraindications: ['급성 등 통증 또는 척추 손상', '팔을 뻗을 때 저림'],
  ),
  ExerciseSpec(
    id: 'stretch_thoracic_twist_left',
    name: '앉아서 왼쪽 등 돌리기',
    bodyPart: '등',
    posture: 'seated',
    motion: 'twist_left',
    instructions: '골반은 정면에 두고 가슴과 어깨를 왼쪽으로 천천히 돌립니다.',
    accessibilityLabel: '앉은 자세에서 골반은 고정하고 상체만 왼쪽으로 천천히 돌립니다.',
    contraindications: ['급성 허리 또는 등 통증', '최근 척추 수술', '회전 시 방사통'],
  ),
  ExerciseSpec(
    id: 'stretch_thoracic_twist_right',
    name: '앉아서 오른쪽 등 돌리기',
    bodyPart: '등',
    posture: 'seated',
    motion: 'twist_right',
    instructions: '골반은 정면에 두고 가슴과 어깨를 오른쪽으로 천천히 돌립니다.',
    accessibilityLabel: '앉은 자세에서 골반은 고정하고 상체만 오른쪽으로 천천히 돌립니다.',
    contraindications: ['급성 허리 또는 등 통증', '최근 척추 수술', '회전 시 방사통'],
  ),
  ExerciseSpec(
    id: 'stretch_side_bend_left',
    name: '서서 왼쪽 옆구리 늘리기',
    bodyPart: '허리',
    posture: 'standing',
    motion: 'side_left',
    instructions: '발을 안정적으로 두고 오른팔을 머리 위로 올린 뒤 상체를 왼쪽으로 조금 기울입니다.',
    accessibilityLabel: '선 자세에서 오른팔을 위로 올리고 상체를 왼쪽으로 천천히 기울입니다.',
    contraindications: ['급성 허리 통증', '균형 장애 또는 어지럼', '최근 척추 수술'],
  ),
  ExerciseSpec(
    id: 'stretch_side_bend_right',
    name: '서서 오른쪽 옆구리 늘리기',
    bodyPart: '허리',
    posture: 'standing',
    motion: 'side_right',
    instructions: '발을 안정적으로 두고 왼팔을 머리 위로 올린 뒤 상체를 오른쪽으로 조금 기울입니다.',
    accessibilityLabel: '선 자세에서 왼팔을 위로 올리고 상체를 오른쪽으로 천천히 기울입니다.',
    contraindications: ['급성 허리 통증', '균형 장애 또는 어지럼', '최근 척추 수술'],
  ),
  ExerciseSpec(
    id: 'stretch_forward_reach_seated',
    name: '앉아서 앞으로 뻗기',
    bodyPart: '등',
    posture: 'seated',
    motion: 'forward_reach',
    instructions: '발을 바닥에 두고 두 팔을 앞으로 뻗으며 엉덩이는 의자에 둔 채 등을 편안하게 늘립니다.',
    accessibilityLabel: '앉은 자세에서 두 팔을 앞으로 뻗고 등을 천천히 늘립니다.',
    contraindications: ['급성 허리 또는 등 통증', '어지럼', '앞으로 숙일 때 방사통'],
  ),
  ExerciseSpec(
    id: 'stretch_figure_four_left',
    name: '앉아서 왼쪽 엉덩이 늘리기',
    bodyPart: '엉덩이',
    posture: 'seated',
    motion: 'figure_four_left',
    instructions: '왼쪽 발목을 오른쪽 허벅지 위에 올리고 등을 편 채 상체를 조금 앞으로 기울입니다.',
    accessibilityLabel: '앉은 자세에서 왼쪽 발목을 반대쪽 허벅지에 올리고 천천히 앞으로 기울입니다.',
    contraindications: ['최근 왼쪽 고관절 또는 무릎 수술', '고관절 또는 무릎의 날카로운 통증'],
  ),
  ExerciseSpec(
    id: 'stretch_figure_four_right',
    name: '앉아서 오른쪽 엉덩이 늘리기',
    bodyPart: '엉덩이',
    posture: 'seated',
    motion: 'figure_four_right',
    instructions: '오른쪽 발목을 왼쪽 허벅지 위에 올리고 등을 편 채 상체를 조금 앞으로 기울입니다.',
    accessibilityLabel: '앉은 자세에서 오른쪽 발목을 반대쪽 허벅지에 올리고 천천히 앞으로 기울입니다.',
    contraindications: ['최근 오른쪽 고관절 또는 무릎 수술', '고관절 또는 무릎의 날카로운 통증'],
  ),
  ExerciseSpec(
    id: 'stretch_wrist_flexor_left',
    name: '왼쪽 손목 안쪽 늘리기',
    bodyPart: '손목',
    posture: 'seated',
    motion: 'wrist_left_flex',
    instructions: '왼팔을 앞으로 뻗고 손바닥을 위로 향한 뒤 오른손으로 손가락을 아래쪽으로 가볍게 당깁니다.',
    accessibilityLabel: '왼팔을 앞으로 뻗고 반대손으로 왼손 손가락을 아래로 부드럽게 당깁니다.',
    contraindications: ['최근 왼쪽 손목 골절 또는 수술', '손가락 저림 또는 감각 저하'],
  ),
  ExerciseSpec(
    id: 'stretch_wrist_flexor_right',
    name: '오른쪽 손목 안쪽 늘리기',
    bodyPart: '손목',
    posture: 'seated',
    motion: 'wrist_right_flex',
    instructions: '오른팔을 앞으로 뻗고 손바닥을 위로 향한 뒤 왼손으로 손가락을 아래쪽으로 가볍게 당깁니다.',
    accessibilityLabel: '오른팔을 앞으로 뻗고 반대손으로 오른손 손가락을 아래로 부드럽게 당깁니다.',
    contraindications: ['최근 오른쪽 손목 골절 또는 수술', '손가락 저림 또는 감각 저하'],
  ),
  ExerciseSpec(
    id: 'stretch_wrist_extensor_left',
    name: '왼쪽 손목 바깥쪽 늘리기',
    bodyPart: '손목',
    posture: 'seated',
    motion: 'wrist_left_extend',
    instructions: '왼팔을 앞으로 뻗고 손바닥을 아래로 향한 뒤 오른손으로 손등을 몸 쪽으로 가볍게 당깁니다.',
    accessibilityLabel: '왼팔을 앞으로 뻗고 반대손으로 왼손 손등을 몸 쪽으로 부드럽게 당깁니다.',
    contraindications: ['최근 왼쪽 손목 골절 또는 수술', '손가락 저림 또는 감각 저하'],
  ),
  ExerciseSpec(
    id: 'stretch_wrist_extensor_right',
    name: '오른쪽 손목 바깥쪽 늘리기',
    bodyPart: '손목',
    posture: 'seated',
    motion: 'wrist_right_extend',
    instructions: '오른팔을 앞으로 뻗고 손바닥을 아래로 향한 뒤 왼손으로 손등을 몸 쪽으로 가볍게 당깁니다.',
    accessibilityLabel: '오른팔을 앞으로 뻗고 반대손으로 오른손 손등을 몸 쪽으로 부드럽게 당깁니다.',
    contraindications: ['최근 오른쪽 손목 골절 또는 수술', '손가락 저림 또는 감각 저하'],
  ),
  ExerciseSpec(
    id: 'stretch_overhead_reach',
    name: '전신 위로 뻗기',
    bodyPart: '전신',
    posture: 'standing',
    motion: 'overhead',
    instructions: '발을 안정적으로 두고 양팔을 머리 위로 천천히 올리며 몸통을 길게 늘립니다.',
    accessibilityLabel: '선 자세에서 양팔을 머리 위로 천천히 올려 전신을 길게 늘립니다.',
    contraindications: ['어깨를 머리 위로 올릴 때 통증', '균형 장애 또는 어지럼'],
  ),
  ExerciseSpec(
    id: 'stretch_calf_wall_left',
    name: '왼쪽 종아리 늘리기',
    bodyPart: '종아리',
    posture: 'standing',
    motion: 'calf_left',
    instructions: '벽을 짚고 왼발을 뒤로 보내 뒤꿈치를 바닥에 둔 채 앞쪽 무릎을 조금 굽힙니다.',
    accessibilityLabel: '벽을 짚은 선 자세에서 왼발을 뒤로 보내 뒤꿈치를 바닥 쪽으로 누릅니다.',
    contraindications: ['최근 왼쪽 발목 또는 아킬레스건 손상', '서 있기 어려운 균형 장애'],
  ),
  ExerciseSpec(
    id: 'stretch_calf_wall_right',
    name: '오른쪽 종아리 늘리기',
    bodyPart: '종아리',
    posture: 'standing',
    motion: 'calf_right',
    instructions: '벽을 짚고 오른발을 뒤로 보내 뒤꿈치를 바닥에 둔 채 앞쪽 무릎을 조금 굽힙니다.',
    accessibilityLabel: '벽을 짚은 선 자세에서 오른발을 뒤로 보내 뒤꿈치를 바닥 쪽으로 누릅니다.',
    contraindications: ['최근 오른쪽 발목 또는 아킬레스건 손상', '서 있기 어려운 균형 장애'],
  ),
  ExerciseSpec(
    id: 'stretch_ankle_circle_seated',
    name: '앉아서 발목 돌리기',
    bodyPart: '발목',
    posture: 'seated',
    motion: 'ankle_circle',
    instructions: '의자에 안정적으로 앉아 한쪽 발을 살짝 들고 발목으로 작은 원을 천천히 그린 뒤 반대쪽도 반복합니다.',
    accessibilityLabel: '앉은 자세에서 한쪽 발을 들고 발목으로 작은 원을 그린 뒤 반대쪽을 반복합니다.',
    contraindications: ['최근 발목 골절 또는 수술', '회전 시 날카로운 통증 또는 붓기'],
  ),
];
