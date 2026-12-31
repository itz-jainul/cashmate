import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

@immutable
class UserModel {
  final String userId;
  final String name;
  final String email;
  final String? phone;
  final String? photoUrl;
  final int completedExchanges;
  final double rating;
  final int ratingCount;
  final double totalRatingPoints;
  final int noShowCount;
  final int cancellationCount;
  final List<String> blockedUsers;
  final bool isActive;
  final DateTime createdAt;
  final Map<String, bool> notificationPreferences;

  const UserModel({
    required this.userId,
    required this.name,
    required this.email,
    this.phone,
    this.photoUrl,
    this.completedExchanges = 0,
    this.rating = 5.0,
    this.ratingCount = 0,
    this.totalRatingPoints = 0.0,
    this.noShowCount = 0,
    this.cancellationCount = 0,
    this.blockedUsers = const [],
    this.isActive = true,
    required this.createdAt,
    this.notificationPreferences = const {
      'matchAlerts': true,
      'chatAlerts': true,
      'statusAlerts': true,
      'soundAlerts': true,
    },
  });

  /// Computed reliability score percentage based on completed swaps vs cancellations and no-shows
  int get reliabilityRate {
    final totalOpportunities = completedExchanges + cancellationCount + (noShowCount * 2);
    if (totalOpportunities == 0) return 100;
    final rate = ((completedExchanges / totalOpportunities) * 100).round();
    return rate.clamp(0, 100);
  }

  /// Whether user has received real ratings from peers
  bool get hasReviews => ratingCount > 0;

  /// Clean display rating string (e.g. "5.0" or "4.8")
  String get displayRating => rating.toStringAsFixed(1);

  /// Human-readable trust badge label
  String get trustBadgeLabel {
    if (noShowCount >= 2) return 'High No-Show Risk';
    if (completedExchanges >= 5 && rating >= 4.5 && noShowCount == 0) return 'Trusted Peer';
    if (completedExchanges >= 1) return 'Active Trader';
    return 'Student Verified';
  }

  /// Check if a given user UID is blocked
  bool isUserBlocked(String uid) => blockedUsers.contains(uid);

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return UserModel.fromMap(data, doc.id);
  }

  factory UserModel.fromMap(Map<String, dynamic> data, String id) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    Map<String, bool> parsePreferences(dynamic val) {
      if (val is Map) {
        return {
          'matchAlerts': val['matchAlerts'] == true || val['matchAlerts'] == null,
          'chatAlerts': val['chatAlerts'] == true || val['chatAlerts'] == null,
          'statusAlerts': val['statusAlerts'] == true || val['statusAlerts'] == null,
          'soundAlerts': val['soundAlerts'] == true || val['soundAlerts'] == null,
        };
      }
      return const {
        'matchAlerts': true,
        'chatAlerts': true,
        'statusAlerts': true,
        'soundAlerts': true,
      };
    }

    List<String> parseBlockedUsers(dynamic val) {
      if (val is List) {
        return val.map((e) => e.toString()).toList();
      }
      return const [];
    }

    return UserModel(
      userId: id,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      phone: data['phone'],
      photoUrl: data['photoUrl'],
      completedExchanges: (data['completedExchanges'] as num?)?.toInt() ?? 0,
      rating: (data['rating'] as num?)?.toDouble() ?? 5.0,
      ratingCount: (data['ratingCount'] as num?)?.toInt() ?? 0,
      totalRatingPoints: (data['totalRatingPoints'] as num?)?.toDouble() ?? 0.0,
      noShowCount: (data['noShowCount'] as num?)?.toInt() ?? 0,
      cancellationCount: (data['cancellationCount'] as num?)?.toInt() ?? 0,
      blockedUsers: parseBlockedUsers(data['blockedUsers']),
      isActive: data['isActive'] ?? true,
      createdAt: parseDate(data['createdAt']),
      notificationPreferences: parsePreferences(data['notificationPreferences']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'photoUrl': photoUrl,
      'completedExchanges': completedExchanges,
      'rating': rating,
      'ratingCount': ratingCount,
      'totalRatingPoints': totalRatingPoints,
      'noShowCount': noShowCount,
      'cancellationCount': cancellationCount,
      'blockedUsers': blockedUsers,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
      'notificationPreferences': notificationPreferences,
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other.runtimeType == runtimeType &&
          (other as UserModel).userId == userId);

  @override
  int get hashCode => userId.hashCode;

  @override
  String toString() =>
      'UserModel(userId: $userId, name: $name, rating: $rating, completed: $completedExchanges)';

  UserModel copyWith({
    String? name,
    String? email,
    String? phone,
    String? photoUrl,
    int? completedExchanges,
    double? rating,
    int? ratingCount,
    double? totalRatingPoints,
    int? noShowCount,
    int? cancellationCount,
    List<String>? blockedUsers,
    bool? isActive,
    DateTime? createdAt,
    Map<String, bool>? notificationPreferences,
  }) {
    return UserModel(
      userId: userId,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      photoUrl: photoUrl ?? this.photoUrl,
      completedExchanges: completedExchanges ?? this.completedExchanges,
      rating: rating ?? this.rating,
      ratingCount: ratingCount ?? this.ratingCount,
      totalRatingPoints: totalRatingPoints ?? this.totalRatingPoints,
      noShowCount: noShowCount ?? this.noShowCount,
      cancellationCount: cancellationCount ?? this.cancellationCount,
      blockedUsers: blockedUsers ?? this.blockedUsers,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      notificationPreferences:
          notificationPreferences ?? this.notificationPreferences,
    );
  }
}
