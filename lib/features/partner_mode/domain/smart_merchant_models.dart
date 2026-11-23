class SmartMerchantHealth {
  final int score;
  final int itemCount;
  final Map<String, int> factors;
  final List<SmartMerchantTask> tasks;

  const SmartMerchantHealth({
    required this.score,
    required this.itemCount,
    required this.factors,
    required this.tasks,
  });

  factory SmartMerchantHealth.fromJson(Map<String, dynamic> json) {
    final factorsRaw = json['factors'];
    final factors = <String, int>{};
    if (factorsRaw is Map) {
      for (final entry in factorsRaw.entries) {
        factors[entry.key.toString()] =
            (entry.value as num?)?.toInt() ?? 0;
      }
    }
    return SmartMerchantHealth(
      score: (json['score'] as num?)?.toInt() ?? 0,
      itemCount: (json['item_count'] as num?)?.toInt() ?? 0,
      factors: factors,
      tasks: (json['tasks'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => SmartMerchantTask.fromJson(
                Map<String, dynamic>.from(e),
              ))
          .toList(),
    );
  }
}

class SmartMerchantTask {
  final String key;
  final String title;
  final int points;

  const SmartMerchantTask({
    required this.key,
    required this.title,
    required this.points,
  });

  factory SmartMerchantTask.fromJson(Map<String, dynamic> json) {
    return SmartMerchantTask(
      key: (json['key'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      points: (json['points'] as num?)?.toInt() ?? 0,
    );
  }
}

class SmartMerchantSnapshot {
  final SmartMerchantHealth health;
  final String sellerId;
  final List<Map<String, dynamic>> imports;
  final Map<String, dynamic> capabilities;

  const SmartMerchantSnapshot({
    required this.health,
    required this.sellerId,
    required this.imports,
    required this.capabilities,
  });

  factory SmartMerchantSnapshot.fromJson(Map<String, dynamic> json) {
    final seller = json['seller'];
    return SmartMerchantSnapshot(
      health: SmartMerchantHealth.fromJson(
        Map<String, dynamic>.from(
          json['health'] as Map? ?? const {},
        ),
      ),
      sellerId: seller is Map ? (seller['id'] ?? '').toString() : '',
      imports: (json['imports'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(),
      capabilities: Map<String, dynamic>.from(
        json['capabilities'] as Map? ?? const {},
      ),
    );
  }
}

class SmartBarcodeDraftResult {
  final bool found;
  final bool trusted;
  final Map<String, dynamic> import;
  final Map<String, dynamic> draft;

  const SmartBarcodeDraftResult({
    required this.found,
    required this.trusted,
    required this.import,
    required this.draft,
  });

  factory SmartBarcodeDraftResult.fromJson(Map<String, dynamic> json) {
    return SmartBarcodeDraftResult(
      found: json['found'] == true,
      trusted: json['trusted'] == true,
      import: Map<String, dynamic>.from(
        json['import'] as Map? ?? const {},
      ),
      draft: Map<String, dynamic>.from(
        json['draft'] as Map? ?? const {},
      ),
    );
  }
}
