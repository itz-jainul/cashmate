import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

@immutable
class ChatMessageModel {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final bool isQuickPing;
  final DateTime createdAt;

  const ChatMessageModel({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    this.isQuickPing = false,
    required this.createdAt,
  });

  factory ChatMessageModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return ChatMessageModel.fromMap(data, doc.id);
  }

  factory ChatMessageModel.fromMap(Map<String, dynamic> data, String id) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    return ChatMessageModel(
      id: id,
      senderId: data['senderId'] as String? ?? '',
      senderName: data['senderName'] as String? ?? 'Student',
      text: data['text'] as String? ?? '',
      isQuickPing: data['isQuickPing'] as bool? ?? false,
      createdAt: parseDate(data['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'senderName': senderName,
      'text': text,
      'isQuickPing': isQuickPing,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  ChatMessageModel copyWith({
    String? id,
    String? senderId,
    String? senderName,
    String? text,
    bool? isQuickPing,
    DateTime? createdAt,
  }) {
    return ChatMessageModel(
      id: id ?? this.id,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      text: text ?? this.text,
      isQuickPing: isQuickPing ?? this.isQuickPing,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other.runtimeType == runtimeType &&
          (other as ChatMessageModel).id == id);

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'ChatMessageModel(id: $id, senderId: $senderId, text: $text, isQuickPing: $isQuickPing)';
}
