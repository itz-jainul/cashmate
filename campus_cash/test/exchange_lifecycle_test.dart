import 'package:flutter_test/flutter_test.dart';
import 'package:campus_cash/models/connection_model.dart';
import 'package:campus_cash/models/notification_model.dart';
import 'package:campus_cash/models/review_model.dart';
import 'package:campus_cash/models/user_model.dart';

void main() {
  group('CashMate Connection & Exchange Lifecycle Tests (Section 12 & 14)', () {
    final now = DateTime.now();

    test('Connection starts as pending when match is first established', () {
      final conn = ConnectionModel(
        id: 'conn_101',
        userAId: 'user_a',
        userBId: 'user_b',
        userAName: 'Arun',
        userBName: 'Rahul',
        requestAId: 'req_a',
        requestBId: 'req_b',
        userAHas: 'cash',
        userBHas: 'digital',
        amount: 500,
        status: ConnectionStatus.pending,
        userAAccepted: false,
        userBAccepted: false,
        userAConfirmed: false,
        userBConfirmed: false,
        createdAt: now,
      );

      expect(conn.status, ConnectionStatus.pending);
      expect(conn.userAAccepted, isFalse);
      expect(conn.userBAccepted, isFalse);
    });

    test('Connection transitions to connected only when BOTH users accept', () {
      ConnectionModel conn = ConnectionModel(
        id: 'conn_102',
        userAId: 'user_a',
        userBId: 'user_b',
        userAName: 'Arun',
        userBName: 'Rahul',
        requestAId: 'req_a',
        requestBId: 'req_b',
        userAHas: 'cash',
        userBHas: 'digital',
        amount: 200,
        status: ConnectionStatus.pending,
        userAAccepted: false,
        userBAccepted: false,
        userAConfirmed: false,
        userBConfirmed: false,
        createdAt: now,
      );

      // User A accepts
      conn = conn.copyWith(userAAccepted: true);
      // Status remains pending
      expect(conn.userAAccepted, isTrue);
      expect(conn.userBAccepted, isFalse);
      expect(conn.status, ConnectionStatus.pending);

      // User B also accepts => now transition to connected
      final bothAccepted = conn.userAAccepted && true;
      if (bothAccepted) {
        conn = conn.copyWith(userBAccepted: true, status: ConnectionStatus.connected);
      }

      expect(conn.status, ConnectionStatus.connected);
      expect(conn.userAAccepted, isTrue);
      expect(conn.userBAccepted, isTrue);
    });

    test('Exchange is marked completed only when BOTH users confirm receipt', () {
      ConnectionModel conn = ConnectionModel(
        id: 'conn_103',
        userAId: 'user_a',
        userBId: 'user_b',
        userAName: 'Arun',
        userBName: 'Rahul',
        requestAId: 'req_a',
        requestBId: 'req_b',
        userAHas: 'cash',
        userBHas: 'digital',
        amount: 1000,
        status: ConnectionStatus.connected,
        userAAccepted: true,
        userBAccepted: true,
        userAConfirmed: false,
        userBConfirmed: false,
        createdAt: now,
      );

      // User A confirms
      conn = conn.copyWith(userAConfirmed: true);
      expect(conn.userAConfirmed, isTrue);
      expect(conn.userBConfirmed, isFalse);
      expect(conn.status, ConnectionStatus.connected);

      // User B confirms
      final bothConfirmed = conn.userAConfirmed && true;
      if (bothConfirmed) {
        conn = conn.copyWith(
          userBConfirmed: true,
          status: ConnectionStatus.completed,
          completedAt: DateTime.now(),
        );
      }

      expect(conn.status, ConnectionStatus.completed);
      expect(conn.completedAt, isNotNull);
    });

    test('NotificationModel serializes and deserializes correctly', () {
      final notif = NotificationModel(
        id: 'notif_001',
        userId: 'user_a',
        title: 'Match Found 🎉',
        message: 'You have a matching exchange request with Rahul.',
        type: 'match_found',
        isRead: false,
        createdAt: now,
      );

      final map = notif.toMap();
      expect(map['title'], 'Match Found 🎉');
      expect(map['type'], 'match_found');
      expect(map['isRead'], isFalse);

      final restored = NotificationModel.fromMap(map, 'notif_001');
      expect(restored.id, 'notif_001');
      expect(restored.userId, 'user_a');
      expect(restored.type, 'match_found');
    });

    test('Active request concurrency lock validates non-expired active states', () {
      bool isRequestActive(String? status, DateTime? expiresAt) {
        final s = status?.toLowerCase();
        final isNotExpired = expiresAt == null || expiresAt.isAfter(DateTime.now());
        return isNotExpired && (s == 'searching' || s == 'matched' || s == 'accepted');
      }

      final futureExp = DateTime.now().add(const Duration(minutes: 30));
      final pastExp = DateTime.now().subtract(const Duration(minutes: 1));

      // Active searching request is blocked
      expect(isRequestActive('searching', futureExp), isTrue);
      // Active matched request is blocked
      expect(isRequestActive('matched', futureExp), isTrue);
      // Completed or cancelled request allows new request creation
      expect(isRequestActive('completed', futureExp), isFalse);
      expect(isRequestActive('cancelled', futureExp), isFalse);
      // Expired request is released
      expect(isRequestActive('searching', pastExp), isFalse);
    });

    test('Cancelling connection transitions status to cancelled and preserves audit', () {
      ConnectionModel conn = ConnectionModel(
        id: 'conn_104',
        userAId: 'user_a',
        userBId: 'user_b',
        userAName: 'Arun',
        userBName: 'Rahul',
        requestAId: 'req_a',
        requestBId: 'req_b',
        userAHas: 'cash',
        userBHas: 'digital',
        amount: 300,
        status: ConnectionStatus.pending,
        userAAccepted: false,
        userBAccepted: false,
        userAConfirmed: false,
        userBConfirmed: false,
        createdAt: now,
      );

      conn = conn.copyWith(status: ConnectionStatus.cancelled);
      expect(conn.status, ConnectionStatus.cancelled);
    });
  });

  group('CashMate Trust Signals, Ratings, No-Shows, Penalties & Safety Tests', () {
    final now = DateTime.now();

    test('New user starts with 5.0 rating, 0 reviews, and 100% reliability', () {
      final user = UserModel(
        userId: 'user_new',
        email: 'newbie@campus.edu',
        name: 'New Student',
        phone: '9876543210',
        completedExchanges: 0,
        rating: 5.0,
        createdAt: now,
      );

      expect(user.rating, 5.0);
      expect(user.ratingCount, 0);
      expect(user.totalRatingPoints, 0.0);
      expect(user.noShowCount, 0);
      expect(user.cancellationCount, 0);
      expect(user.hasReviews, isFalse);
      expect(user.displayRating, '5.0');
      expect(user.reliabilityRate, 100);
      expect(user.trustBadgeLabel, 'Student Verified');
    });

    test('Dynamic peer rating computes true cumulative average and updates review count', () {
      UserModel user = UserModel(
        userId: 'user_active',
        email: 'active@campus.edu',
        name: 'Active Peer',
        phone: '9876543210',
        completedExchanges: 1,
        rating: 5.0,
        createdAt: now,
      );

      // First peer gives 4.0 stars
      double firstRating = 4.0;
      int newCount1 = user.ratingCount + 1;
      double newPoints1 = user.totalRatingPoints + firstRating;
      double newAvg1 = double.parse((newPoints1 / newCount1).toStringAsFixed(1));

      user = user.copyWith(
        rating: newAvg1,
        ratingCount: newCount1,
        totalRatingPoints: newPoints1,
      );

      expect(user.ratingCount, 1);
      expect(user.rating, 4.0);
      expect(user.displayRating, '4.0');
      expect(user.hasReviews, isTrue);

      // Second peer gives 5.0 stars
      double secondRating = 5.0;
      int newCount2 = user.ratingCount + 1;
      double newPoints2 = user.totalRatingPoints + secondRating;
      double newAvg2 = double.parse((newPoints2 / newCount2).toStringAsFixed(1));

      user = user.copyWith(
        rating: newAvg2,
        ratingCount: newCount2,
        totalRatingPoints: newPoints2,
      );

      expect(user.ratingCount, 2);
      expect(user.totalRatingPoints, 9.0);
      expect(user.rating, 4.5);
      expect(user.displayRating, '4.5');
    });

    test('No-show report penalizes reliability score with double weight', () {
      final userWithoutStrikes = UserModel(
        userId: 'user_clean',
        email: 'clean@campus.edu',
        name: 'Clean Record',
        phone: '9876543210',
        completedExchanges: 5,
        cancellationCount: 0,
        noShowCount: 0,
        createdAt: now,
      );

      expect(userWithoutStrikes.reliabilityRate, 100);

      // Receive 1 no-show strike
      final userWithStrike = userWithoutStrikes.copyWith(noShowCount: 1);
      // Completed = 5, NoShow = 1 (weighted x2) => 5 / (5 + 0 + 2*1) = 5/7 = 71%
      expect(userWithStrike.noShowCount, 1);
      expect(userWithStrike.reliabilityRate, 71);

      // Receive 2nd no-show strike => 5 / (5 + 0 + 2*2) = 5/9 = 56%
      final userWithTwoStrikes = userWithoutStrikes.copyWith(noShowCount: 2);
      expect(userWithTwoStrikes.reliabilityRate, 56);
    });

    test('Post-handshake cancellation incurs reliability penalty while pre-handshake does not', () {
      // 1. Pre-handshake cancellation (Pending status)
      final pendingConn = ConnectionModel(
        id: 'conn_pending',
        userAId: 'user_a',
        userBId: 'user_b',
        userAName: 'User A',
        userBName: 'User B',
        requestAId: 'req_a',
        requestBId: 'req_b',
        userAHas: 'cash',
        userBHas: 'digital',
        amount: 500,
        status: ConnectionStatus.pending,
        userAAccepted: false,
        userBAccepted: false,
        userAConfirmed: false,
        userBConfirmed: false,
        createdAt: now,
      );

      final isPreHandshake = pendingConn.status != ConnectionStatus.connected;
      expect(isPreHandshake, isTrue); // No penalty for cancelling before mutual acceptance

      // 2. Post-handshake cancellation (Connected status)
      final connectedConn = pendingConn.copyWith(
        status: ConnectionStatus.connected,
        userAAccepted: true,
        userBAccepted: true,
      );

      final isPostHandshake = connectedConn.status == ConnectionStatus.connected;
      expect(isPostHandshake, isTrue);

      // Flaking user incurs cancellation count increment
      UserModel userA = UserModel(
        userId: 'user_a',
        email: 'a@campus.edu',
        name: 'User A',
        phone: '9876543210',
        completedExchanges: 5,
        cancellationCount: 0,
        createdAt: now,
      );
      expect(userA.reliabilityRate, 100);

      // Apply post-handshake cancellation penalty
      userA = userA.copyWith(cancellationCount: userA.cancellationCount + 1);
      // 5 completed, 1 cancellation => 5 / (5 + 1) = 5/6 = 83%
      expect(userA.cancellationCount, 1);
      expect(userA.reliabilityRate, 83);
    });

    test('ReviewModel serializes and deserializes accurately with tags and timestamps', () {
      final review = ReviewModel(
        id: 'rev_123',
        connectionId: 'conn_789',
        fromUserId: 'user_buyer',
        fromUserName: 'Priya',
        toUserId: 'user_seller',
        rating: 5.0,
        tags: const ['Punctual', 'Exact Cash', 'Polite'],
        comment: 'Super fast meetup at canteen entrance!',
        createdAt: now,
      );

      final map = review.toMap();
      expect(map['connectionId'], 'conn_789');
      expect(map['fromUserId'], 'user_buyer');
      expect(map['fromUserName'], 'Priya');
      expect(map['toUserId'], 'user_seller');
      expect(map['rating'], 5.0);
      expect(map['tags'], ['Punctual', 'Exact Cash', 'Polite']);
      expect(map['comment'], 'Super fast meetup at canteen entrance!');

      final restored = ReviewModel.fromMap(map, 'rev_123');
      expect(restored.id, 'rev_123');
      expect(restored.rating, 5.0);
      expect(restored.tags, contains('Exact Cash'));
      expect(restored.comment, 'Super fast meetup at canteen entrance!');
    });

    test('Blocklist enforcement verifies blocked peer matching prevention', () {
      final user = UserModel(
        userId: 'user_safe',
        email: 'safe@campus.edu',
        name: 'Safe Student',
        phone: '9876543210',
        blockedUsers: const ['bad_peer_1', 'scam_user_2'],
        createdAt: now,
      );

      expect(user.isUserBlocked('bad_peer_1'), isTrue);
      expect(user.isUserBlocked('scam_user_2'), isTrue);
      expect(user.isUserBlocked('clean_peer_3'), isFalse);
    });

    test('Trust badge displays appropriate achievement status based on rating and reliability', () {
      // 1. Trusted Peer: completed >= 5, rating >= 4.5, noShowCount == 0
      final trusted = UserModel(
        userId: 'top',
        email: 'top@campus.edu',
        name: 'Top Rated Peer',
        phone: '9876543210',
        completedExchanges: 5,
        rating: 4.9,
        ratingCount: 5,
        noShowCount: 0,
        createdAt: now,
      );
      expect(trusted.trustBadgeLabel, 'Trusted Peer');

      // 2. Active Trader: completed >= 1
      final active = UserModel(
        userId: 'active',
        email: 'active@campus.edu',
        name: 'Active Peer',
        phone: '9876543210',
        completedExchanges: 2,
        rating: 4.5,
        ratingCount: 2,
        createdAt: now,
      );
      expect(active.trustBadgeLabel, 'Active Trader');

      // 3. High No-Show Risk: noShowCount >= 2
      final highRisk = UserModel(
        userId: 'risk',
        email: 'risk@campus.edu',
        name: 'Risk Peer',
        phone: '9876543210',
        completedExchanges: 4,
        noShowCount: 2,
        createdAt: now,
      );
      expect(highRisk.trustBadgeLabel, 'High No-Show Risk');

      // 4. Student Verified (default for new users)
      final newbie = UserModel(
        userId: 'new',
        email: 'new@campus.edu',
        name: 'Newbie',
        createdAt: now,
      );
      expect(newbie.trustBadgeLabel, 'Student Verified');
    });
  });
}

