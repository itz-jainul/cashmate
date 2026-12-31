import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/exchange/screens/connection_details_screen.dart';
import '../constants/app_colors.dart';

/// Checks if Firebase Cloud Messaging is supported on the running platform.
/// Note: FCM is supported on Android, iOS, Web, and macOS.
/// Windows and Linux desktop run without crashing by skipping FCM calls.
bool get isFcmSupported {
  if (kIsWeb) return true;
  switch (defaultTargetPlatform) {
    case TargetPlatform.android:
    case TargetPlatform.iOS:
    case TargetPlatform.macOS:
      return true;
    default:
      return false;
  }
}

/// Top-level background message handler for FCM
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('Handling background FCM message: ${message.messageId}');
}

final pushNotificationServiceProvider = Provider<PushNotificationService>((ref) {
  return PushNotificationService();
});

class PushNotificationService {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Global navigator key reference for routing upon notification taps
  GlobalKey<NavigatorState>? navigatorKey;

  /// Initialize FCM permissions, presentation options, and notification tap listeners
  Future<void> initialize({GlobalKey<NavigatorState>? navKey}) async {
    navigatorKey = navKey;
    if (!isFcmSupported) {
      debugPrint('[FCM] Push notifications not supported on desktop platform. Skipping FCM init.');
      return;
    }

    try {
      // 1. Request notification permissions (Android 13+ & iOS)
      final settings = await _fcm.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      debugPrint('[FCM] Permission status: ${settings.authorizationStatus}');

      // 2. Set foreground presentation options
      await _fcm.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // 3. Foreground message listener — show in-app banner
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('[FCM] Foreground message: ${message.notification?.title} - ${message.notification?.body}');
        _showForegroundBanner(message);
      });

      // 4. Notification tap listener (app in background)
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        _handleNotificationNavigation(message);
      });

      // 5. Initial notification tap listener (app was terminated)
      final initialMessage = await _fcm.getInitialMessage();
      if (initialMessage != null) {
        _handleNotificationNavigation(initialMessage);
      }
    } catch (e) {
      debugPrint('[FCM] Initialization warning: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // In-app foreground banner
  // ---------------------------------------------------------------------------

  /// Shows the in-app notification banner when a foreground FCM message arrives.
  void _showForegroundBanner(RemoteMessage message) {
    final title = message.notification?.title ?? '';
    final body = message.notification?.body ?? '';
    final connectionId = message.data['connectionId'] as String?;

    final overlay = navigatorKey?.currentState?.overlay;
    if (overlay == null) return;

    showLocalBanner(
      overlay.context,
      title: title,
      body: body,
      connectionId: connectionId,
    );
  }

  /// Public static helper so other screens can show the same styled banner.
  ///
  /// Uses an [OverlayEntry] to display a card that slides down from the top,
  /// auto-dismisses after 4 seconds, and can optionally navigate to
  /// [ConnectionDetailsScreen] when [connectionId] is provided.
  static void showLocalBanner(
    BuildContext context, {
    required String title,
    required String body,
    String? connectionId,
    VoidCallback? onTap,
  }) {
    final overlay = Overlay.of(context);

    late OverlayEntry entry;
    final controller = AnimationController(
      vsync: _TickerProviderImpl(),
      duration: const Duration(milliseconds: 200),
    );

    entry = OverlayEntry(
      builder: (_) => _FCMBannerWidget(
        title: title,
        body: body,
        connectionId: connectionId,
        controller: controller,
        onTap: onTap,
        onDismiss: () {
          _removeBannerEntry(entry, controller);
        },
        navigatorContext: context,
      ),
    );

    overlay.insert(entry);
    controller.forward();

    // Auto-dismiss after 4 seconds
    Timer(const Duration(seconds: 4), () {
      _removeBannerEntry(entry, controller);
    });
  }

  static void _removeBannerEntry(
    OverlayEntry entry,
    AnimationController controller,
  ) {
    if (!entry.mounted) return;
    controller.reverse().then((_) {
      if (entry.mounted) {
        entry.remove();
      }
      controller.dispose();
    });
  }

  // ---------------------------------------------------------------------------
  // Navigation helpers
  // ---------------------------------------------------------------------------

  /// Syncs the device FCM token to Firestore users/{userId}
  Future<void> syncUserFcmToken(String userId) async {
    if (!isFcmSupported || userId.isEmpty) return;

    try {
      String? token;
      try {
        token = await _fcm.getToken();
      } catch (err) {
        if (kIsWeb) {
          debugPrint('[FCM Web] Push notifications on Chrome Web require a VAPID key from Firebase Console (Project Settings > Cloud Messaging > Web Push Certificates).');
        } else {
          debugPrint('[FCM] Error fetching device token: $err');
        }
      }

      if (token != null) {
        await _saveTokenToFirestore(userId, token);
      }

      // Auto-refresh token listener
      _fcm.onTokenRefresh.listen((newToken) {
        _saveTokenToFirestore(userId, newToken);
      });
    } catch (e) {
      debugPrint('[FCM] Token sync warning: $e');
    }
  }

  Future<void> _saveTokenToFirestore(String userId, String token) async {
    try {
      await _firestore.collection('users').doc(userId).set({
        'fcmToken': token,
        'fcmUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      debugPrint('[FCM] Token saved for user $userId');
    } catch (e) {
      debugPrint('[FCM] Error saving token to Firestore: $e');
    }
  }

  /// Clears FCM token from user document on logout
  Future<void> clearUserFcmToken(String userId) async {
    if (!isFcmSupported || userId.isEmpty) return;

    try {
      await _firestore.collection('users').doc(userId).update({
        'fcmToken': FieldValue.delete(),
      });
    } catch (_) {}
  }

  /// Routes to the appropriate screen based on [message.data['type']].
  /// Supported types: match_found, exchange_completed, connection_accepted, status_update.
  void _handleNotificationNavigation(RemoteMessage message) {
    final connectionId = message.data['connectionId'] as String?;
    final type = message.data['type'] as String?;
    final nav = navigatorKey?.currentState;

    if (nav == null) return;

    switch (type) {
      case 'match_found':
      case 'exchange_completed':
      case 'connection_accepted':
      case 'status_update':
        if (connectionId != null && connectionId.isNotEmpty) {
          nav.push(
            MaterialPageRoute(
              builder: (_) => ConnectionDetailsScreen(connectionId: connectionId),
            ),
          );
        }
        break;
      default:
        // No-op for unknown / null type (don't crash)
        if (connectionId != null && connectionId.isNotEmpty) {
          // Legacy fallback: if connectionId present but no typed route, still navigate
          nav.push(
            MaterialPageRoute(
              builder: (_) => ConnectionDetailsScreen(connectionId: connectionId),
            ),
          );
        }
        break;
    }
  }
}

// ---------------------------------------------------------------------------
// Banner widget
// ---------------------------------------------------------------------------

class _FCMBannerWidget extends StatelessWidget {
  final String title;
  final String body;
  final String? connectionId;
  final AnimationController controller;
  final VoidCallback onDismiss;
  final VoidCallback? onTap;
  final BuildContext navigatorContext;

  const _FCMBannerWidget({
    required this.title,
    required this.body,
    this.connectionId,
    required this.controller,
    required this.onDismiss,
    this.onTap,
    required this.navigatorContext,
  });

  void _handleTap() {
    onDismiss();
    if (onTap != null) {
      onTap!();
      return;
    }
    if (connectionId != null && connectionId!.isNotEmpty) {
      Navigator.of(navigatorContext).push(
        MaterialPageRoute(
          builder: (_) => ConnectionDetailsScreen(connectionId: connectionId!),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 50,
      left: 16,
      right: 16,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, -1),
          end: Offset.zero,
        ).animate(CurvedAnimation(
          parent: controller,
          curve: Curves.easeOut,
          reverseCurve: Curves.easeIn,
        )),
        child: Material(
          color: Colors.transparent,
          child: GestureDetector(
            onTap: _handleTap,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x22000000),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Icon
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: AppColors.jade,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.notifications,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Title + body
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (title.isNotEmpty)
                          Text(
                            title,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: AppColors.ink,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        if (body.isNotEmpty)
                          Text(
                            body,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.mute,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  // Dismiss button
                  GestureDetector(
                    onTap: onDismiss,
                    child: const Padding(
                      padding: EdgeInsets.only(left: 4),
                      child: Icon(Icons.close, size: 18, color: AppColors.mute),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Minimal TickerProvider for standalone AnimationController
// ---------------------------------------------------------------------------

class _TickerProviderImpl extends TickerProvider {
  @override
  Ticker createTicker(TickerCallback onTick) => Ticker(onTick);
}
