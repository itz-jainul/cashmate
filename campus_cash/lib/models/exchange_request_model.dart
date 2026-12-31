import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

enum ExchangeStatus {
  searching,
  matched,
  accepted,
  completed,
  cancelled,
  expired;

  static ExchangeStatus fromString(String? val) {
    switch (val?.toLowerCase()) {
      case 'matched':
        return ExchangeStatus.matched;
      case 'accepted':
        return ExchangeStatus.accepted;
      case 'completed':
        return ExchangeStatus.completed;
      case 'cancelled':
        return ExchangeStatus.cancelled;
      case 'expired':
        return ExchangeStatus.expired;
      case 'searching':
      default:
        return ExchangeStatus.searching;
    }
  }

  String get value => name;
}

@immutable
class ExchangeRequestModel {
  final String id;
  final String userId;
  final String userName;
  final String has; // 'cash' or 'digital'
  final String wants; // 'cash' or 'digital'
  final int amount;
  final String location; // Preferred exchange meetup spot
  final ExchangeStatus status;
  final String? matchedUserId;
  final String? matchedRequestId;
  final String? connectionId;
  final bool userAccepted;
  final bool matchedUserAccepted;
  final bool userConfirmed;
  final bool matchedUserConfirmed;
  final double userRating;
  final int userRatingCount;
  final int userNoShowCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime expiresAt;

  const ExchangeRequestModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.has,
    required this.wants,
    required this.amount,
    this.location = 'Campus Cafeteria',
    this.status = ExchangeStatus.searching,
    this.matchedUserId,
    this.matchedRequestId,
    this.connectionId,
    this.userAccepted = false,
    this.matchedUserAccepted = false,
    this.userConfirmed = false,
    this.matchedUserConfirmed = false,
    this.userRating = 5.0,
    this.userRatingCount = 0,
    this.userNoShowCount = 0,
    required this.createdAt,
    required this.updatedAt,
    required this.expiresAt,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  factory ExchangeRequestModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return ExchangeRequestModel.fromMap(data, doc.id);
  }

  factory ExchangeRequestModel.fromMap(Map<String, dynamic> data, String id) {
    DateTime parseDate(dynamic val, [DateTime? fallback]) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? (fallback ?? DateTime.now());
      return fallback ?? DateTime.now();
    }

    final createdAtDate = parseDate(data['createdAt']);
    final updatedAtDate = parseDate(data['updatedAt'], createdAtDate);
    final expiresAtDate = parseDate(data['expiresAt'], createdAtDate.add(const Duration(minutes: 60)));

    return ExchangeRequestModel(
      id: id,
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? '',
      has: data['has'] ?? 'cash',
      wants: data['wants'] ?? 'digital',
      amount: (data['amount'] as num?)?.toInt() ?? 0,
      location: data['location'] ?? 'Campus Cafeteria',
      status: ExchangeStatus.fromString(data['status']),
      matchedUserId: data['matchedUserId'],
      matchedRequestId: data['matchedRequestId'],
      connectionId: data['connectionId'],
      userAccepted: data['userAccepted'] ?? false,
      matchedUserAccepted: data['matchedUserAccepted'] ?? false,
      userConfirmed: data['userConfirmed'] ?? false,
      matchedUserConfirmed: data['matchedUserConfirmed'] ?? false,
      userRating: (data['userRating'] as num?)?.toDouble() ?? 5.0,
      userRatingCount: (data['userRatingCount'] as num?)?.toInt() ?? 0,
      userNoShowCount: (data['userNoShowCount'] as num?)?.toInt() ?? 0,
      createdAt: createdAtDate,
      updatedAt: updatedAtDate,
      expiresAt: expiresAtDate,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'userName': userName,
      'has': has,
      'wants': wants,
      'amount': amount,
      'location': location,
      'status': status.value,
      'matchedUserId': matchedUserId,
      'matchedRequestId': matchedRequestId,
      'connectionId': connectionId,
      'userAccepted': userAccepted,
      'matchedUserAccepted': matchedUserAccepted,
      'userConfirmed': userConfirmed,
      'matchedUserConfirmed': matchedUserConfirmed,
      'userRating': userRating,
      'userRatingCount': userRatingCount,
      'userNoShowCount': userNoShowCount,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'expiresAt': Timestamp.fromDate(expiresAt),
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other.runtimeType == runtimeType &&
          (other as ExchangeRequestModel).id == id);

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'ExchangeRequestModel(id: $id, userId: $userId, has: $has, wants: $wants, amount: $amount, status: ${status.value})';

  ExchangeRequestModel copyWith({
    String? id,
    String? userId,
    String? userName,
    String? has,
    String? wants,
    int? amount,
    String? location,
    ExchangeStatus? status,
    String? matchedUserId,
    String? matchedRequestId,
    String? connectionId,
    bool? userAccepted,
    bool? matchedUserAccepted,
    bool? userConfirmed,
    bool? matchedUserConfirmed,
    double? userRating,
    int? userRatingCount,
    int? userNoShowCount,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? expiresAt,
  }) {
    return ExchangeRequestModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      has: has ?? this.has,
      wants: wants ?? this.wants,
      amount: amount ?? this.amount,
      location: location ?? this.location,
      status: status ?? this.status,
      matchedUserId: matchedUserId ?? this.matchedUserId,
      matchedRequestId: matchedRequestId ?? this.matchedRequestId,
      connectionId: connectionId ?? this.connectionId,
      userAccepted: userAccepted ?? this.userAccepted,
      matchedUserAccepted: matchedUserAccepted ?? this.matchedUserAccepted,
      userConfirmed: userConfirmed ?? this.userConfirmed,
      matchedUserConfirmed: matchedUserConfirmed ?? this.matchedUserConfirmed,
      userRating: userRating ?? this.userRating,
      userRatingCount: userRatingCount ?? this.userRatingCount,
      userNoShowCount: userNoShowCount ?? this.userNoShowCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }
}
