import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/ride_model.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/app_feedback.dart';
import '../widgets/flippable_pass_card.dart';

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
                        ),
                  ),
                  Text(
                    'Passenger & driver · cancel anytime',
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
                    labelColor: AppColors.charcoal,
                    unselectedLabelColor: AppColors.muted,
                    dividerColor: Colors.transparent,
                    labelStyle: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                    tabs: const [
                      Tab(text: 'As passenger'),
                      Tab(text: 'As driver'),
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

    if (upcoming.isEmpty && past.isEmpty && cancelled.isEmpty) {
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

class _DriverRides extends StatelessWidget {
  const _DriverRides();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final published = state.myPublishedRides;
    final myIds = published.map((r) => r.id).toSet();
    final pending = state.passes
        .where((p) =>
            p.status == BookingStatus.pending && myIds.contains(p.ride.id))
        .toList();

    if (published.isEmpty) {
      return const _EmptyState(
        title: 'No published rides',
        subtitle: 'Tap Publish to offer seats and cut fuel costs.',
        icon: Icons.add_road_rounded,
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
      physics: const BouncingScrollPhysics(),
      children: [
        if (pending.isNotEmpty) ...[
          _SectionLabel('Booking requests'),
          const SizedBox(height: 10),
          ...pending.map((p) => _PendingRequestCard(pass: p)),
          const SizedBox(height: 16),
        ],
        _SectionLabel('Published'),
        const SizedBox(height: 10),
        ...published.map((ride) => _PublishedRideCard(ride: ride)),
      ],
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
      BookingStatus.pending => AppColors.warning,
      BookingStatus.cancelled => AppColors.muted,
    };
    final statusLabel = switch (pass.status) {
      BookingStatus.confirmed => 'Confirmed',
      BookingStatus.pending => 'Awaiting driver',
      BookingStatus.cancelled => 'Cancelled',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (pass.status == BookingStatus.confirmed) ...[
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
                onPressed: () {
                  if (!context.mounted) return;
                  final hours = pass.ride.departureTime
                      .difference(DateTime.now())
                      .inHours;
                  final refund = hours > 24
                      ? 'Full refund (excl. service fee)'
                      : hours > 1
                          ? 'Partial refund'
                          : 'No refund · late cancel';
                  context.read<AppState>().cancelBooking(pass.bookingId);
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
                        side: const BorderSide(color: AppColors.softGray),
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
          Row(
            children: [
              Text(
                'Ride Start OTP',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.white70,
                    ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.lime,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  pass.rideStartOtp,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 4,
                        color: AppColors.charcoal,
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
          Wrap(
            spacing: 8,
            children: [
              _Chip(text: '₹${ride.priceInr}/seat'),
              _Chip(text: '${ride.seatsAvailable}/${ride.seatsTotal} left'),
              _Chip(
                text: ride.instantBook ? 'Instant' : 'Manual approve',
              ),
            ],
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
              pass.status.name,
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
              child: Icon(icon, size: 36, color: AppColors.charcoal),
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
