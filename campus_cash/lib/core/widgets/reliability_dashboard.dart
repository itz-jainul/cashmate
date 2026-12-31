import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../../models/user_model.dart';

/// A detailed, animated reliability breakdown card for a CampusCash user.
///
/// Shows:
/// - Animated circular reliability ring (green / amber / red)
/// - Four metric breakdown rows (Completed, Cancellations, No-Shows, Rating)
/// - Formula explainer bottom sheet (tappable ?)
/// - Trust badge pill
class ReliabilityDashboard extends StatelessWidget {
  const ReliabilityDashboard({super.key, required this.user});

  final UserModel user;

  // ── Helpers ──────────────────────────────────────────────────────────────

  /// Pick ring colour based on reliability score.
  Color _ringColor(int rate) {
    if (rate >= 80) return AppColors.jade;
    if (rate >= 50) return AppColors.cash; // warm amber / gold
    return AppColors.red;
  }

  /// Background colour for the trust badge pill.
  Color _badgeBg(String label) {
    switch (label) {
      case 'Trusted Peer':
      case 'Campus Champion':
        return AppColors.okBg;
      case 'Active Trader':
        return AppColors.cashBg;
      case 'High No-Show Risk':
        return AppColors.redBg;
      default: // 'Student Verified'
        return AppColors.line;
    }
  }

  /// Text/icon colour for the trust badge pill.
  Color _badgeFg(String label) {
    switch (label) {
      case 'Trusted Peer':
      case 'Campus Champion':
        return AppColors.jade;
      case 'Active Trader':
        return AppColors.amber;
      case 'High No-Show Risk':
        return AppColors.red;
      default:
        return AppColors.mute;
    }
  }

  // ── Bottom sheet ──────────────────────────────────────────────────────────

  void _showFormulaSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'How is Reliability calculated?',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 14),
            // Formula box
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.field,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                'Reliability = Completed ÷ (Completed + Cancellations + 2 × No-Shows) × 100%',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.ink,
                  fontFamily: 'monospace',
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'No-shows are weighted 2× because they waste your partner\'s time.',
              style: TextStyle(fontSize: 13, color: AppColors.mute, height: 1.5),
            ),
            const SizedBox(height: 8),
            const Text(
              'A score of 100% means every session you requested was completed successfully.',
              style: TextStyle(fontSize: 13, color: AppColors.mute, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final int rate = user.reliabilityRate;
    final double target = rate / 100.0;
    final Color ringColor = _ringColor(rate);
    final String badge = user.trustBadgeLabel;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header row: ring + metric breakdown ─────────────────────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Animated circular ring
              _AnimatedRing(target: target, color: ringColor, rate: rate),
              const SizedBox(width: 20),
              // Metric breakdown column
              Expanded(child: _MetricBreakdown(user: user)),
            ],
          ),

          const SizedBox(height: 14),

          // ── Footer row: trust badge + formula explainer ─────────────────
          Row(
            children: [
              // Trust badge pill
              _TrustBadge(
                label: badge,
                bg: _badgeBg(badge),
                fg: _badgeFg(badge),
              ),

              const Spacer(),

              // Formula explainer chip
              GestureDetector(
                onTap: () => _showFormulaSheet(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.field,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.help_outline_rounded,
                          size: 14, color: AppColors.mute),
                      SizedBox(width: 4),
                      Text(
                        'How is this calculated?',
                        style: TextStyle(fontSize: 11, color: AppColors.mute),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Private sub-widgets ────────────────────────────────────────────────────

/// Animated circular progress ring with centered reliability text.
class _AnimatedRing extends StatelessWidget {
  const _AnimatedRing({
    required this.target,
    required this.color,
    required this.rate,
  });

  final double target;
  final Color color;
  final int rate;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: target),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOut,
      builder: (context, value, _) {
        return SizedBox(
          width: 90,
          height: 90,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Track ring (muted background arc)
              CircularProgressIndicator(
                value: 1.0,
                strokeWidth: 8,
                strokeCap: StrokeCap.round,
                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.line),
              ),
              // Animated fill ring
              CircularProgressIndicator(
                value: value,
                strokeWidth: 8,
                strokeCap: StrokeCap.round,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
              // Centre text
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$rate%',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: color,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Reliability',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.mute,
                      height: 1,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Four-row metric breakdown (Completed / Cancellations / No-Shows / Rating).
class _MetricBreakdown extends StatelessWidget {
  const _MetricBreakdown({required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _MetricRow(
          emoji: '✅',
          label: 'Swaps',
          value: '${user.completedExchanges}',
          color: AppColors.jade,
        ),
        const SizedBox(height: 6),
        _MetricRow(
          emoji: '❌',
          label: 'Cancellations',
          value: '${user.cancellationCount}',
          color: AppColors.amber,
        ),
        const SizedBox(height: 6),
        _MetricRow(
          emoji: '⚠️',
          label: 'No-Shows ×2',
          value: '${user.noShowCount}',
          color: AppColors.red,
        ),
        const SizedBox(height: 6),
        _MetricRow(
          emoji: '⭐',
          label: 'Rating',
          value: user.displayRating,
          color: AppColors.ink,
        ),
      ],
    );
  }
}

/// A single metric label + value row.
class _MetricRow extends StatelessWidget {
  const _MetricRow({
    required this.emoji,
    required this.label,
    required this.value,
    required this.color,
  });

  final String emoji;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 13)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.mute),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}

/// Rounded pill chip showing the user's trust badge label.
class _TrustBadge extends StatelessWidget {
  const _TrustBadge({
    required this.label,
    required this.bg,
    required this.fg,
  });

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}
