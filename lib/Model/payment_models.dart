/// Shared JSON parsing helpers for payment, creator revenue, and admin models.
int _parseInt(dynamic value, int fallback) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim()) ?? fallback;
  return fallback;
}

int _parsePaise(
  Map<String, dynamic> json, {
  List<String> paiseKeys = const [],
  List<String> inrKeys = const [],
  int fallbackPaise = 0,
}) {
  for (final key in paiseKeys) {
    if (json.containsKey(key) && json[key] != null) {
      return _parseInt(json[key], fallbackPaise);
    }
  }
  for (final key in inrKeys) {
    final value = json[key];
    if (value != null) {
      if (value is num) return (value * 100).round();
      final parsed = double.tryParse(value.toString().trim());
      if (parsed != null) return (parsed * 100).round();
    }
  }
  return fallbackPaise;
}

String? _parseNullableString(dynamic value) {
  final str = value?.toString().trim();
  return (str == null || str.isEmpty) ? null : str;
}

bool _parseBool(dynamic value, bool fallback) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final lower = value.trim().toLowerCase();
    if (lower == 'true' || lower == '1') return true;
    if (lower == 'false' || lower == '0') return false;
  }
  return fallback;
}

class MangaPaymentStatus {
  const MangaPaymentStatus({
    required this.mangaId,
    required this.unlocked,
    required this.pending,
    this.lastRejectionReason,
    required this.freeChapterLimit,
    required this.unlockPriceInr,
    required this.upiId,
    required this.payeeName,
  });

  final int mangaId;
  final bool unlocked;
  final bool pending;
  final String? lastRejectionReason;
  final int freeChapterLimit;
  final int unlockPriceInr;
  final String upiId;
  final String payeeName;

  static const int guestFreeChapterLimit = 3;

  bool requiresLoginForChapter(int chapterNumber, {required bool isLoggedIn}) {
    return !isLoggedIn && chapterNumber > guestFreeChapterLimit;
  }

  bool requiresPaymentForChapter(
    int chapterNumber, {
    required bool isLoggedIn,
  }) {
    return isLoggedIn && !unlocked && chapterNumber > freeChapterLimit;
  }

  MangaPaymentStatus copyWith({
    int? mangaId,
    bool? unlocked,
    bool? pending,
    String? lastRejectionReason,
    bool clearRejectionReason = false,
    int? freeChapterLimit,
    int? unlockPriceInr,
    String? upiId,
    String? payeeName,
  }) {
    return MangaPaymentStatus(
      mangaId: mangaId ?? this.mangaId,
      unlocked: unlocked ?? this.unlocked,
      pending: pending ?? this.pending,
      lastRejectionReason: clearRejectionReason
          ? null
          : (lastRejectionReason ?? this.lastRejectionReason),
      freeChapterLimit: freeChapterLimit ?? this.freeChapterLimit,
      unlockPriceInr: unlockPriceInr ?? this.unlockPriceInr,
      upiId: upiId ?? this.upiId,
      payeeName: payeeName ?? this.payeeName,
    );
  }

  factory MangaPaymentStatus.fromJson(Map<String, dynamic> json) {
    final statusStr = (json['status'] ?? '').toString().toUpperCase();
    final isPending = _parseBool(json['pending'], statusStr == 'PENDING');
    final isUnlocked = _parseBool(json['unlocked'], statusStr == 'APPROVED');

    final pricePaise = _parsePaise(
      json,
      paiseKeys: ['unlockPricePaise', 'pricePaise'],
      inrKeys: ['unlockPriceInr', 'priceInr'],
      fallbackPaise: 1500,
    );

    return MangaPaymentStatus(
      mangaId: _parseInt(json['mangaId'], 0),
      unlocked: isUnlocked,
      pending: isPending,
      lastRejectionReason: _parseNullableString(json['lastRejectionReason']),
      freeChapterLimit: _parseInt(json['freeChapterLimit'], 15),
      unlockPriceInr: json.containsKey('unlockPriceInr')
          ? _parseInt(json['unlockPriceInr'], 15)
          : (pricePaise ~/ 100),
      upiId: (json['upiId'] ?? '').toString().trim(),
      payeeName: (json['payeeName'] ?? 'FlipLeaf').toString().trim(),
    );
  }
}

class AdminOverviewMetrics {
  const AdminOverviewMetrics({
    required this.active24h,
    required this.active7d,
    required this.totalUsers,
    required this.platformProfitPaise,
    required this.grossRevenuePaise,
    required this.pendingApprovals,
    required this.pendingPayouts,
    required this.unpaidCreatorBalancePaise,
  });

  final int active24h;
  final int active7d;
  final int totalUsers;
  final int platformProfitPaise;
  final int grossRevenuePaise;
  final int pendingApprovals;
  final int pendingPayouts;
  final int unpaidCreatorBalancePaise;

  factory AdminOverviewMetrics.fromJson(Map<String, dynamic> json) {
    return AdminOverviewMetrics(
      active24h: _parseInt(
        json['active24h'] ?? json['activeUsers24h'],
        0,
      ),
      active7d: _parseInt(
        json['active7d'] ?? json['activeUsers7d'],
        0,
      ),
      totalUsers: _parseInt(
        json['totalUsers'] ?? json['usersTotal'],
        0,
      ),
      platformProfitPaise: _parsePaise(
        json,
        paiseKeys: ['platformProfitPaise', 'netRevenuePaise'],
        inrKeys: ['platformProfitInr', 'netRevenueInr'],
      ),
      grossRevenuePaise: _parsePaise(
        json,
        paiseKeys: ['grossRevenuePaise', 'totalRevenuePaise'],
        inrKeys: ['grossRevenueInr', 'totalRevenueInr'],
      ),
      pendingApprovals: _parseInt(
        json['pendingApprovals'] ?? json['pendingRequests'],
        0,
      ),
      pendingPayouts: _parseInt(
        json['pendingPayouts'] ?? json['pendingPayoutRequests'],
        0,
      ),
      unpaidCreatorBalancePaise: _parsePaise(
        json,
        paiseKeys: [
          'unpaidCreatorBalancePaise',
          'creatorUnpaidBalancePaise',
          'unpaidBalancePaise',
        ],
        inrKeys: ['unpaidCreatorBalanceInr', 'unpaidBalanceInr'],
      ),
    );
  }
}

class AdminPaymentRequest {
  const AdminPaymentRequest({
    required this.requestId,
    required this.userId,
    this.userName,
    required this.userEmail,
    required this.mangaId,
    required this.mangaTitle,
    required this.amountPaise,
    required this.status,
    this.rejectionReason,
    this.createdAt,
  });

  final int requestId;
  final int userId;
  final String? userName;
  final String userEmail;
  final int mangaId;
  final String mangaTitle;
  final int amountPaise;
  final String status;
  final String? rejectionReason;
  final String? createdAt;

  bool get isPending => status.toUpperCase() == 'PENDING';
  bool get isApproved => status.toUpperCase() == 'APPROVED';
  bool get isRejected => status.toUpperCase() == 'REJECTED';

  String get userDisplayLabel {
    if (userName != null && userName!.isNotEmpty) {
      return '$userName • $userEmail';
    }
    return userEmail;
  }

  factory AdminPaymentRequest.fromJson(Map<String, dynamic> json) {
    return AdminPaymentRequest(
      requestId: _parseInt(json['requestId'] ?? json['id'], 0),
      userId: _parseInt(json['userId'], 0),
      userName: _parseNullableString(json['userName'] ?? json['username']),
      userEmail: (json['userEmail'] ?? '').toString().trim(),
      mangaId: _parseInt(json['mangaId'], 0),
      mangaTitle: (json['mangaTitle'] ?? 'Untitled Series').toString(),
      amountPaise: _parsePaise(
        json,
        paiseKeys: ['amountPaise'],
        inrKeys: ['amountInr'],
      ),
      status: (json['status'] ?? 'PENDING').toString().toUpperCase(),
      rejectionReason: _parseNullableString(json['rejectionReason']),
      createdAt: _parseNullableString(json['createdAt']),
    );
  }
}

class AdminCreatorMangaPricing {
  const AdminCreatorMangaPricing({
    required this.mangaId,
    required this.mangaTitle,
    required this.creatorEmail,
    this.creatorName,
    required this.effectivePricePaise,
    required this.isCustomPrice,
    required this.freeChapterLimit,
    required this.unlocksCount,
    required this.creatorEarningsPaise,
  });

  final int mangaId;
  final String mangaTitle;
  final String creatorEmail;
  final String? creatorName;
  final int effectivePricePaise;
  final bool isCustomPrice;
  final int freeChapterLimit;
  final int unlocksCount;
  final int creatorEarningsPaise;

  factory AdminCreatorMangaPricing.fromJson(Map<String, dynamic> json) {
    return AdminCreatorMangaPricing(
      mangaId: _parseInt(json['mangaId'] ?? json['id'], 0),
      mangaTitle:
          (json['mangaTitle'] ?? json['title'] ?? 'Untitled Series').toString(),
      creatorEmail:
          (json['creatorEmail'] ?? json['email'] ?? '').toString().trim(),
      creatorName: _parseNullableString(json['creatorName']),
      effectivePricePaise: _parsePaise(
        json,
        paiseKeys: ['effectivePricePaise', 'pricePaise'],
        inrKeys: ['effectivePriceInr', 'unlockPriceInr', 'priceInr'],
      ),
      isCustomPrice: _parseBool(
        json['isCustomPrice'] ?? json['customPriced'],
        json['customPriceInr'] != null || json['customPricePaise'] != null,
      ),
      freeChapterLimit: _parseInt(json['freeChapterLimit'], 15),
      unlocksCount: _parseInt(
        json['unlocksCount'] ?? json['totalUnlocks'] ?? json['unlocks'],
        0,
      ),
      creatorEarningsPaise: _parsePaise(
        json,
        paiseKeys: ['creatorEarningsPaise', 'earnedPaise'],
        inrKeys: ['creatorEarningsInr', 'earnedInr'],
      ),
    );
  }
}

class AdminPayoutRequest {
  const AdminPayoutRequest({
    required this.payoutId,
    required this.creatorEmail,
    this.creatorName,
    required this.amountPaise,
    required this.upiId,
    required this.status,
    this.rejectionReason,
    this.createdAt,
  });

  final int payoutId;
  final String creatorEmail;
  final String? creatorName;
  final int amountPaise;
  final String upiId;
  final String status;
  final String? rejectionReason;
  final String? createdAt;

  bool get isPending => status.toUpperCase() == 'PENDING';
  bool get isPaid => status.toUpperCase() == 'PAID';
  bool get isRejected => status.toUpperCase() == 'REJECTED';

  factory AdminPayoutRequest.fromJson(Map<String, dynamic> json) {
    return AdminPayoutRequest(
      payoutId: _parseInt(json['payoutId'] ?? json['id'], 0),
      creatorEmail:
          (json['creatorEmail'] ?? json['userEmail'] ?? '').toString().trim(),
      creatorName: _parseNullableString(json['creatorName']),
      amountPaise: _parsePaise(
        json,
        paiseKeys: ['amountPaise'],
        inrKeys: ['amountInr'],
      ),
      upiId: (json['upiId'] ?? '').toString().trim(),
      status: (json['status'] ?? 'PENDING').toString().toUpperCase(),
      rejectionReason: _parseNullableString(json['rejectionReason']),
      createdAt: _parseNullableString(json['createdAt']),
    );
  }
}

class PaymentConfigModel {
  const PaymentConfigModel({
    required this.defaultFreeChapterLimit,
    required this.defaultUnlockPriceInr,
    required this.upiId,
    required this.payeeName,
    required this.creatorRevenueSharePercent,
    required this.minPayoutInr,
    required this.minMangaPriceInr,
    required this.maxMangaPriceInr,
  });

  final int defaultFreeChapterLimit;
  final int defaultUnlockPriceInr;
  final String upiId;
  final String payeeName;
  final int creatorRevenueSharePercent;
  final int minPayoutInr;
  final int minMangaPriceInr;
  final int maxMangaPriceInr;

  factory PaymentConfigModel.fromJson(Map<String, dynamic> json) {
    return PaymentConfigModel(
      defaultFreeChapterLimit: _parseInt(json['defaultFreeChapterLimit'], 15),
      defaultUnlockPriceInr: _parseInt(json['defaultUnlockPriceInr'], 15),
      upiId: (json['upiId'] ?? '').toString().trim(),
      payeeName: (json['payeeName'] ?? '').toString().trim(),
      creatorRevenueSharePercent: _parseInt(
        json['creatorRevenueSharePercent'] ?? json['creatorSharePercent'],
        70,
      ),
      minPayoutInr: _parseInt(
        json['minPayoutInr'],
        _parseInt(json['minPayoutPaise'], 10000) ~/ 100,
      ),
      minMangaPriceInr: _parseInt(
        json['minMangaPriceInr'],
        _parseInt(json['minMangaPricePaise'], 500) ~/ 100,
      ),
      maxMangaPriceInr: _parseInt(
        json['maxMangaPriceInr'],
        _parseInt(json['maxMangaPricePaise'], 49900) ~/ 100,
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'defaultFreeChapterLimit': defaultFreeChapterLimit,
      'defaultUnlockPriceInr': defaultUnlockPriceInr,
      'upiId': upiId.trim(),
      'payeeName': payeeName.trim(),
      'creatorRevenueSharePercent': creatorRevenueSharePercent,
      'minPayoutInr': minPayoutInr,
      'minMangaPriceInr': minMangaPriceInr,
      'maxMangaPriceInr': maxMangaPriceInr,
    };
  }
}

class CreatorMangaEarning {
  const CreatorMangaEarning({
    required this.mangaId,
    required this.mangaTitle,
    required this.effectivePricePaise,
    required this.isCustomPrice,
    required this.freeChapterLimit,
    required this.unlocksCount,
    required this.earnedPaise,
  });

  final int mangaId;
  final String mangaTitle;
  final int effectivePricePaise;
  final bool isCustomPrice;
  final int freeChapterLimit;
  final int unlocksCount;
  final int earnedPaise;

  factory CreatorMangaEarning.fromJson(Map<String, dynamic> json) {
    return CreatorMangaEarning(
      mangaId: _parseInt(json['mangaId'] ?? json['id'], 0),
      mangaTitle:
          (json['mangaTitle'] ?? json['title'] ?? 'Untitled Series').toString(),
      effectivePricePaise: _parsePaise(
        json,
        paiseKeys: ['effectivePricePaise', 'unlockPricePaise', 'pricePaise'],
        inrKeys: ['effectivePriceInr', 'unlockPriceInr', 'priceInr'],
      ),
      isCustomPrice: _parseBool(
        json['isCustomPrice'] ?? json['customPriced'],
        json['customPriceInr'] != null || json['customPricePaise'] != null,
      ),
      freeChapterLimit: _parseInt(json['freeChapterLimit'], 15),
      unlocksCount: _parseInt(
        json['unlocksCount'] ?? json['totalUnlocks'] ?? json['unlocks'],
        0,
      ),
      earnedPaise: _parsePaise(
        json,
        paiseKeys: ['earnedPaise', 'creatorEarningsPaise', 'totalEarnedPaise'],
        inrKeys: ['earnedInr', 'creatorEarningsInr'],
      ),
    );
  }
}

class CreatorPayoutEntry {
  const CreatorPayoutEntry({
    required this.payoutId,
    required this.amountPaise,
    required this.upiId,
    required this.status,
    this.rejectionReason,
    this.createdAt,
  });

  final int payoutId;
  final int amountPaise;
  final String upiId;
  final String status;
  final String? rejectionReason;
  final String? createdAt;

  bool get isPending => status.toUpperCase() == 'PENDING';
  bool get isPaid => status.toUpperCase() == 'PAID';
  bool get isRejected => status.toUpperCase() == 'REJECTED';

  factory CreatorPayoutEntry.fromJson(Map<String, dynamic> json) {
    return CreatorPayoutEntry(
      payoutId: _parseInt(json['payoutId'] ?? json['id'], 0),
      amountPaise: _parsePaise(
        json,
        paiseKeys: ['amountPaise'],
        inrKeys: ['amountInr'],
      ),
      upiId: (json['upiId'] ?? '').toString().trim(),
      status: (json['status'] ?? 'PENDING').toString().toUpperCase(),
      rejectionReason: _parseNullableString(json['rejectionReason']),
      createdAt: _parseNullableString(json['createdAt']),
    );
  }
}

class CreatorRevenueSummary {
  const CreatorRevenueSummary({
    required this.availableBalancePaise,
    required this.totalEarnedPaise,
    required this.paidOutPaise,
    required this.totalUnlocks,
    required this.creatorRevenueSharePercent,
    required this.minPayoutPaise,
    required this.defaultPricePaise,
    required this.defaultFreeChapterLimit,
    required this.minMangaPriceInr,
    required this.maxMangaPriceInr,
    this.savedUpiId,
    required this.seriesEarnings,
    required this.payoutHistory,
  });

  final int availableBalancePaise;
  final int totalEarnedPaise;
  final int paidOutPaise;
  final int totalUnlocks;
  final int creatorRevenueSharePercent;
  final int minPayoutPaise;
  final int defaultPricePaise;
  final int defaultFreeChapterLimit;
  final int minMangaPriceInr;
  final int maxMangaPriceInr;
  final String? savedUpiId;
  final List<CreatorMangaEarning> seriesEarnings;
  final List<CreatorPayoutEntry> payoutHistory;

  bool get canRequestPayout =>
      availableBalancePaise > 0 && availableBalancePaise >= minPayoutPaise;

  factory CreatorRevenueSummary.fromJson(Map<String, dynamic> json) {
    final seriesRaw = json['seriesEarnings'] ?? json['series'] ?? json['manga'];
    final payoutsRaw = json['payoutHistory'] ?? json['payouts'];

    return CreatorRevenueSummary(
      availableBalancePaise: _parsePaise(
        json,
        paiseKeys: ['availableBalancePaise'],
        inrKeys: ['availableBalanceInr'],
      ),
      totalEarnedPaise: _parsePaise(
        json,
        paiseKeys: ['totalEarnedPaise'],
        inrKeys: ['totalEarnedInr'],
      ),
      paidOutPaise: _parsePaise(
        json,
        paiseKeys: ['paidOutPaise'],
        inrKeys: ['paidOutInr'],
      ),
      totalUnlocks: _parseInt(json['totalUnlocks'] ?? json['unlocksCount'], 0),
      creatorRevenueSharePercent: _parseInt(
        json['creatorRevenueSharePercent'] ?? json['creatorSharePercent'],
        70,
      ),
      minPayoutPaise: _parsePaise(
        json,
        paiseKeys: ['minPayoutPaise'],
        inrKeys: ['minPayoutInr'],
        fallbackPaise: 10000,
      ),
      defaultPricePaise: _parsePaise(
        json,
        paiseKeys: ['defaultPricePaise', 'defaultUnlockPricePaise'],
        inrKeys: ['defaultPriceInr', 'defaultUnlockPriceInr'],
        fallbackPaise: 1500,
      ),
      defaultFreeChapterLimit: _parseInt(json['defaultFreeChapterLimit'], 15),
      minMangaPriceInr: _parseInt(json['minMangaPriceInr'], 5),
      maxMangaPriceInr: _parseInt(json['maxMangaPriceInr'], 499),
      savedUpiId: _parseNullableString(json['savedUpiId'] ?? json['upiId']),
      seriesEarnings: seriesRaw is List
          ? seriesRaw
              .whereType<Map>()
              .map(
                (item) => CreatorMangaEarning.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
          : const [],
      payoutHistory: payoutsRaw is List
          ? payoutsRaw
              .whereType<Map>()
              .map(
                (item) => CreatorPayoutEntry.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
          : const [],
    );
  }
}
