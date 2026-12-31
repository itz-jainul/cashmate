import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/reliability_dashboard.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/screens/onboarding_screen.dart';
import '../../exchange/providers/exchange_provider.dart';
import '../../history/screens/history_screen.dart';
import 'edit_profile_screen.dart';
import 'notification_preferences_screen.dart';
import 'privacy_security_screen.dart';
import 'safety_guidelines_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);
    final authUser = ref.watch(authStateProvider).value;

    final profile = profileAsync.value;
    final name = profile?.name.isNotEmpty == true
        ? profile!.name
        : (authUser?.displayName ?? 'Student');
    final email = profile?.email.isNotEmpty == true
        ? profile!.email
        : (authUser?.email ?? 'user@cashmate.com');
    final completedCount = profile?.completedExchanges ?? 0;
    final ratingDisplay = profile?.displayRating ?? '5.0';
    final ratingCount = profile?.ratingCount ?? 0;
    final reliability = profile?.reliabilityRate ?? 100;
    final noShowCount = profile?.noShowCount ?? 0;
    final cancellationCount = profile?.cancellationCount ?? 0;
    final blockedCount = profile?.blockedUsers.length ?? 0;

    // Gamified Peer Level Progress (New peer -> Trusted peer -> Campus Champion)
    final int nextTierTarget = completedCount < 5 ? 5 : (completedCount < 15 ? 15 : 30);
    final double progress = (completedCount / nextTierTarget).clamp(0.0, 1.0);
    final String tierName = completedCount < 5
        ? 'New peer'
        : (completedCount < 15 ? 'Trusted peer' : 'Campus Champion');
    final String targetTier = completedCount < 5
        ? 'Trusted peer'
        : (completedCount < 15 ? 'Campus Champion' : 'Elite Provider');
    final int remainingSwaps = (nextTierTarget - completedCount).clamp(0, 999);

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.bgTop, AppColors.bg],
          stops: [0.0, 0.45],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 110),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Header Bar: "Profile" + Edit Icon Button
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Profile',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.025,
                            color: AppColors.ink,
                          ),
                        ),
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const EditProfileScreen(),
                                ),
                              );
                            },
                            borderRadius: BorderRadius.circular(50),
                            child: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: AppColors.card,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.line),
                              ),
                              child: const Icon(
                                Icons.edit_outlined,
                                size: 20,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // 2. Stitch Hero Card: Squircle Avatar, Name, Email, Chips, and Level Bar
                    Container(
                      padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: AppColors.line),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          // Squircle Avatar with Verified Checkmark
                          Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 88,
                                height: 88,
                                decoration: BoxDecoration(
                                  color: AppColors.okBg,
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                child: Center(
                                  child: Text(
                                    name.isNotEmpty ? name[0].toUpperCase() : 'S',
                                    style: const TextStyle(
                                      fontSize: 38,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.jade,
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: -4,
                                right: -4,
                                child: Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: AppColors.jade,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 3),
                                  ),
                                  child: const Icon(
                                    Icons.check,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Name
                          Text(
                            name,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.02,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 2),

                          // Email
                          Text(
                            email,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.mute,
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Chips: Student verified & Joined Date
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                                decoration: BoxDecoration(
                                  color: AppColors.okBg,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.check, size: 13, color: AppColors.jade),
                                    SizedBox(width: 4),
                                    Text(
                                      'Student verified',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.jade,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEEF3F0),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  profile?.createdAt != null
                                      ? 'Joined ${DateFormat('MMM yyyy').format(profile!.createdAt)}'
                                      : 'Joined Oct 2026',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.mute,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          // Level Progress Card (.lvl)
                          Container(
                            margin: const EdgeInsets.only(top: 18),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: AppColors.bg,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        tierName,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.ink,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '$completedCount of $nextTierTarget swaps',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.mute,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 9),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: LinearProgressIndicator(
                                    value: progress,
                                    minHeight: 8,
                                    backgroundColor: const Color(0x1F10201B),
                                    valueColor: const AlwaysStoppedAnimation<Color>(AppColors.jade),
                                  ),
                                ),
                                const SizedBox(height: 7),
                                Text(
                                  remainingSwaps > 0
                                      ? '$remainingSwaps more swaps to become a $targetTier'
                                      : 'Highest campus peer tier achieved 🎉',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.mute,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 3. Reliability Dashboard (animated ring + metric breakdown + trust badge)
                    // Shows detailed reliability stats when the profile has loaded;
                    // collapses to nothing while the profile is still being fetched.
                    if (profile != null)
                      ReliabilityDashboard(user: profile)
                    else
                      const SizedBox.shrink(),

                    // Trust Warning / Penalty Card
                    if (noShowCount > 0) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.warning_amber_rounded, size: 20, color: Color(0xFFDC2626)),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '$noShowCount No-Show Strike${noShowCount > 1 ? 's' : ''} Recorded',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFFB91C1C),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Repeated no-shows decrease your peer reliability score and may lead to temporary matching restrictions.',
                                    style: TextStyle(fontSize: 11.5, color: Color(0xFF991B1B), height: 1.3),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else if (cancellationCount > 0) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline_rounded, size: 18, color: Color(0xFFB45309)),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '$cancellationCount post-handshake cancellation(s) recorded. Current reliability score: $reliability%.',
                                style: const TextStyle(fontSize: 12, color: Color(0xFF92400E), fontWeight: FontWeight.w500),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),

                    // 4. Exchange History Direct Card
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const HistoryScreen(),
                              ),
                            );
                          },
                          borderRadius: BorderRadius.circular(22),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: AppColors.digitalBg,
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                  child: const Icon(
                                    Icons.access_time_rounded,
                                    color: AppColors.dig,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Exchange history',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.ink,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'View receipts & past peer swaps',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: AppColors.mute,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppColors.mute,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 5. Safety Notice Banner: "CashMate never holds your money"
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.shield_outlined,
                            size: 22,
                            color: AppColors.jade,
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'CashMate never holds your money',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.ink,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'You swap directly with your match. Never share your UPI PIN, passwords or OTPs.',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    height: 1.35,
                                    color: AppColors.mute,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // 6. Section 1: ACCOUNT
                    _buildSectionTitle('ACCOUNT'),
                    _buildGroupContainer([
                      _buildMenuRow(
                        icon: Icons.edit_outlined,
                        title: 'Edit profile',
                        subtitle: 'Name and phone number',
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const EditProfileScreen(),
                            ),
                          );
                        },
                      ),
                      _buildMenuRow(
                        icon: Icons.notifications_none_rounded,
                        title: 'Notifications',
                        subtitle: 'Match alerts, chat and sound',
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const NotificationPreferencesScreen(),
                            ),
                          );
                        },
                      ),
                      _buildMenuRow(
                        icon: Icons.block_rounded,
                        title: 'Blocked peers',
                        subtitle: blockedCount > 0
                            ? '$blockedCount blocked student(s)'
                            : 'Students you never want to match with',
                        isLast: true,
                        onTap: () => _showBlockedUsersModal(
                          context,
                          ref,
                          authUser?.uid ?? '',
                          profile?.blockedUsers ?? [],
                        ),
                      ),
                    ]),

                    // 7. Section 2: TRUST AND SAFETY
                    _buildSectionTitle('TRUST AND SAFETY'),
                    _buildGroupContainer([
                      _buildMenuRow(
                        icon: Icons.chat_bubble_outline_rounded,
                        title: 'Peer reviews',
                        subtitle: ratingCount > 0
                            ? '$ratingCount review(s) received'
                            : 'Feedback from people you swapped with',
                        badgeText: 'New',
                        onTap: () => _showMyReviewsModal(
                          context,
                          ref,
                          authUser?.uid ?? '',
                        ),
                      ),
                      _buildMenuRow(
                        icon: Icons.place_outlined,
                        title: 'Campus safety guidelines',
                        subtitle: 'Safe meetup spots and tips',
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const SafetyGuidelinesScreen(),
                            ),
                          );
                        },
                      ),
                      _buildMenuRow(
                        icon: Icons.lock_outline_rounded,
                        title: 'Privacy and security',
                        subtitle: 'How your data is protected',
                        isLast: true,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const PrivacySecurityScreen(),
                            ),
                          );
                        },
                      ),
                    ]),

                    // 8. Section 3: HELP
                    _buildSectionTitle('HELP'),
                    _buildGroupContainer([
                      _buildMenuRow(
                        icon: Icons.explore_outlined,
                        title: 'How CashMate works',
                        subtitle: 'A quick walkthrough',
                        isLast: true,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  const OnboardingScreen(isFromSettings: true),
                            ),
                          );
                        },
                      ),
                    ]),
                    const SizedBox(height: 22),

                    // 9. Red Logout Action Button
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          _showConfirmationSheet(
                            context: context,
                            title: 'Log out of CashMate?',
                            description:
                                'You will need to sign in again to see your requests.',
                            confirmButtonText: 'Log out',
                            isDestructive: true,
                            onConfirm: () async {
                              await ref.read(authServiceProvider).signOut();
                            },
                          );
                        },
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: AppColors.redBg,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: const Color(0xFFF2C4CA),
                              width: 1.5,
                            ),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.logout_rounded,
                                color: AppColors.red,
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Log out',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.red,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // 10. Delete Account Text Action
                    Center(
                      child: TextButton(
                        onPressed: () {
                          _showConfirmationSheet(
                            context: context,
                            title: 'Delete your account?',
                            description:
                                'This permanently removes your profile and history. It cannot be undone.',
                            confirmButtonText: 'Delete',
                            isDestructive: true,
                            onConfirm: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Account deletion requested'),
                                ),
                              );
                            },
                          );
                        },
                        child: const Text(
                          'Delete my account',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.mute,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),

                    // Version
                    const Text(
                      'CashMate v1.0.0',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.mute,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 3-Stat Tile Component
  Widget _buildStatTile({
    required String numberText,
    required String title,
    required String subtitle,
    bool hasStar = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hasStar) ...[
                  const Icon(
                    Icons.star_rounded,
                    size: 20,
                    color: Color(0xFFE8A317),
                  ),
                  const SizedBox(width: 2),
                ],
                Text(
                  numberText,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.02,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.mute,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }

  // Section Header
  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 22, 4, 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.06,
          color: AppColors.mute,
        ),
      ),
    );
  }

  // Grouped Menu Container
  Widget _buildGroupContainer(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }

  // Single Menu Row
  Widget _buildMenuRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    String? badgeText,
    bool isLast = false,
  }) {
    return Column(
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.okBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: AppColors.jade, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.mute,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (badgeText != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.cashBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badgeText,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.amber,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: AppColors.mute,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (!isLast) const Divider(height: 1, color: AppColors.line),
      ],
    );
  }

  // Sleek Bottom Confirmation Sheet
  void _showConfirmationSheet({
    required BuildContext context,
    required String title,
    required String description,
    required String confirmButtonText,
    required VoidCallback onConfirm,
    bool isDestructive = false,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
        decoration: const BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              description,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.mute,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: const BorderSide(color: AppColors.line, width: 1.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      backgroundColor: isDestructive ? AppColors.red : AppColors.jade,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      onConfirm();
                    },
                    child: Text(
                      confirmButtonText,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Peer Reviews Modal
  void _showMyReviewsModal(BuildContext context, WidgetRef ref, String userId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final reviewsAsync = ref.watch(userReviewsProvider(userId));
          return Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.75,
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Reviews Received',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: reviewsAsync.when(
                    loading: () => const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    error: (err, _) => Center(
                      child: Text('Unable to load reviews: $err'),
                    ),
                    data: (reviews) {
                      if (reviews.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.star_border_rounded,
                                size: 48,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'No reviews yet',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                  color: AppColors.ink,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Complete exchanges to build peer trust ratings.',
                                style: TextStyle(
                                  color: AppColors.mute,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                      return ListView.separated(
                        itemCount: reviews.length,
                        separatorBuilder: (context, index) => const Divider(
                          height: 16,
                          color: AppColors.line,
                        ),
                        itemBuilder: (ctx, idx) {
                          final r = reviews[idx];
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      r.fromUserName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.star_rounded,
                                          size: 16,
                                          color: Color(0xFFE8A317),
                                        ),
                                        const SizedBox(width: 2),
                                        Text(
                                          r.rating.toStringAsFixed(1),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                            color: AppColors.ink,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                if (r.tags.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 6,
                                    children: r.tags
                                        .map(
                                          (tag) => Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.okBg,
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              tag,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.jade,
                                              ),
                                            ),
                                          ),
                                        )
                                        .toList(),
                                  ),
                                ],
                                if (r.comment != null && r.comment!.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    r.comment!,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.mute,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // Blocked Users Modal
  void _showBlockedUsersModal(
    BuildContext context,
    WidgetRef ref,
    String currentUserId,
    List<String> blockedUsers,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.7,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Blocked Peers',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Blocked students will never see your requests or match with you.',
              style: TextStyle(fontSize: 13, color: AppColors.mute),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: blockedUsers.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.check_circle_outline_rounded,
                            size: 48,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'No Blocked Students',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'You have not blocked any campus peers.',
                            style: TextStyle(
                              color: AppColors.mute,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      itemCount: blockedUsers.length,
                      separatorBuilder: (context, index) => const Divider(
                        height: 1,
                        color: AppColors.line,
                      ),
                      itemBuilder: (ctx, idx) {
                        final blockedId = blockedUsers[idx];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(
                            backgroundColor: AppColors.redBg,
                            child: Icon(
                              Icons.person_off_rounded,
                              color: AppColors.red,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            'Peer ID: ${blockedId.length > 8 ? blockedId.substring(0, 8) : blockedId}...',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          trailing: TextButton(
                            onPressed: () async {
                              await ref.read(exchangeServiceProvider).unblockUser(
                                    currentUserId: currentUserId,
                                    blockedUserId: blockedId,
                                  );
                              if (ctx.mounted) {
                                Navigator.pop(ctx);
                              }
                            },
                            child: const Text(
                              'Unblock',
                              style: TextStyle(
                                color: AppColors.red,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
