import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../models/exchange_request_model.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/exchange_provider.dart';
import 'connection_details_screen.dart';
import 'create_request_screen.dart';
import 'searching_match_screen.dart';

class RequestsScreen extends ConsumerStatefulWidget {
  const RequestsScreen({super.key});

  @override
  ConsumerState<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends ConsumerState<RequestsScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  String _filter = 'all'; // 'all', 'cash', 'digital'
  String _searchQuery = '';
  int _sortIndex = 0; // 0: Nearest, 1: Newest, 2: Amount
  final List<String> _sortLabels = const ['Nearest', 'Newest', 'Amount'];

  bool _isConnecting = false;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  // Rotating avatar background palettes from the design specification
  static const List<List<Color>> _avatarPalettes = [
    [Color(0xFFFFF4DC), Color(0xFF9A6500)], // Amber
    [Color(0xFFECEAFE), Color(0xFF4B3FD6)], // Lavender
    [Color(0xFFE2F5EC), Color(0xFF0B8F63)], // Mint
  ];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.45).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _searchController.addListener(() {
      setState(() => _searchQuery = _searchController.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _cycleSort() {
    setState(() => _sortIndex = (_sortIndex + 1) % _sortLabels.length);
  }

  void _resetSearchAndFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _filter = 'all';
    });
    _searchFocus.unfocus();
  }

  String _formatTimeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} hr ago';
    return '${diff.inDays} d ago';
  }

  Future<void> _handleConnect(ExchangeRequestModel targetReq) async {
    final authUser = ref.read(authStateProvider).value;
    final profile = ref.read(userProfileProvider).value;
    if (authUser == null) return;

    final myActiveReq = ref.read(activeRequestProvider).value;

    // Guard: Prevent conflicting matches if already accepted/matched
    if (myActiveReq != null &&
        (myActiveReq.status == ExchangeStatus.matched ||
            myActiveReq.status == ExchangeStatus.accepted)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.statusCancelled,
          content: Text(
            'You already have an active exchange in progress. Please complete or cancel it first.',
          ),
        ),
      );
      return;
    }

    final hasDifferentActiveSearch = myActiveReq != null &&
        myActiveReq.status == ExchangeStatus.searching &&
        (myActiveReq.has != targetReq.wants ||
            myActiveReq.wants != targetReq.has ||
            myActiveReq.amount != targetReq.amount);

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: AppColors.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.handshake_rounded,
                    color: AppColors.jade,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Connect with ${targetReq.userName}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Text(
                            'Exchange ₹${targetReq.amount}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.jade,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Row(
                            children: [
                              const Icon(Icons.star_rounded, size: 14, color: AppColors.amber),
                              const SizedBox(width: 2),
                              Text(
                                targetReq.userRating.toStringAsFixed(1),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                              ),
                              Text(
                                targetReq.userRatingCount > 0
                                    ? ' (${targetReq.userRatingCount})'
                                    : ' (New)',
                                style: const TextStyle(fontSize: 11, color: AppColors.mute),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (targetReq.userNoShowCount > 0) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                        'Caution: ${targetReq.userName} has ${targetReq.userNoShowCount} reported no-show strike(s).',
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
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'You Give',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.mute,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        targetReq.wants.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 18, color: AppColors.line),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'You Receive',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.mute,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        targetReq.has.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.jade,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 18, color: AppColors.line),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Meetup Spot',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.mute,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Row(
                        children: [
                          const Icon(Icons.location_on_rounded, size: 14, color: AppColors.jade),
                          const SizedBox(width: 4),
                          Text(
                            targetReq.location,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (hasDifferentActiveSearch) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        size: 18, color: Color(0xFFB45309)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'This will update your current active search (₹${myActiveReq.amount}, ${myActiveReq.has.toUpperCase()} → ${myActiveReq.wants.toUpperCase()}) to match this exchange.',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF92400E),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            const Row(
              children: [
                Icon(Icons.shield_outlined, size: 16, color: AppColors.mute),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Both users must accept to confirm the meetup handshake.',
                    style: TextStyle(fontSize: 11.5, color: AppColors.mute),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.line),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Cancel',
                        style: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.jade,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(
                      hasDifferentActiveSearch ? 'Update & Connect' : 'Confirm Match',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;

    setState(() => _isConnecting = true);
    try {
      final service = ref.read(exchangeServiceProvider);
      final myName = profile?.name.isNotEmpty == true
          ? profile!.name
          : (authUser.displayName ?? 'Student');

      final connection = await service.connectToRequest(
        currentUserId: authUser.uid,
        currentUserName: myName,
        targetRequestId: targetReq.id,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.jade,
            content: Text('Connection request sent! 🎉 Match created.'),
          ),
        );

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ConnectionDetailsScreen(
              connectionId: connection.id,
              initialConnection: connection,
            ),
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
      if (mounted) setState(() => _isConnecting = false);
    }
  }

  Future<void> _showQuickReportDialog(ExchangeRequestModel req) async {
    final currentUserId = ref.read(authStateProvider).value?.uid;
    if (currentUserId == null) return;

    final reasons = [
      'Fake or spam request',
      'Suspicious UPI / Banking details',
      'Inappropriate username or harassment',
      'Other campus safety concern',
    ];
    String selectedReason = reasons.first;
    bool alsoBlock = false;
    final detailsController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Report ${req.userName}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Why are you reporting this request?',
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
                            size: 18,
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

    try {
      await ref.read(exchangeServiceProvider).reportUser(
            reporterId: currentUserId,
            reportedUserId: req.userId,
            reason: selectedReason,
            details: detailsController.text,
            requestId: req.id,
            alsoBlock: alsoBlock,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.jade,
            content: Text('Report submitted. ${alsoBlock ? '${req.userName} has been blocked.' : ''}'),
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
    }
  }

  Future<void> _showQuickBlockDialog(ExchangeRequestModel req) async {
    final currentUserId = ref.read(authStateProvider).value?.uid;
    if (currentUserId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Block ${req.userName}?'),
        content: Text(
          'Are you sure you want to block ${req.userName}?\n\n'
          'Their exchange requests will no longer appear in your public campus feed and they cannot match with you.',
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

    try {
      await ref.read(exchangeServiceProvider).blockUser(
            currentUserId: currentUserId,
            blockedUserId: req.userId,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.ink,
            content: Text('${req.userName} has been blocked.'),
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
    }
  }

  @override
  Widget build(BuildContext context) {
    final publicRequestsAsync = ref.watch(publicRequestsProvider);
    final activeRequestAsync = ref.watch(activeRequestProvider);
    final currentUserId = ref.watch(authStateProvider).value?.uid;
    final myActiveReq = activeRequestAsync.value;

    final allRawRequests = publicRequestsAsync.value ?? [];

    // All active public requests on campus, including user's own request
    final requestsToUse = allRawRequests;

    // Compute filter counts
    final totalCount = requestsToUse.length;
    final wantsCashCount =
        requestsToUse.where((r) => r.wants.toLowerCase() == 'cash').length;
    final wantsDigitalCount =
        requestsToUse.where((r) => r.wants.toLowerCase() == 'digital').length;

    // Apply Filter & Search
    final filtered = requestsToUse.where((r) {
      if (_filter == 'cash' && r.wants.toLowerCase() != 'cash') return false;
      if (_filter == 'digital' && r.wants.toLowerCase() != 'digital') return false;

      if (_searchQuery.isNotEmpty) {
        final cleanQ = _searchQuery.replaceAll(RegExp(r'[₹,\s]'), '');
        final matchName = r.userName.toLowerCase().contains(_searchQuery);
        final matchAmount = cleanQ.isNotEmpty && r.amount.toString().contains(cleanQ);
        final matchLocation = r.location.toLowerCase().contains(_searchQuery);
        if (!matchName && !matchAmount && !matchLocation) return false;
      }
      return true;
    }).toList();

    // Apply Sorting (user's own active request is prioritized at the top)
    filtered.sort((a, b) {
      final aIsOwn = currentUserId != null && a.userId == currentUserId;
      final bIsOwn = currentUserId != null && b.userId == currentUserId;
      if (aIsOwn && !bIsOwn) return -1;
      if (!aIsOwn && bIsOwn) return 1;

      if (_sortIndex == 0) {
        // Nearest: simulated or location comparison
        return a.location.compareTo(b.location);
      } else if (_sortIndex == 1) {
        // Newest: createdAt descending
        return b.createdAt.compareTo(a.createdAt);
      } else {
        // Amount: amount descending
        return b.amount.compareTo(a.amount);
      }
    });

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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Top Section (Header, Search, Filter Bar)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Header: Title, Live Count, '+' Button
                        _buildHeader(filtered.length, myActiveReq),
                        const SizedBox(height: 16),

                        // Search Bar
                        _buildSearchBar(),
                        const SizedBox(height: 12),

                        // Filter Chips & Sort Button Row
                        _buildFilterAndSortBar(
                          totalCount: totalCount,
                          cashCount: wantsCashCount,
                          digitalCount: wantsDigitalCount,
                        ),
                        const SizedBox(height: 14),
                      ],
                    ),
                  ),

                  // 2. Request Cards List or Empty State
                  Expanded(
                    child: filtered.isEmpty
                        ? _buildEmptyState(myActiveReq)
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(18, 2, 18, 108),
                            physics: const AlwaysScrollableScrollPhysics(
                              parent: BouncingScrollPhysics(),
                            ),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final req = filtered[index];
                              final isOwnRequest = currentUserId != null &&
                                  req.userId == currentUserId;
                              final isExactMatch = !isOwnRequest &&
                                  myActiveReq != null &&
                                  myActiveReq.status ==
                                      ExchangeStatus.searching &&
                                  myActiveReq.amount == req.amount &&
                                  myActiveReq.has.toLowerCase() ==
                                      req.wants.toLowerCase() &&
                                  myActiveReq.wants.toLowerCase() ==
                                      req.has.toLowerCase();

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _buildRequestCard(
                                  req: req,
                                  isOwnRequest: isOwnRequest,
                                  isExactMatch: isExactMatch,
                                  index: index,
                                  myActiveReq: myActiveReq,
                                ),
                              );
                            },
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

  // --- 1. Header (Title, Count, '+' Add Button) ---
  Widget _buildHeader(int count, ExchangeRequestModel? myActiveReq) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Public requests',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                  letterSpacing: -0.6,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  AnimatedBuilder(
                    animation: _pulseAnimation,
                    builder: (context, child) {
                      return Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppColors.jade,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.jade.withValues(alpha: 0.4),
                              blurRadius: 4 * _pulseAnimation.value,
                              spreadRadius: 2 * (_pulseAnimation.value - 1.0),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  Expanded(
                    child: Text(
                      count > 0
                          ? '$count ${count == 1 ? "open request" : "open requests"} near you'
                          : 'No active requests right now',
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.mute,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // '+' Add Button
        GestureDetector(
          onTap: () {
            if (myActiveReq != null &&
                myActiveReq.status == ExchangeStatus.searching) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'You already have an active request in progress. Tap your request card to view status.',
                  ),
                  backgroundColor: AppColors.ink,
                ),
              );
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      SearchingMatchScreen(initialRequest: myActiveReq),
                ),
              );
              return;
            }
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CreateRequestScreen()),
            );
          },
          child: Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: AppColors.jade,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0x280B8F63),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: const Center(
              child: Icon(
                Icons.add_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // --- Search Bar ---
  Widget _buildSearchBar() {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, size: 20, color: AppColors.mute),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocus,
              style: const TextStyle(
                fontSize: 15.5,
                color: AppColors.ink,
                fontWeight: FontWeight.w500,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: 'Search by name or amount',
                hintStyle: TextStyle(
                  color: AppColors.mute,
                  fontSize: 15,
                  fontWeight: FontWeight.w400,
                ),
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          if (_searchQuery.isNotEmpty)
            GestureDetector(
              onTap: () {
                _searchController.clear();
                setState(() => _searchQuery = '');
              },
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.close_rounded, size: 18, color: AppColors.mute),
              ),
            ),
        ],
      ),
    );
  }

  // --- Filter Chips & Sort Button Row ---
  Widget _buildFilterAndSortBar({
    required int totalCount,
    required int cashCount,
    required int digitalCount,
  }) {
    return Row(
      children: [
        // Scrolling chips
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                _buildFilterPill(
                  label: 'All',
                  count: totalCount,
                  type: 'all',
                ),
                const SizedBox(width: 8),
                _buildFilterPill(
                  label: 'Wants cash',
                  count: cashCount,
                  type: 'cash',
                ),
                const SizedBox(width: 8),
                _buildFilterPill(
                  label: 'Wants digital',
                  count: digitalCount,
                  type: 'digital',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),

        // Sort Button
        GestureDetector(
          onTap: _cycleSort,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            child: Text(
              '↕ ${_sortLabels[_sortIndex]}',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.jade,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFilterPill({
    required String label,
    required int count,
    required String type,
  }) {
    final isSelected = _filter == type;

    return GestureDetector(
      onTap: () => setState(() => _filter = type),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.jade : AppColors.card,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isSelected ? AppColors.jade : AppColors.line,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : AppColors.ink,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.85)
                    : AppColors.mute,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Request Card ---
  Widget _buildRequestCard({
    required ExchangeRequestModel req,
    required bool isOwnRequest,
    required bool isExactMatch,
    required int index,
    required ExchangeRequestModel? myActiveReq,
  }) {
    final isWantsCash = req.wants.toLowerCase() == 'cash';
    final palette = _avatarPalettes[index % _avatarPalettes.length];
    final currencyFormat = NumberFormat('#,##,###', 'en_IN');

    final initial = req.userName.isNotEmpty ? req.userName[0].toUpperCase() : '?';

    return GestureDetector(
      onTap: isOwnRequest
          ? () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SearchingMatchScreen(initialRequest: req),
                ),
              );
            }
          : null,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: (isExactMatch || isOwnRequest) ? AppColors.jade : AppColors.line,
            width: (isExactMatch || isOwnRequest) ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: (isExactMatch || isOwnRequest)
                  ? AppColors.jade.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.02),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Your Request or Exact Match Banner
            if (isOwnRequest) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.okBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle_rounded, size: 14, color: AppColors.jade),
                    SizedBox(width: 5),
                    Text(
                      'Your active request (Public)',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.jade,
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (isExactMatch && myActiveReq != null) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.okBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.check_rounded, size: 14, color: AppColors.jade),
                    const SizedBox(width: 4),
                    Text(
                      'Exact match for your ₹${myActiveReq.amount} request',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.jade,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Top Row: Avatar, Name, Location/Time, Amount
            Row(
              children: [
                // Avatar Circle
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: palette[0],
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      initial,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: palette[1],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Name & Location / Distance / Time
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              isOwnRequest ? '${req.userName} (You)' : req.userName,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                            decoration: BoxDecoration(
                              color: AppColors.cashBg,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.star_rounded, size: 12, color: AppColors.amber),
                                const SizedBox(width: 2),
                                Text(
                                  req.userRating.toStringAsFixed(1),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${req.location} • ${_formatTimeAgo(req.createdAt)}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.mute,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (req.userNoShowCount > 0) ...[
                        const SizedBox(height: 3),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(color: const Color(0xFFFECACA), width: 0.8),
                          ),
                          child: Text(
                            '⚠️ ${req.userNoShowCount} no-show${req.userNoShowCount > 1 ? 's' : ''}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: Color(0xFFDC2626),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                // Amount & Safety Menu
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '₹${currencyFormat.format(req.amount)}',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ),
                    if (!isOwnRequest) ...[
                      const SizedBox(width: 2),
                      PopupMenuButton<String>(
                        padding: EdgeInsets.zero,
                        iconSize: 18,
                        icon: const Icon(Icons.more_vert_rounded, color: AppColors.mute),
                        tooltip: 'Safety',
                        onSelected: (val) {
                          if (val == 'report') {
                            _showQuickReportDialog(req);
                          } else if (val == 'block') {
                            _showQuickBlockDialog(req);
                          }
                        },
                        itemBuilder: (ctx) => [
                          const PopupMenuItem(
                            value: 'report',
                            child: Row(
                              children: [
                                Icon(Icons.flag_outlined, size: 16, color: AppColors.statusCancelled),
                                SizedBox(width: 8),
                                Text('Report student', style: TextStyle(fontSize: 13)),
                              ],
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'block',
                            child: Row(
                              children: [
                                Icon(Icons.block_rounded, size: 16, color: AppColors.ink),
                                SizedBox(width: 8),
                                Text('Block student', style: TextStyle(fontSize: 13)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Bottom Row: Tag + Subtitle & Action Button
            Row(
              children: [
                // Tag + Direction Subtitle
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: isWantsCash ? AppColors.cashBg : AppColors.digitalBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          isWantsCash ? 'Wants cash' : 'Wants digital',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: isWantsCash ? AppColors.amber : AppColors.dig,
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        isOwnRequest
                            ? (isWantsCash
                                ? 'You have digital, asking for cash'
                                : 'You have cash, asking for digital')
                            : (isWantsCash
                                ? 'You give cash, get UPI'
                                : 'You give UPI, get cash'),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.mute,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                // Action Button: View status (if own) or Offer swap (if other peer)
                SizedBox(
                  height: 40,
                  child: isOwnRequest
                      ? ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    SearchingMatchScreen(initialRequest: req),
                              ),
                            );
                          },
                          icon: const Icon(Icons.radar_rounded, size: 16),
                          label: const Text(
                            'View status',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.jade,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 40),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            elevation: 0,
                          ),
                        )
                      : ElevatedButton(
                          onPressed: _isConnecting ? null : () => _handleConnect(req),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.ink,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 40),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            elevation: 0,
                          ),
                          child: const Text(
                            'Offer swap',
                            style: TextStyle(
                              fontSize: 14.5,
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

  // --- Empty State ---
  Widget _buildEmptyState(ExchangeRequestModel? myActiveReq) {
    final isQueryActive = _searchQuery.isNotEmpty;
    final isFilterActive = _filter != 'all';

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Illustrated circle
            Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                color: AppColors.card,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.line),
              ),
              child: const Center(
                child: Icon(
                  Icons.search_off_rounded,
                  size: 48,
                  color: AppColors.jade,
                ),
              ),
            ),
            const SizedBox(height: 18),

            const Text(
              'No requests match',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),

            Text(
              isQueryActive
                  ? 'Nothing found for “$_searchQuery”. Try another amount or name.'
                  : _filter == 'all'
                      ? 'No open exchange requests right now. Create your request to get matched!'
                      : 'Nobody is asking for ${_filter == 'cash' ? 'cash' : 'digital'} right now. Post yours and we will notify you when someone matches.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.mute,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),

            // Primary Post / View Active Request Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  if (myActiveReq != null &&
                      myActiveReq.status == ExchangeStatus.searching) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            SearchingMatchScreen(initialRequest: myActiveReq),
                      ),
                    );
                  } else {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const CreateRequestScreen()),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.jade,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  myActiveReq != null &&
                          myActiveReq.status == ExchangeStatus.searching
                      ? 'View your active request'
                      : 'Post a request',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),

            // Ghost Reset Button
            if (isQueryActive || isFilterActive) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: _resetSearchAndFilters,
                child: const Text(
                  'Clear search and filters',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.jade,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
