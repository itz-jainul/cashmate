import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

@immutable
class ReviewModel {
  final String id;
  final String connectionId;
  final String fromUserId;
  final String fromUserName;
  final String toUserId;
  final double rating;
  final List<String> tags;
  final String comment;
  final DateTime createdAt;

  const ReviewModel({
    required this.id,
    required this.connectionId,
    required this.fromUserId,
    required this.fromUserName,
    required this.toUserId,
    required this.rating,
    this.tags = const [],
    this.comment = '',
    required this.createdAt,
  });

  factory ReviewModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return ReviewModel.fromMap(data, doc.id);
  }

  factory ReviewModel.fromMap(Map<String, dynamic> data, String id) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    List<String> parseTags(dynamic val) {
      if (val is List) {
        return val.map((e) => e.toString()).toList();
      }
      return const [];
    }

    return ReviewModel(
      id: id,
      connectionId: data['connectionId'] as String? ?? '',
      fromUserId: data['fromUserId'] as String? ?? '',
      fromUserName: data['fromUserName'] as String? ?? 'Student',
      toUserId: data['toUserId'] as String? ?? '',
      rating: (data['rating'] as num?)?.toDouble() ?? 5.0,
      tags: parseTags(data['tags']),
      comment: data['comment'] as String? ?? '',
      createdAt: parseDate(data['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'connectionId': connectionId,
      'fromUserId': fromUserId,
      'fromUserName': fromUserName,
      'toUserId': toUserId,
      'rating': rating,
      'tags': tags,
      'comment': comment,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  ReviewModel copyWith({
    String? id,
    String? connectionId,
    String? fromUserId,
    String? fromUserName,
    String? toUserId,
    double? rating,
    List<String>? tags,
    String? comment,
    DateTime? createdAt,
  }) {
    return ReviewModel(
      id: id ?? this.id,
      connectionId: connectionId ?? this.connectionId,
      fromUserId: fromUserId ?? this.fromUserId,
      fromUserName: fromUserName ?? this.fromUserName,
      toUserId: toUserId ?? this.toUserId,
      rating: rating ?? this.rating,
      tags: tags ?? this.tags,
      comment: comment ?? this.comment,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other.runtimeType == runtimeType && (other as ReviewModel).id == id);

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'ReviewModel(id: $id, fromUserId: $fromUserId, toUserId: $toUserId, rating: $rating)';
}
