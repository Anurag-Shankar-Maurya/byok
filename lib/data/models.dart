class ChatProvider {
  final String slug;
  final String name;
  final String displayName;
  final String baseUrl;
  final String adapterName;
  final String pricingStrategy;
  final List<String> ignoredModels;
  final String? iconUrl;
  final bool isFromAsset;

  ChatProvider({
    required this.slug,
    required this.name,
    required this.displayName,
    required this.baseUrl,
    required this.adapterName,
    required this.pricingStrategy,
    this.ignoredModels = const [],
    this.iconUrl,
    this.isFromAsset = true,
  });

  factory ChatProvider.fromJson(Map<String, dynamic> j) {
    String? rawIconUrl = (j['icon'] as Map?)?['url'] as String?;
    if (rawIconUrl != null && !rawIconUrl.startsWith('http') && rawIconUrl.startsWith('/')) {
      rawIconUrl = 'https://openrouter.ai$rawIconUrl';
    }
    return ChatProvider(
      slug: j['slug'] as String,
      name: j['name'] as String,
      displayName: (j['displayName'] ?? j['name']) as String,
      baseUrl: j['baseUrl'] as String,
      adapterName: (j['adapterName'] ?? '') as String,
      pricingStrategy: (j['pricingStrategy'] ?? 'openai_chat_completions') as String,
      ignoredModels: ((j['ignoredProviderModels'] as List?) ?? []).cast<String>(),
      iconUrl: rawIconUrl,
      isFromAsset: true,
    );
  }

  String get letter {
    final n = displayName.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    return n.isEmpty ? '?' : n[0].toUpperCase();
  }
}

class ApiKey {
  final String id; // unique UUID per key entry
  final String providerSlug;
  final String key;
  final String? label;
  final KeyStatus status;
  final String? baseUrl;
  ApiKey({
    required this.id,
    required this.providerSlug,
    required this.key,
    this.label,
    this.status = KeyStatus.idle,
    this.baseUrl,
  });

  String get masked {
    if (key.length < 8) return '••••';
    return '${key.substring(0, 3)}${'•' * 19}${key.substring(key.length - 3)}';
  }

  String get displayName => label?.isNotEmpty == true ? label! : providerSlug;

  ApiKey copyWith({String? key, String? label, KeyStatus? status, String? baseUrl}) =>
      ApiKey(
        id: id,
        providerSlug: providerSlug,
        key: key ?? this.key,
        label: label ?? this.label,
        status: status ?? this.status,
        baseUrl: baseUrl ?? this.baseUrl,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'providerSlug': providerSlug,
        'key': key,
        'label': label,
        'status': status.name,
        'baseUrl': baseUrl,
      };

  factory ApiKey.fromJson(Map<String, dynamic> j) => ApiKey(
        id: j['id'],
        providerSlug: j['providerSlug'],
        key: j['key'],
        label: j['label'],
        status: KeyStatus.values.firstWhere((e) => e.name == j['status'], orElse: () => KeyStatus.idle),
        baseUrl: j['baseUrl'],
      );
}

enum KeyStatus { idle, active, error }

class AiModel {
  final String id; // keyId + ':' + raw model id
  final String name;
  final String keyId; // references ApiKey.id
  final String providerSlug; // for adapter/catalog lookup
  final String? badge;
  final String? price;
  final bool enabled;

  AiModel({
    required this.id,
    required this.name,
    required this.keyId,
    required this.providerSlug,
    this.badge,
    this.price,
    this.enabled = true,
  });

  String get rawModelId => id.contains(':') ? id.split(':').sublist(1).join(':') : id;

  AiModel copyWith({bool? enabled}) =>
      AiModel(id: id, name: name, keyId: keyId, providerSlug: providerSlug, badge: badge, price: price, enabled: enabled ?? this.enabled);

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'keyId': keyId,
        'providerSlug': providerSlug,
        'badge': badge,
        'price': price,
        'enabled': enabled,
      };

  factory AiModel.fromJson(Map<String, dynamic> j) => AiModel(
        id: j['id'],
        name: j['name'],
        keyId: j['keyId'] ?? j['providerSlug'] ?? '',
        providerSlug: j['providerSlug'] ?? '',
        badge: j['badge'],
        price: j['price'],
        enabled: j['enabled'] ?? true,
      );
}

enum MessageRole { user, assistant, error }

abstract class MessagePart {
  Map<String, dynamic> toJson();
  factory MessagePart.fromJson(Map<String, dynamic> j) {
    switch (j['type']) {
      case 'text':
        return TextPart(j['text'] ?? '');
      case 'thinking':
        return ThinkingPart(j['thought'] ?? '', j['isThinking'] ?? false, durationMs: j['durationMs'] ?? 0);
      case 'image':
        return ImagePart(j['uri'] ?? '');
      case 'file':
        return FilePart(j['name'] ?? '', j['uri'] ?? '', j['sizeBytes'] ?? 0);
      default:
        return TextPart('');
    }
  }
}

class TextPart implements MessagePart {
  String text;
  TextPart(this.text);
  @override
  Map<String, dynamic> toJson() => {'type': 'text', 'text': text};
}

class ThinkingPart implements MessagePart {
  String thought;
  bool isThinking;
  int durationMs;
  ThinkingPart(this.thought, this.isThinking, {this.durationMs = 0});
  @override
  Map<String, dynamic> toJson() => {
    'type': 'thinking', 
    'thought': thought, 
    'isThinking': isThinking, 
    'durationMs': durationMs
  };
}

class ImagePart implements MessagePart {
  String uri;
  ImagePart(this.uri);
  @override
  Map<String, dynamic> toJson() => {'type': 'image', 'uri': uri};
}

class FilePart implements MessagePart {
  String name;
  String uri;
  int sizeBytes;
  FilePart(this.name, this.uri, this.sizeBytes);
  @override
  Map<String, dynamic> toJson() => {'type': 'file', 'name': name, 'uri': uri, 'sizeBytes': sizeBytes};
}

class Message {
  final String id;
  final MessageRole role;
  List<MessagePart> parts;
  final DateTime createdAt;
  double? cost;

  Message({required this.id, required this.role, List<MessagePart>? parts, DateTime? createdAt, this.cost})
      : parts = parts ?? [],
        createdAt = createdAt ?? DateTime.now();

  String get content => parts.whereType<TextPart>().map((e) => e.text).join('\n');

  Map<String, dynamic> toJson() => {
        'id': id,
        'role': role.name,
        'parts': parts.map((p) => p.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
        'content': content, // fallback for legacy logic
        if (cost != null) 'cost': cost,
      };
      
  factory Message.fromJson(Map<String, dynamic> j) {
    List<MessagePart> loadedParts = [];
    if (j['parts'] != null) {
      loadedParts = (j['parts'] as List).map((e) => MessagePart.fromJson(e)).toList();
    } else if (j['content'] != null) {
      loadedParts = [TextPart(j['content'])];
    }
    return Message(
      id: j['id'],
      role: MessageRole.values.firstWhere((r) => r.name == j['role']),
      parts: loadedParts,
      createdAt: DateTime.parse(j['createdAt']),
      cost: j['cost']?.toDouble(),
    );
  }
}

class Chat {
  final String id;
  String title;
  final List<List<Message>> branches;
  int activeBranchIndex;
  bool pinned;
  String modelId;
  final DateTime createdAt;
  DateTime updatedAt;

  Chat({
    required this.id,
    required this.title,
    required this.modelId,
    List<List<Message>>? branches,
    List<Message>? messages,
    this.activeBranchIndex = 0,
    this.pinned = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : branches = branches ?? (messages != null ? [messages] : [[]]),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  List<Message> get messages => branches[activeBranchIndex];

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'modelId': modelId,
        'pinned': pinned,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'activeBranchIndex': activeBranchIndex,
        'branches': branches.map((b) => b.map((m) => m.toJson()).toList()).toList(),
        'messages': messages.map((m) => m.toJson()).toList(),
      };

  factory Chat.fromJson(Map<String, dynamic> j) {
    List<List<Message>>? parsedBranches;
    if (j['branches'] != null) {
      final List rawBranches = j['branches'] as List;
      parsedBranches = rawBranches.map((b) {
        final List rawMsgList = b as List;
        return rawMsgList.map((e) => Message.fromJson(e as Map<String, dynamic>)).toList();
      }).toList();
    } else if (j['messages'] != null) {
      parsedBranches = [
        (j['messages'] as List).map((e) => Message.fromJson(e as Map<String, dynamic>)).toList()
      ];
    }

    return Chat(
      id: j['id'],
      title: j['title'],
      modelId: j['modelId'],
      pinned: j['pinned'] ?? false,
      createdAt: DateTime.parse(j['createdAt']),
      updatedAt: DateTime.parse(j['updatedAt']),
      activeBranchIndex: j['activeBranchIndex'] ?? 0,
      branches: parsedBranches,
    );
  }
}

class ChatChunk {
  final String? deltaText;
  final String? thinkingText;
  final bool done;
  final int? statusCode;
  final String? errorMessage;
  ChatChunk({this.deltaText, this.thinkingText, this.done = false, this.statusCode, this.errorMessage});
}
