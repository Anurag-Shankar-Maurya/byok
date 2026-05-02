class ChatProvider {
  final String slug;
  final String name;
  final String displayName;
  final String baseUrl;
  final String adapterName;
  final String pricingStrategy;
  final List<String> ignoredModels;
  final String? iconUrl;

  ChatProvider({
    required this.slug,
    required this.name,
    required this.displayName,
    required this.baseUrl,
    required this.adapterName,
    required this.pricingStrategy,
    this.ignoredModels = const [],
    this.iconUrl,
  });

  factory ChatProvider.fromJson(Map<String, dynamic> j) => ChatProvider(
        slug: j['slug'] as String,
        name: j['name'] as String,
        displayName: (j['displayName'] ?? j['name']) as String,
        baseUrl: j['baseUrl'] as String,
        adapterName: (j['adapterName'] ?? '') as String,
        pricingStrategy: (j['pricingStrategy'] ?? 'openai_chat_completions') as String,
        ignoredModels: ((j['ignoredProviderModels'] as List?) ?? []).cast<String>(),
        iconUrl: (j['icon'] as Map?)?['url'] as String?,
      );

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
  ApiKey({required this.id, required this.providerSlug, required this.key, this.label, this.status = KeyStatus.idle});

  String get masked {
    if (key.length < 8) return '••••';
    return '${key.substring(0, 3)}${'•' * 19}${key.substring(key.length - 3)}';
  }

  String get displayName => label?.isNotEmpty == true ? label! : providerSlug;

  ApiKey copyWith({String? key, String? label, KeyStatus? status}) =>
      ApiKey(id: id, providerSlug: providerSlug, key: key ?? this.key, label: label ?? this.label, status: status ?? this.status);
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

class Message {
  final String id;
  final MessageRole role;
  String content;
  final DateTime createdAt;
  Message({required this.id, required this.role, required this.content, DateTime? createdAt})
      : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'role': role.name,
        'content': content,
        'createdAt': createdAt.toIso8601String(),
      };
  factory Message.fromJson(Map<String, dynamic> j) => Message(
        id: j['id'],
        role: MessageRole.values.firstWhere((r) => r.name == j['role']),
        content: j['content'],
        createdAt: DateTime.parse(j['createdAt']),
      );
}

class Chat {
  final String id;
  String title;
  final List<Message> messages;
  bool pinned;
  String modelId;
  final DateTime createdAt;
  DateTime updatedAt;
  Chat({
    required this.id,
    required this.title,
    required this.modelId,
    List<Message>? messages,
    this.pinned = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : messages = messages ?? [],
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'modelId': modelId,
        'pinned': pinned,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'messages': messages.map((m) => m.toJson()).toList(),
      };
  factory Chat.fromJson(Map<String, dynamic> j) => Chat(
        id: j['id'],
        title: j['title'],
        modelId: j['modelId'],
        pinned: j['pinned'] ?? false,
        createdAt: DateTime.parse(j['createdAt']),
        updatedAt: DateTime.parse(j['updatedAt']),
        messages: ((j['messages'] as List?) ?? []).map((e) => Message.fromJson(e)).toList(),
      );
}

class ChatChunk {
  final String? deltaText;
  final bool done;
  final int? statusCode;
  final String? errorMessage;
  ChatChunk({this.deltaText, this.done = false, this.statusCode, this.errorMessage});
}
