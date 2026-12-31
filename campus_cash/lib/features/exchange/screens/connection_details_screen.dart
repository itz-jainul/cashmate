import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../models/connection_model.dart';
import '../../../models/user_model.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/exchange_provider.dart';
import '../widgets/meetup_chat_widget.dart';

class ConnectionDetailsScreen extends ConsumerStatefulWidget {
  final String connectionId;
  final ConnectionModel? initialConnection;

  const ConnectionDetailsScreen({
    super.key,
    required this.connectionId,
    this.initialConnection,
  });

  @override
  ConsumerState<ConnectionDetailsScreen> createState() =>
      _ConnectionDetailsScreenState();
}

class _ConnectionDetailsScreenState
    extends ConsumerState<ConnectionDetailsScreen> {
  bool _isLoading = false;
  final TextEditingController _pinInputController = TextEditingController();
  bool _isVerifyingPin = false;
  String? _pinError;

  @override
  void dispose() {
    _pinInputController.dispose();
    super.dispose();
  }

  Future<void> _handleMarkArrived(ConnectionModel conn, String currentUserId) async {
    setState(() => _isLoading = true);
    try {
      await ref.read(exchangeServiceProvider).markUserArrived(
            connectionId: conn.id,
            userId: currentUserId,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.primary,
            content: Text('📍 Arrival marked at ${conn.location}! Partner notified.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.statusCancelled,
            content: Text(AppStrings.cleanError(e)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleVerifyPin(ConnectionModel conn, String currentUserId) async {
    final pin = _pinInputController.text.trim();
    if (pin.length != 4) {
      setState(() => _pinError = 'Please enter a 4-digit PIN.');
      return;
    }

    setState(() {
      _isVerifyingPin = true;
      _pinError = null;
    });

    try {
      await ref.read(exchangeServiceProvider).verifyMeetupPin(
            connectionId: conn.id,
            enteredPin: pin,
            userId: currentUserId,
          );
      _pinInputController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.statusCompleted,
            content: Text('🤝 In-person meetup verified successfully!'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _pinError = AppStrings.cleanError(e));
      }
    } finally {
      if (mounted) setState(() => _isVerifyingPin = false);
    }
  }

  Future<void> _handleAccept(ConnectionModel conn, String currentUserId) async {
    setState(() => _isLoading = true);
    try {
      final service = ref.read(exchangeServiceProvider);
      await service.acceptConnection(
        connectionId: conn.id,
        userId: currentUserId,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.statusCancelled,
            content: Text(AppStrings.cleanError(e)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleConfirm(ConnectionModel conn, String currentUserId) async {
    if (!conn.isMeetupVerified) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.lock_outline_rounded, color: AppColors.primary),
              SizedBox(width: 8),
              Text('Verify Meetup First'),
            ],
          ),
          content: Text(
            'Please complete the 4-digit Meetup PIN handshake with ${conn.partnerName(currentUserId)} before confirming receipt. This guarantees you are exchanging with the verified person in front of you.',
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK, Got It'),
            ),
          ],
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Confirm Exchange'),
        content: Text(
          'Confirm that you have received ₹${conn.amount} from ${conn.partnerName(currentUserId)}?\n\n'
          'Both parties must confirm to complete the exchange.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Not Yet'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.statusCompleted,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Yes, Received',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isLoading = true);
    try {
      final service = ref.read(exchangeServiceProvider);
      await service.confirmConnection(
        connectionId: conn.id,
        userId: currentUserId,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.statusCancelled,
            content: Text(AppStrings.cleanError(e)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleCancel(ConnectionModel conn, String currentUserId) async {
    final isMutuallyAccepted = conn.status == ConnectionStatus.connected;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Cancel Connection?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Are you sure you want to cancel this connection? Both users will be notified.',
            ),
            if (isMutuallyAccepted) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, size: 18, color: Color(0xFFB45309)),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Penalty note: Since this meetup was already accepted, cancelling now will record a cancellation penalty on your reliability score.',
                        style: TextStyle(fontSize: 11.5, color: Color(0xFF92400E), fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep Active'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.statusCancelled,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Yes, Cancel',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isLoading = true);
    try {
      final service = ref.read(exchangeServiceProvider);
      await service.cancelConnection(
        connectionId: conn.id,
        userId: currentUserId,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.statusCancelled,
            content: Text(AppStrings.cleanError(e)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleReportNoShow(ConnectionModel conn, String currentUserId) async {
    final partnerId = conn.partnerId(currentUserId);
    final partnerName = conn.partnerName(currentUserId);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.statusCancelled),
            SizedBox(width: 8),
            Text('Report No-Show?'),
          ],
        ),
        content: Text(
          'Did $partnerName fail to show up at the agreed meetup location (${conn.location})?\n\n'
          'This will record an official no-show strike on their profile and cancel this exchange.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.statusCancelled,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm No-Show', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isLoading = true);
    try {
      final service = ref.read(exchangeServiceProvider);
      await service.reportNoShow(
        connectionId: conn.id,
        reporterId: currentUserId,
        reportedUserId: partnerId,
        details: 'Reported no-show at ${conn.location}',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.statusCancelled,
            content: Text('No-show reported. Exchange has been cancelled.'),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.statusCancelled,
            content: Text(AppStrings.cleanError(e)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showRatingDialog(ConnectionModel conn, String currentUserId) async {
    final partnerId = conn.partnerId(currentUserId);
    final partnerName = conn.partnerName(currentUserId);
    final profile = ref.read(userProfileProvider).value;
    final myName = profile?.name.isNotEmpty == true ? profile!.name : 'Student';

    double selectedStars = 5.0;
    final selectedTags = <String>{};
    final commentController = TextEditingController();

    final availableTags = [
      'Punctual',
      'Smooth UPI',
      'Exact Cash',
      'Polite',
      'Fast Swap',
      'Great Communication',
    ];

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            top: 24,
            left: 20,
            right: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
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
              const SizedBox(height: 18),
              Text(
                'Rate your exchange with $partnerName',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Your rating builds real trust signals for the campus community.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: AppColors.mute),
              ),
              const SizedBox(height: 20),

              // Interactive Stars
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  final starIndex = index + 1;
                  return IconButton(
                    iconSize: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    onPressed: () {
                      setModalState(() => selectedStars = starIndex.toDouble());
                    },
                    icon: Icon(
                      starIndex <= selectedStars
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: AppColors.amber,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),

              // Feedback Tags
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: availableTags.map((tag) {
                  final isTagSelected = selectedTags.contains(tag);
                  return FilterChip(
                    label: Text(tag),
                    selected: isTagSelected,
                    onSelected: (selected) {
                      setModalState(() {
                        if (selected) {
                          selectedTags.add(tag);
                        } else {
                          selectedTags.remove(tag);
                        }
                      });
                    },
                    selectedColor: AppColors.okBg,
                    checkmarkColor: AppColors.jade,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isTagSelected ? AppColors.jade : AppColors.ink,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Optional Comment Field
              TextField(
                controller: commentController,
                maxLength: 200,
                decoration: InputDecoration(
                  hintText: 'Add an optional note (e.g. quick and friendly)...',
                  hintStyle: const TextStyle(fontSize: 13, color: AppColors.mute),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.line),
                  ),
                  filled: true,
                  fillColor: AppColors.surface,
                ),
              ),
              const SizedBox(height: 16),

              // Submit Button
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  setState(() => _isLoading = true);
                  try {
                    await ref.read(exchangeServiceProvider).submitRating(
                          connectionId: conn.id,
                          fromUserId: currentUserId,
                          fromUserName: myName,
                          toUserId: partnerId,
                          rating: selectedStars,
                          tags: selectedTags.toList(),
                          comment: commentController.text,
                        );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          backgroundColor: AppColors.jade,
                          content: Text('Rating submitted! Thank you for keeping CampusCash trustworthy. ⭐'),
                        ),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: AppColors.statusCancelled,
                          content: Text(AppStrings.cleanError(e)),
                        ),
                      );
                    }
                  } finally {
                    if (mounted) setState(() => _isLoading = false);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.jade,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Submit Rating', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showReportDialog(ConnectionModel conn, String currentUserId) async {
    final partnerId = conn.partnerId(currentUserId);
    final partnerName = conn.partnerName(currentUserId);

    final reasons = [
      'Did not show up at meetup',
      'Counterfeit cash / Wrong amount',
      'Asked for UPI PIN or bank credentials (Scam)',
      'Harassment or inappropriate behavior',
      'Other safety concern',
    ];

    String selectedReason = reasons.first;
    bool alsoBlock = false;
    final detailsController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Report $partnerName'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Select a reason for this report:',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                ...reasons.map((r) {
                  final isSelected = selectedReason == r;
                  return InkWell(
                    onTap: () => setDlgState(() => selectedReason = r),
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                      child: Row(
                        children: [
                          Icon(
                            isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                            size: 20,
                            color: isSelected ? AppColors.statusCancelled : AppColors.mute,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              r,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                                color: isSelected ? AppColors.ink : AppColors.mute,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 10),
                TextField(
                  controller: detailsController,
                  decoration: const InputDecoration(
                    hintText: 'Additional details (optional)...',
                    hintStyle: TextStyle(fontSize: 12),
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 10),
                CheckboxListTile(
                  title: const Text('Also block this student', style: TextStyle(fontSize: 13)),
                  value: alsoBlock,
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  onChanged: (val) => setDlgState(() => alsoBlock = val ?? false),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.statusCancelled),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Submit Report', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );

    if (result != true) return;

    setState(() => _isLoading = true);
    try {
      await ref.read(exchangeServiceProvider).reportUser(
            reporterId: currentUserId,
            reportedUserId: partnerId,
            reason: selectedReason,
            details: detailsController.text,
            connectionId: conn.id,
            alsoBlock: alsoBlock,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.jade,
            content: Text('Report submitted. ${alsoBlock ? '$partnerName has been blocked.' : ''}'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.statusCancelled,
            content: Text(AppStrings.cleanError(e)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showBlockDialog(ConnectionModel conn, String currentUserId) async {
    final partnerId = conn.partnerId(currentUserId);
    final partnerName = conn.partnerName(currentUserId);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Block $partnerName?'),
        content: Text(
          'Are you sure you want to block $partnerName?\n\n'
          'You will no longer be matched with this student, and their requests will be hidden.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.statusCancelled),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Block Student', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isLoading = true);
    try {
      await ref.read(exchangeServiceProvider).blockUser(
            currentUserId: currentUserId,
            blockedUserId: partnerId,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.ink,
            content: Text('$partnerName has been blocked.'),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.statusCancelled,
            content: Text(AppStrings.cleanError(e)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final connectionAsync =
        ref.watch(connectionByIdProvider(widget.connectionId));
    final conn = connectionAsync.value ?? widget.initialConnection;
    final currentUser = ref.watch(authStateProvider).value;

    if (conn == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Connection Details')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Loading connection details...',
                  style:
                      TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () => ref.invalidate(
                      connectionByIdProvider(widget.connectionId)),
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final currentUserId = currentUser?.uid ?? '';
    final partnerName = conn.partnerName(currentUserId);
    final isUserAccepted = conn.isAcceptedByMe(currentUserId);
    final isUserConfirmed = conn.isConfirmedByMe(currentUserId);

    final isPending = conn.status == ConnectionStatus.pending;
    final isConnected = conn.status == ConnectionStatus.connected;
    final isCompleted = conn.status == ConnectionStatus.completed;
    final isCancelled = conn.status == ConnectionStatus.cancelled;

    final myGive = conn.myHas(currentUserId);
    final myReceive = conn.myWants(currentUserId);

    final partnerId = conn.partnerId(currentUserId);
    final partnerProfileAsync = ref.watch(userProfileByIdProvider(partnerId));
    final partnerProfile = partnerProfileAsync.value;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Connection Details',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Center(child: _buildStatusPill(conn.status)),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            tooltip: 'Safety & Trust',
            onSelected: (value) {
              if (value == 'report') {
                _showReportDialog(conn, currentUserId);
              } else if (value == 'block') {
                _showBlockDialog(conn, currentUserId);
              }
            },
            itemBuilder: (ctx) => [
              const PopupMenuItem(
                value: 'report',
                child: Row(
                  children: [
                    Icon(Icons.flag_outlined, size: 18, color: AppColors.statusCancelled),
                    SizedBox(width: 10),
                    Text('Report Student', style: TextStyle(fontSize: 13)),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'block',
                child: Row(
                  children: [
                    Icon(Icons.block_rounded, size: 18, color: AppColors.ink),
                    SizedBox(width: 10),
                    Text('Block Student', style: TextStyle(fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isCompleted
                        ? [AppColors.statusCompleted, const Color(0xFF15803D)]
                        : isConnected
                            ? [AppColors.primary, AppColors.primaryDark]
                            : [AppColors.secondary, const Color(0xFF3730A3)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    Icon(
                      isCompleted
                          ? Icons.check_circle_rounded
                          : isConnected
                              ? Icons.handshake_rounded
                              : Icons.celebration_rounded,
                      color: Colors.white,
                      size: 40,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isCompleted
                          ? 'Exchange Completed!'
                          : isConnected
                              ? 'Connected with $partnerName 🤝'
                              : '🎉 Match Found!',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '₹${conn.amount}',
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Connected with $partnerName',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Peer Trust Card
              _buildPartnerTrustCard(partnerName, partnerProfile),
              const SizedBox(height: 16),

              // Exchange Overview Card (You Give / You Receive)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _buildGiveReceiveColumn(
                              title: 'You Give',
                              type: myGive,
                              isGive: true,
                            ),
                          ),
                          Container(
                            height: 40,
                            width: 1,
                            color: AppColors.border,
                          ),
                          Expanded(
                            child: _buildGiveReceiveColumn(
                              title: 'You Receive',
                              type: myReceive,
                              isGive: false,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Meetup Location Info
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.location_on_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Meetup Spot',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMuted,
                              ),
                            ),
                            Text(
                              conn.location,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Meetup Coordination Chat
              if (currentUser != null && !isCancelled) ...[
                MeetupChatWidget(
                  chatId: conn.id,
                  currentUserId: currentUserId,
                  currentUserName: currentUser.displayName?.isNotEmpty == true
                      ? currentUser.displayName!
                      : (currentUser.email?.split('@').first ?? 'Student'),
                  isReadOnly: isCompleted || isCancelled,
                  location: conn.location,
                ),
                const SizedBox(height: 20),
              ],

              // In-Person Meetup Verification & PIN Handshake Card
              if (isConnected) ...[
                _buildInPersonMeetupVerificationCard(conn, currentUserId, partnerName),
                const SizedBox(height: 20),
              ],

              // Safety Reminder Banner
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      size: 20,
                      color: Color(0xFFB45309),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Meet in a safe public place. CashMate does not hold or process money. Never share OTPs, PINs, or bank passwords.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF92400E),
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Action Buttons Based on Lifecycle State
              if (isPending) ...[
                if (!isUserAccepted)
                  ElevatedButton(
                    onPressed:
                        _isLoading ? null : () => _handleAccept(conn, currentUserId),
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text('Accept Connection'),
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Waiting for $partnerName to accept...',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed:
                      _isLoading ? null : () => _handleCancel(conn, currentUserId),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.statusCancelled,
                    side: const BorderSide(color: AppColors.statusCancelled),
                  ),
                  child: const Text('Cancel Match'),
                ),
              ] else if (isConnected) ...[
                if (!isUserConfirmed)
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.statusCompleted,
                    ),
                    onPressed: _isLoading
                        ? null
                        : () => _handleConfirm(conn, currentUserId),
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                conn.isMeetupVerified
                                    ? Icons.check_circle_outline_rounded
                                    : Icons.lock_outline_rounded,
                                size: 18,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                conn.isMeetupVerified
                                    ? 'I Have Received ₹${conn.amount}'
                                    : 'Verify PIN & Confirm ₹${conn.amount}',
                              ),
                            ],
                          ),
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.statusCompletedBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.statusCompleted,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Waiting for $partnerName to confirm receipt...',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.statusCompleted,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed:
                      _isLoading ? null : () => _handleCancel(conn, currentUserId),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.statusCancelled,
                    side: const BorderSide(color: AppColors.statusCancelled),
                  ),
                  child: const Text('Cancel Exchange'),
                ),
                const SizedBox(height: 10),
                Center(
                  child: TextButton.icon(
                    onPressed: _isLoading ? null : () => _handleReportNoShow(conn, currentUserId),
                    icon: const Icon(Icons.person_off_outlined, size: 16, color: AppColors.statusCancelled),
                    label: const Text(
                      'Partner did not show up? Report No-Show',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.statusCancelled,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ] else if (isCompleted) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.statusCompletedBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.verified_rounded,
                        color: AppColors.statusCompleted,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Exchange Completed Successfully!',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.statusCompleted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (!conn.isRatedByMe(currentUserId)) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFF0FDF4), Color(0xFFDCFCE7)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.jade.withValues(alpha: 0.3)),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.jade.withValues(alpha: 0.08),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.star_rounded, size: 40, color: AppColors.amber),
                        const SizedBox(height: 8),
                        Text(
                          'Rate your exchange with $partnerName',
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Help fellow campus peers know who is punctual, polite, and trustworthy.',
                          style: TextStyle(fontSize: 12.5, color: AppColors.mute),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton.icon(
                          onPressed: () => _showRatingDialog(conn, currentUserId),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.jade,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: const Icon(Icons.rate_review_rounded, size: 18),
                          label: const Text('Leave Rating & Review', style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.star_rounded, size: 20, color: AppColors.amber),
                        const SizedBox(width: 8),
                        Text(
                          'You reviewed $partnerName. Thank you! ⭐',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ] else if (isCancelled) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.statusCancelledBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.cancel_outlined,
                        color: AppColors.statusCancelled,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'This exchange was cancelled.',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.statusCancelled,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGiveReceiveColumn({
    required String title,
    required String type,
    required bool isGive,
  }) {
    final isCash = type.toLowerCase() == 'cash';
    return Column(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isCash
                  ? Icons.payments_outlined
                  : Icons.account_balance_wallet_outlined,
              size: 18,
              color: isCash ? AppColors.cashColor : AppColors.digitalColor,
            ),
            const SizedBox(width: 6),
            Text(
              type.toUpperCase(),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: isCash ? AppColors.cashColor : AppColors.digitalColor,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatusPill(ConnectionStatus status) {
    Color bg;
    Color fg;
    String label;

    switch (status) {
      case ConnectionStatus.pending:
        bg = AppColors.statusSearchingBg;
        fg = AppColors.statusSearching;
        label = 'Pending';
        break;
      case ConnectionStatus.connected:
        bg = AppColors.primaryContainer;
        fg = AppColors.primary;
        label = 'Connected';
        break;
      case ConnectionStatus.completed:
        bg = AppColors.statusCompletedBg;
        fg = AppColors.statusCompleted;
        label = 'Completed';
        break;
      case ConnectionStatus.cancelled:
        bg = AppColors.statusCancelledBg;
        fg = AppColors.statusCancelled;
        label = 'Cancelled';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }

  Widget _buildPartnerTrustCard(String partnerName, UserModel? profile) {
    final rating = profile?.displayRating ?? '5.0';
    final reviewCount = profile?.ratingCount ?? 0;
    final reliability = profile?.reliabilityRate ?? 100;
    final noShowCount = profile?.noShowCount ?? 0;
    final cancellationCount = profile?.cancellationCount ?? 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: AppColors.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    partnerName.isNotEmpty ? partnerName[0].toUpperCase() : '?',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.jade,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          partnerName,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.verified_rounded, size: 14, color: AppColors.jade),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(Icons.star_rounded, size: 14, color: AppColors.amber),
                        const SizedBox(width: 2),
                        Text(
                          rating,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        Text(
                          reviewCount > 0 ? ' ($reviewCount reviews)' : ' (New peer)',
                          style: const TextStyle(fontSize: 11.5, color: AppColors.mute),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: AppColors.okBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '$reliability% Reliable',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.jade,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          // No-show Warning Banner
          if (noShowCount > 0) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, size: 16, color: Color(0xFFDC2626)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '⚠️ Caution: $noShowCount reported no-show strike(s) on record for this student.',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFFB91C1C),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Post-acceptance cancellation note
          if (cancellationCount > 0 && noShowCount == 0) ...[
            const SizedBox(height: 6),
            Text(
              '$cancellationCount past post-handshake cancellation(s)',
              style: const TextStyle(fontSize: 11, color: AppColors.mute),
            ),
          ],
        ],
      ),
    );
  }

  // --- In-Person Meetup Verification & Handshake PIN Widget ---
  Widget _buildInPersonMeetupVerificationCard(
    ConnectionModel conn,
    String currentUserId,
    String partnerName,
  ) {
    final isArrivedMe = conn.isArrivedByMe(currentUserId);
    final isArrivedPartner = conn.isArrivedByPartner(currentUserId);
    final isCash = conn.isCashProvider(currentUserId);
    final isVerified = conn.isMeetupVerified;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isVerified ? const Color(0xFFF0FDF4) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isVerified ? const Color(0xFFBBF7D0) : AppColors.border,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row with icon & status
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isVerified
                      ? const Color(0xFFDCFCE7)
                      : AppColors.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isVerified
                      ? Icons.verified_rounded
                      : Icons.handshake_rounded,
                  color: isVerified
                      ? const Color(0xFF16A34A)
                      : AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isVerified
                          ? 'In-Person Meetup Verified'
                          : 'In-Person Handshake Verification',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: isVerified
                            ? const Color(0xFF15803D)
                            : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isVerified
                          ? 'Both students are together. Safe to exchange.'
                          : 'Confirm you both reached the spot & met',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (isVerified)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'VERIFIED',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF15803D),
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.line),
          const SizedBox(height: 16),

          // Step 1: Arrival Check-In Status
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isArrivedMe
                        ? const Color(0xFFECFDF5)
                        : const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isArrivedMe
                          ? const Color(0xFFA7F3D0)
                          : const Color(0xFFE5E7EB),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Your Status',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (isArrivedMe)
                        const Row(
                          children: [
                            Icon(Icons.check_circle_rounded,
                                size: 14, color: AppColors.primary),
                            SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                "I'm Here",
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        )
                      else
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              visualDensity: VisualDensity.compact,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: _isLoading
                                ? null
                                : () => _handleMarkArrived(conn, currentUserId),
                            child: const Text(
                              "I've Arrived",
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isArrivedPartner
                        ? const Color(0xFFECFDF5)
                        : const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isArrivedPartner
                          ? const Color(0xFFA7F3D0)
                          : const Color(0xFFE5E7EB),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "$partnerName's Status",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            isArrivedPartner
                                ? Icons.check_circle_rounded
                                : Icons.schedule_rounded,
                            size: 14,
                            color: isArrivedPartner
                                ? AppColors.primary
                                : AppColors.amber,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              isArrivedPartner ? 'At Spot' : 'On the way',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: isArrivedPartner
                                    ? AppColors.primary
                                    : AppColors.amber,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Step 2: 4-digit Meetup Handshake PIN
          if (isVerified)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.lock_open_rounded, size: 18, color: Color(0xFF15803D)),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'PIN Verified. You are confirmed face-to-face.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF15803D),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            if (isCash) ...[
              // The Cash Provider shares the PIN
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Your 4-Digit Handshake PIN',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF92400E),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFF59E0B), width: 1.5),
                      ),
                      child: Text(
                        conn.displayPin.split('').join('  '),
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 4,
                          color: Color(0xFFB45309),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'When you meet $partnerName, tell them this PIN so they can verify you before sending UPI.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF92400E),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              // The Digital Payer asks for and enters the PIN
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Enter $partnerName\'s Meetup PIN',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E40AF),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Ask your partner for the 4-digit code shown on their screen to confirm you met:',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF1E3A8A),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _pinInputController,
                            keyboardType: TextInputType.number,
                            maxLength: 4,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 6,
                              color: AppColors.textPrimary,
                            ),
                            decoration: InputDecoration(
                              counterText: '',
                              hintText: '• • • •',
                              hintStyle: const TextStyle(
                                letterSpacing: 6,
                                color: AppColors.mute,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(color: Color(0xFF93C5FD)),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(color: Color(0xFF93C5FD)),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2563EB),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: _isVerifyingPin
                              ? null
                              : () => _handleVerifyPin(conn, currentUserId),
                          child: _isVerifyingPin
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Verify',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ],
                    ),
                    if (_pinError != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        _pinError!,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.red,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

