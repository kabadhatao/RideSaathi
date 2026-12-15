import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/ride_model.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/app_feedback.dart';
import '../widgets/accept_ride_request_sheet.dart';
import '../widgets/cancel_reason_sheet.dart';
import '../widgets/flippable_pass_card.dart';
import '../widgets/vehicle_type_badge.dart';
import '../widgets/verify_ride_pin_sheet.dart';

class YourRidesScreen extends StatefulWidget {
  const YourRidesScreen({super.key});

  @override
  State<YourRidesScreen> createState() => _YourRidesScreenState();
}

class _YourRidesScreenState extends State<YourRidesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your rides',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: AppColors.text,
                        ),
                  ),
                  Text(
                    'Passenger, driver & bike rider · cancel anytime',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.muted,
                        ),
                  ),
                  const SizedBox(height: 12),
                  TabBar(
                    controller: _tabs,
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    labelPadding: const EdgeInsets.only(right: 24),
                    indicatorColor: AppColors.lime,
                    indicatorWeight: 3,
                    labelColor: AppColors.text,
                    unselectedLabelColor: AppColors.muted,
                    dividerColor: Colors.transparent,
                    labelStyle: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                    tabs: const [
                      Tab(text: 'As passenger'),
                      Tab(text: 'As driver / Rider'),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: const [
                  _PassengerRides(),
                  _DriverRides(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PassengerRides extends StatelessWidget {
  const _PassengerRides();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final upcoming = state.passengerUpcoming;
    final past = state.passengerPast;
    final cancelled = state.passes
        .where((p) =>
            p.asPassenger && p.status == BookingStatus.cancelled)
        .toList();
    final requests = state.passengerRideRequests;

    if (upcoming.isEmpty &&
        past.isEmpty &&
        cancelled.isEmpty &&
        requests.isEmpty) {
      return const _EmptyState(
        title: 'No rides yet',
        subtitle: 'Book from Explore — your bookings & boarding passes land here.',
        icon: Icons.luggage_rounded,
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
      physics: const BouncingScrollPhysics(),
      children: [
        if (requests.isNotEmpty) ...[
          _SectionLabel('Your Ride Requests'),
          const SizedBox(height: 10),
          ...requests.map((r) => _RideRequestCard(request: r)),
          const SizedBox(height: 8),
        ],
        if (upcoming.isNotEmpty) ...[
          _SectionLabel('Upcoming'),
          const SizedBox(height: 10),
          ...upcoming.asMap().entries.map((e) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                children: [
                  FlippablePassCard(pass: e.value)
                      .animate(delay: (60 * e.key).ms)
                      .fadeIn()
                      .slideY(begin: 0.1),
                  const SizedBox(height: 10),
                  _BookingActions(pass: e.value),
                ],
              ),
            );
          }),
        ],
        if (past.isNotEmpty) ...[
          const SizedBox(height: 8),
          _SectionLabel('Past'),
          const SizedBox(height: 10),
          ...past.map((p) => _SimpleRideTile(pass: p)),
        ],
        if (cancelled.isNotEmpty) ...[
          const SizedBox(height: 16),
          _SectionLabel('Cancelled'),
          const SizedBox(height: 10),
          ...cancelled.map((p) => _SimpleRideTile(pass: p, muted: true)),
        ],
      ],
    );
  }
}

class _RideRequestCard extends StatelessWidget {
  const _RideRequestCard({required this.request});

  final RideRequest request;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('EEE, d MMM');
    final accepted = request.isAccepted;
    final badgeBg = accepted
        ? AppColors.success.withValues(alpha: 0.18)
        : AppColors.lime.withValues(alpha: 0.25);
    final badgeBorder = accepted
        ? AppColors.success.withValues(alpha: 0.55)
        : AppColors.lime.withValues(alpha: 0.6);
    final badgeText = accepted
        ? 'Accepted · Confirmed'
        : 'Active · Waiting for drivers';
    final badgeFg = accepted ? AppColors.success : AppColors.charcoal;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  '${request.fromCity} → ${request.toCity}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  border: Border.all(color: badgeBorder),
                ),
                child: Text(
                  badgeText,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: badgeFg,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${fmt.format(request.date)} · ${request.timeWindowLabel}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.muted,
                ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Chip(
                text:
                    '${request.seats} seat${request.seats == 1 ? '' : 's'}',
              ),
              _Chip(text: request.vehiclePrefLabel),
              if (request.maxBudget != null)
                _Chip(text: 'Max ₹${request.maxBudget}/seat'),
              if (request.note.isNotEmpty) _Chip(text: request.note),
              if (accepted && request.acceptedVehicleType != null)
                _Chip(text: request.acceptedVehicleTypeLabel),
              if (accepted && request.acceptedFare != null)
                _Chip(text: '₹${request.acceptedFare}/seat'),
              if (accepted && (request.acceptedVehicleName?.isNotEmpty ?? false))
                _Chip(text: request.acceptedVehicleName!),
            ],
          ),
          if (!accepted) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton(
                onPressed: () {
                  context.read<AppState>().cancelRideRequest(request.id);
                  showAppSnack(context, 'Ride request cancelled');
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFDC2626),
                  side: const BorderSide(color: Color(0xFFDC2626)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Cancel Request',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: const Color(0xFFDC2626),
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DriverRides extends StatefulWidget {
  const _DriverRides();

  @override
  State<_DriverRides> createState() => _DriverRidesState();
}

class _DriverRidesState extends State<_DriverRides> {
  String _vehicleFilter = 'all'; // all | car | bike

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final published = state.myPublishedRides;
    final openRequests = state.openPassengerRequests;
    final myIds = published.map((r) => r.id).toSet();
    final pending = state.passes
        .where((p) =>
            p.status == BookingStatus.pending && myIds.contains(p.ride.id))
        .toList();

    final filtered = published.where((ride) {
      final t = ride.vehicleType.trim().toLowerCase();
      return switch (_vehicleFilter) {
        'car' => t == 'car',
        'bike' => t == 'bike',
        _ => true,
      };
    }).toList();

    if (published.isEmpty && openRequests.isEmpty && pending.isEmpty) {
      return const _EmptyState(
        title: 'No published rides',
        subtitle: 'Tap Publish to offer seats and cut fuel costs.',
        icon: Icons.add_road_rounded,
      );
    }

    final showVehicleFilters = published.length > 1 ||
        published.any((r) => r.isBike) && published.any((r) => r.isCar);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
      physics: const BouncingScrollPhysics(),
      children: [
        if (openRequests.isNotEmpty) ...[
          _SectionLabel('Open Passenger Requests'),
          const SizedBox(height: 10),
          ...openRequests.map(
            (r) => _OpenPassengerRequestCard(request: r),
          ),
          const SizedBox(height: 16),
        ],
        if (pending.isNotEmpty) ...[
          _SectionLabel('Booking requests'),
          const SizedBox(height: 10),
          ...pending.map((p) => _PendingRequestCard(pass: p)),
          const SizedBox(height: 16),
        ],
        if (published.isNotEmpty || openRequests.isNotEmpty) ...[
          _SectionLabel('Published'),
          if (showVehicleFilters) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _DriverVehicleFilterChip(
                  label: 'All',
                  icon: Icons.apps_rounded,
                  selected: _vehicleFilter == 'all',
                  onTap: () => setState(() => _vehicleFilter = 'all'),
                ),
                _DriverVehicleFilterChip(
                  label: 'Car',
                  icon: Icons.directions_car_filled_rounded,
                  selected: _vehicleFilter == 'car',
                  onTap: () => setState(() => _vehicleFilter = 'car'),
                ),
                _DriverVehicleFilterChip(
                  label: 'Bike',
                  icon: Icons.two_wheeler_rounded,
                  selected: _vehicleFilter == 'bike',
                  onTap: () => setState(() => _vehicleFilter = 'bike'),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          if (published.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Accept a passenger request or tap Publish to offer seats.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            )
          else if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                _vehicleFilter == 'bike'
                    ? 'No bike rides published yet.'
                    : 'No car rides published yet.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            )
          else
            ...filtered.map((ride) => _PublishedRideCard(ride: ride)),
        ],
      ],
    );
  }
}

class _OpenPassengerRequestCard extends StatelessWidget {
  const _OpenPassengerRequestCard({required this.request});

  final RideRequest request;

  Future<void> _accept(BuildContext context) async {
    final ok = await showAcceptRideRequestSheet(context, request: request);
    if (!context.mounted || !ok) return;
    showAppSnack(
      context,
      'Ride request accepted! Added to your active rides.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('EEE, d MMM');
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${request.fromCity} → ${request.toCity}',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            '${fmt.format(request.date)} · ${request.timeWindowLabel}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.muted,
                ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Chip(
                text:
                    '${request.seats} seat${request.seats == 1 ? '' : 's'}',
              ),
              _Chip(text: request.vehiclePrefLabel),
              if (request.maxBudget != null)
                _Chip(text: 'Max ₹${request.maxBudget}/seat'),
              if (request.note.isNotEmpty) _Chip(text: request.note),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () => _accept(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.charcoal,
                foregroundColor: AppColors.lime,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                'Accept Request',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: AppColors.lime,
                    ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: TextButton(
              onPressed: () {
                context.read<AppState>().hideRideRequest(request.id);
                showAppSnack(context, 'Request hidden');
              },
              child: Text(
                'Decline / Hide',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DriverVehicleFilterChip extends StatelessWidget {
  const _DriverVehicleFilterChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.charcoal : AppColors.card,
      borderRadius: BorderRadius.circular(AppRadii.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            border: Border.all(
              color: selected
                  ? AppColors.lime
                  : AppColors.muted.withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 14,
                color: selected ? AppColors.lime : AppColors.text,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: selected ? AppColors.lime : AppColors.text,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BookingActions extends StatelessWidget {
  const _BookingActions({required this.pass});

  final BookedPass pass;

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (pass.status) {
      BookingStatus.confirmed => AppColors.success,
      BookingStatus.inProgress => AppColors.limeDeep,
      BookingStatus.pending => AppColors.warning,
      BookingStatus.cancelled => AppColors.muted,
    };
    final statusLabel = switch (pass.status) {
      BookingStatus.confirmed => 'Confirmed',
      BookingStatus.inProgress => 'PIN verified · On trip',
      BookingStatus.pending => 'Awaiting driver',
      BookingStatus.cancelled =>
        pass.cancellationReason ?? 'Cancelled',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (pass.status == BookingStatus.confirmed ||
            pass.status == BookingStatus.inProgress) ...[
          _ActiveRidePanel(pass: pass),
          const SizedBox(height: 10),
        ],
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                statusLabel,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ),
            const Spacer(),
            if (pass.status != BookingStatus.cancelled)
              TextButton(
                onPressed: () async {
                  if (!context.mounted) return;
                  final hours = pass.ride.departureTime
                      .difference(DateTime.now())
                      .inHours;
                  final refund = hours > 24
                      ? 'Full refund (excl. service fee)'
                      : hours > 1
                          ? 'Partial refund'
                          : 'No refund · late cancel';
                  final reason = await showCancelReasonSheet(
                    context: context,
                    title: 'Cancel your booking?',
                    subtitle:
                        'Tell the driver why you’re cancelling. Refund: $refund.',
                    reasons: const [
                      'Plans changed',
                      'Found another ride',
                      'Driver delay / no-show risk',
                      'Price / seat issue',
                      'Personal emergency',
                      'Other',
                    ],
                  );
                  if (reason == null ||
                      reason.trim().isEmpty ||
                      !context.mounted) {
                    return;
                  }
                  context.read<AppState>().cancelBooking(
                        pass.bookingId,
                        reason: reason,
                      );
                  if (!context.mounted) return;
                  showAppSnack(context, 'Cancelled · $refund');
                },
                child: Text(
                  'Cancel ride',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Colors.redAccent,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _ActiveRidePanel extends StatelessWidget {
  const _ActiveRidePanel({required this.pass});

  final BookedPass pass;

  void _shareTrip(BuildContext context) {
    final link =
        'RideSaathi live trip · ${pass.ride.fromCity} → ${pass.ride.toCity} · OTP ${pass.rideStartOtp} · https://ridesaathi.app/t/${pass.bookingId}';
    Clipboard.setData(ClipboardData(text: link));
    if (!context.mounted) return;
    showAppSnack(context, 'Live trip link copied');
  }

  void _sos(BuildContext context) {
    showAppSheet(
      context: context,
      title: 'SOS Emergency',
      body:
          'Alert trusted contacts and share your live trip with local emergency services (demo). Only use in a real emergency.',
      primaryLabel: 'Send SOS',
      secondaryLabel: 'Cancel',
      onPrimary: () {
        if (!context.mounted) return;
        showAppSnack(context, 'SOS sent · help is on the way (demo)');
      },
    );
  }

  void _maskedCall(BuildContext context) {
    showAppSheet(
      context: context,
      title: 'Masked Call',
      body:
          'Connecting via RideSaathi privacy proxy… Your real number stays hidden. Demo number: +91 22XXXX${pass.rideStartOtp}',
      primaryLabel: 'Call now',
      secondaryLabel: 'Cancel',
      onPrimary: () {
        if (!context.mounted) return;
        showAppSnack(context, 'Masked call started (demo)');
      },
    );
  }

  void _openQuickChat(BuildContext context) {
    final state = context.read<AppState>();
    final thread = state.ensureThreadForPass(pass);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final bottom = MediaQuery.paddingOf(ctx).bottom;
        const presets = [
          "I'm at pickup",
          '5 mins late',
          'Call me',
        ];
        return Container(
          margin: const EdgeInsets.all(12),
          padding: EdgeInsets.fromLTRB(20, 18, 20, 16 + bottom),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadii.xxl),
            boxShadow: AppShadows.lift,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.softGray,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Quick Chat · ${pass.ride.driverName}',
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                '${pass.ride.fromCity} → ${pass.ride.toCity}',
                style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                      color: AppColors.muted,
                    ),
              ),
              const SizedBox(height: 16),
              ...presets.map(
                (msg) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () {
                        state.sendMessage(thread.id, msg);
                        Navigator.of(ctx).pop();
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (!context.mounted) return;
                          showAppSnack(context, 'Sent: $msg');
                        });
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.charcoal,
                        side: BorderSide(color: AppColors.softGray),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(msg),
                      ),
                    ),
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!context.mounted) return;
                    context.read<AppState>().setShellIndex(3);
                  });
                },
                child: const Text('Open full Inbox chat'),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.charcoal,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Active ride',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Colors.white70,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Driver · ${pass.ride.driverName}',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Vehicle · ${pass.ride.carModel} · ${pass.ride.plateNumber}',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: Colors.white70,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  pass.status == BookingStatus.inProgress
                      ? 'On trip · your seats ${pass.seatsBooked} · '
                          '${pass.ride.seatsAvailable}/${pass.ride.seatsTotal} left'
                      : 'Confirmed · your seats ${pass.seatsBooked} · '
                          '${pass.ride.seatsAvailable}/${pass.ride.seatsTotal} left',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppColors.lime,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                pass.status == BookingStatus.inProgress
                    ? 'PIN verified'
                    : 'Ride Start OTP · share with driver',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.white70,
                    ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: pass.status == BookingStatus.inProgress
                      ? Colors.white24
                      : AppColors.lime,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  pass.status == BookingStatus.inProgress
                      ? 'STARTED'
                      : pass.rideStartOtp,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing:
                            pass.status == BookingStatus.inProgress ? 1 : 4,
                        color: pass.status == BookingStatus.inProgress
                            ? Colors.white
                            : AppColors.charcoal,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Live ETA & route progress',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Colors.white70,
                ),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: 0.38,
              minHeight: 8,
              backgroundColor: Colors.white24,
              color: AppColors.lime,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'ETA ${pass.ride.durationLabel} · 38% to ${pass.ride.toCity}',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.lime,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ActiveAction(
                  icon: Icons.sos_rounded,
                  label: 'SOS',
                  danger: true,
                  onTap: () => _sos(context),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _ActiveAction(
                  icon: Icons.share_location_rounded,
                  label: 'Share',
                  onTap: () => _shareTrip(context),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _ActiveAction(
                  icon: Icons.phone_in_talk_rounded,
                  label: 'Masked',
                  onTap: () => _maskedCall(context),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _ActiveAction(
                  icon: Icons.chat_bubble_outline_rounded,
                  label: 'Chat',
                  onTap: () => _openQuickChat(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActiveAction extends StatelessWidget {
  const _ActiveAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: danger ? const Color(0xFF7F1D1D) : Colors.white12,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            children: [
              Icon(
                icon,
                size: 18,
                color: danger ? const Color(0xFFFECACA) : AppColors.lime,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PendingRequestCard extends StatelessWidget {
  const _PendingRequestCard({required this.pass});

  final BookedPass pass;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${pass.seatsBooked} seat request · ₹${pass.totalInr}',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          Text(
            '${pass.ride.fromCity} → ${pass.ride.toCity}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.muted,
                ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () =>
                      context.read<AppState>().cancelBooking(pass.bookingId),
                  child: const Text('Decline'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () =>
                      context.read<AppState>().approveBooking(pass.bookingId),
                  child: const Text('Approve'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PublishedRideCard extends StatelessWidget {
  const _PublishedRideCard({required this.ride});

  final RideModel ride;

  Future<void> _confirmCancel(BuildContext context) async {
    final state = context.read<AppState>();
    final booked = state.activeBookingsForRide(ride.id);
    final reason = await showCancelReasonSheet(
      context: context,
      title: 'Cancel published ride?',
      subtitle: booked > 0
          ? 'Reason is required. Booked passengers will see it on their pass.'
          : 'Reason is required before this ride is removed from Explore.',
      bookedCount: booked,
    );
    if (reason == null || reason.trim().isEmpty || !context.mounted) return;
    state.cancelPublishedRide(ride.id, reason: reason);
    if (!context.mounted) return;
    showAppSnack(
      context,
      booked > 0
          ? 'Ride cancelled · $booked passenger${booked == 1 ? '' : 's'} notified'
          : 'Ride cancelled · reason saved',
    );
  }

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('EEE, d MMM · h:mm a');
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${ride.fromCity} → ${ride.toCity}',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            fmt.format(ride.departureTime),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.muted,
                ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    VehicleTypeBadge(ride: ride),
                    _Chip(text: '₹${ride.priceInr}/seat'),
                    _Chip(
                      text: '${ride.seatsAvailable}/${ride.seatsTotal} left',
                    ),
                    _Chip(
                      text: ride.instantBook ? 'Instant' : 'Manual approve',
                    ),
                    Builder(
                      builder: (context) {
                        final booked = context
                            .watch<AppState>()
                            .activeBookingsForRide(ride.id);
                        if (booked <= 0) return const SizedBox.shrink();
                        return _Chip(text: '$booked booked');
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () => _confirmCancel(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFDC2626),
                  side: const BorderSide(color: Color(0xFFDC2626)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Cancel Ride',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: const Color(0xFFDC2626),
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
            ],
          ),
          Builder(
            builder: (context) {
              final passengers =
                  context.watch<AppState>().activePassesForRide(ride.id);
              if (passengers.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Passengers',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 6),
                    for (final p in passengers)
                      _DriverPassengerRow(pass: p),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DriverPassengerRow extends StatelessWidget {
  const _DriverPassengerRow({required this.pass});

  final BookedPass pass;

  Future<void> _verifyPin(BuildContext context) async {
    if (pass.status == BookingStatus.inProgress) {
      showAppSnack(context, 'Already verified · ride in progress');
      return;
    }
    if (pass.status != BookingStatus.confirmed) {
      showAppSnack(context, 'Booking must be confirmed first');
      return;
    }
    final pin = await showVerifyRidePinSheet(
      context: context,
      passengerName: pass.passengerName,
      seats: pass.seatsBooked,
    );
    if (pin == null || !context.mounted) return;
    final err = context.read<AppState>().verifyRideStartPin(
          bookingId: pass.bookingId,
          pin: pin,
        );
    if (!context.mounted) return;
    if (err != null) {
      showAppSnack(context, err);
      return;
    }
    showAppSnack(
      context,
      'PIN verified · ${pass.passengerName} boarded',
    );
  }

  @override
  Widget build(BuildContext context) {
    final verified = pass.status == BookingStatus.inProgress;
    final statusText = switch (pass.status) {
      BookingStatus.inProgress => 'On trip',
      BookingStatus.confirmed => 'Confirmed · awaiting PIN',
      BookingStatus.pending => 'Pending',
      BookingStatus.cancelled => 'Cancelled',
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: AppColors.lime.withValues(alpha: 0.35),
            child: Text(
              pass.passengerName.isNotEmpty
                  ? pass.passengerName[0].toUpperCase()
                  : 'P',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 12,
                color: AppColors.charcoal,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${pass.passengerName} · ${pass.seatsBooked} seat'
                  '${pass.seatsBooked == 1 ? '' : 's'}',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                Text(
                  statusText,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: verified ? AppColors.success : AppColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (verified)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Verified',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.w800,
                    ),
              ),
            )
          else if (pass.status == BookingStatus.confirmed)
            ElevatedButton(
              onPressed: () => _verifyPin(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.charcoal,
                foregroundColor: AppColors.lime,
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Verify PIN',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.lime,
                      fontWeight: FontWeight.w900,
                    ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SimpleRideTile extends StatelessWidget {
  const _SimpleRideTile({required this.pass, this.muted = false});

  final BookedPass pass;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('d MMM');
    return Opacity(
      opacity: muted ? 0.55 : 1,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${pass.ride.fromCity} → ${pass.ride.toCity}',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  Text(
                    '${fmt.format(pass.ride.departureTime)} · ₹${pass.totalInr}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.muted,
                        ),
                  ),
                ],
              ),
            ),
            Text(
              pass.cancellationReason ??
                  (pass.status == BookingStatus.cancelled
                      ? 'Cancelled'
                      : pass.status.name),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.muted,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w900,
          ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(24),
                boxShadow: AppShadows.soft,
              ),
              child: Icon(icon, size: 36, color: AppColors.text),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.muted,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
