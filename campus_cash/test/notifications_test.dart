import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:campus_cash/models/notification_model.dart';
import 'package:campus_cash/features/home/screens/notifications_screen.dart';
import 'package:campus_cash/features/exchange/providers/exchange_provider.dart';
import 'package:campus_cash/features/auth/providers/auth_provider.dart';

void main() {
  group('CashMate Notification System Tests', () {
    test('NotificationModel serializes with Timestamp and deserializes accurately', () {
      final now = DateTime(2026, 10, 14, 12, 0);
      final notif = NotificationModel(
        id: 'notif_101',
        userId: 'user_xyz',
        title: 'Match Found! 🎉',
        message: 'You have been matched with Alice for ₹500.',
        type: 'match_found',
        isRead: false,
        createdAt: now,
      );

      final map = notif.toMap();
      expect(map['userId'], 'user_xyz');
      expect(map['title'], 'Match Found! 🎉');
      expect(map['message'], 'You have been matched with Alice for ₹500.');
      expect(map['type'], 'match_found');
      expect(map['isRead'], false);
      expect(map['createdAt'], isA<Timestamp>());

      final restored = NotificationModel.fromMap(map, 'notif_101');
      expect(restored.id, 'notif_101');
      expect(restored.userId, 'user_xyz');
      expect(restored.title, 'Match Found! 🎉');
      expect(restored.type, 'match_found');
      expect(restored.createdAt, now);
    });

    test('NotificationModel handles date fallback gracefully', () {
      final restored = NotificationModel.fromMap({
        'userId': 'user_xyz',
        'title': 'Test',
        'createdAt': 'invalid_date_string',
      }, 'notif_102');

      expect(restored.id, 'notif_102');
      expect(restored.createdAt, isA<DateTime>());
    });

    testWidgets('NotificationsScreen displays empty state when there are no alerts', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationsProvider.overrideWith((ref) => Stream.value([])),
            authStateProvider.overrideWith((ref) => Stream.value(null)),
          ],
          child: const MaterialApp(
            home: NotificationsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('No Notifications Yet'), findsOneWidget);
      expect(
        find.text('When you match with peers or status updates occur, alerts will appear here in real time.'),
        findsOneWidget,
      );
    });

    testWidgets('NotificationsScreen displays all alert types with proper badges', (tester) async {
      final dummyNotifications = [
        {
          'id': 'n1',
          'userId': 'u1',
          'title': 'Match Found! 🎉',
          'message': 'Connected with Priya for ₹200.',
          'type': 'match_found',
          'isRead': false,
          'createdAt': DateTime.now().subtract(const Duration(minutes: 5)),
        },
        {
          'id': 'n2',
          'userId': 'u1',
          'title': 'Connection Accepted',
          'message': 'You can now complete your exchange.',
          'type': 'connection_accepted',
          'isRead': true,
          'createdAt': DateTime.now().subtract(const Duration(hours: 1)),
        },
        {
          'id': 'n3',
          'userId': 'u1',
          'title': 'Exchange Completed',
          'message': 'Your ₹200 exchange is complete.',
          'type': 'exchange_completed',
          'isRead': true,
          'createdAt': DateTime.now().subtract(const Duration(days: 1)),
        },
        {
          'id': 'n4',
          'userId': 'u1',
          'title': 'Exchange Cancelled',
          'message': 'Your partner cancelled the exchange.',
          'type': 'connection_cancelled',
          'isRead': false,
          'createdAt': DateTime.now().subtract(const Duration(hours: 2)),
        },
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationsProvider.overrideWith((ref) => Stream.value(dummyNotifications)),
            authStateProvider.overrideWith((ref) => Stream.value(null)),
          ],
          child: const MaterialApp(
            home: NotificationsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Match Found! 🎉'), findsOneWidget);
      expect(find.text('Connected with Priya for ₹200.'), findsOneWidget);
      expect(find.text('Connection Accepted'), findsOneWidget);
      expect(find.text('Exchange Completed'), findsOneWidget);
      expect(find.text('Exchange Cancelled'), findsOneWidget);
    });

    testWidgets('NotificationsScreen renders error state with retry button', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationsProvider.overrideWith(
              (ref) => Stream.error(Exception('Firestore index error')),
            ),
            authStateProvider.overrideWith((ref) => Stream.value(null)),
          ],
          child: const MaterialApp(
            home: NotificationsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.textContaining('Unable to load notifications'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });
  });
}
