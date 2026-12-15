import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/mock_rides.dart';
import '../services/location_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/app_feedback.dart';
import '../voice/ridesaathi_voice_handler.dart';
import '../voice_sdk/voice_sdk.dart';
import '../widgets/location_autocomplete_field.dart';
import '../widgets/ride_request_sheet.dart';
import '../widgets/tilt_3d_card.dart';
import 'results_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final _fromController = TextEditingController();
  final _toController = TextEditingController();
  final _scrollController = ScrollController();
  final _fromFocusNode = FocusNode();
  final _searchSectionKey = GlobalKey();
  late final AnimationController _instantController;
  DateTime _date = DateTime.now();
  int _passengers = 1;
  double _parallax = 0;
  /// 0 = Find Ride, 1 = Offer Ride
  int _mode = 0;
  bool _recurringCommute = false;
  int _seenVoiceSearchTicket = 0;
  AppState? _voiceListenState;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _instantController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = context.read<AppState>();
    if (!identical(_voiceListenState, state)) {
      _voiceListenState?.removeListener(_onVoiceSearchTicket);
      _voiceListenState = state;
      _seenVoiceSearchTicket = state.voiceSearchTicket;
      _voiceListenState!.addListener(_onVoiceSearchTicket);
    }
  }

  void _onVoiceSearchTicket() {
    final state = _voiceListenState;
    if (state == null || !mounted) return;
    if (state.voiceSearchTicket == _seenVoiceSearchTicket) return;
    _seenVoiceSearchTicket = state.voiceSearchTicket;
    _applyVoiceSearch(state);
  }

  Future<void> _applyVoiceSearch(AppState state) async {
    setState(() => _mode = 0);
    final dest = state.voiceDestination;
    var origin = state.voiceOrigin;
    if ((origin == null || origin.isEmpty) &&
        (_fromController.text.trim().isEmpty)) {
      try {
        origin = await LocationService.detectCurrentLocationLabel();
      } catch (_) {
        origin = state.homeCity;
      }
    }
    if (!mounted) return;
    if (origin != null && origin.trim().isNotEmpty) {
      _fromController.text = origin.trim();
    }
    if (dest != null && dest.trim().isNotEmpty) {
      _toController.text = dest.trim();
    }
    if (state.voiceInstant) {
      await _onInstantSelected();
    }
    if (!mounted) return;
    if (_toController.text.trim().isNotEmpty) {
      _search(
        from: _fromController.text.trim(),
        to: _toController.text.trim(),
      );
    }
  }

  void _onScroll() {
    if (!mounted) return;
    setState(() => _parallax = _scrollController.offset);
  }

  @override
  void dispose() {
    _voiceListenState?.removeListener(_onVoiceSearchTicket);
    _scrollController.removeListener(_onScroll);
    _instantController.dispose();
    _fromController.dispose();
    _toController.dispose();
    _fromFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _onInstantSelected() async {
    if (_mode == 1) {
      setState(() => _mode = 0);
    }
    final target = _searchSectionKey.currentContext;
    if (target != null) {
      await Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        alignment: 0.12,
      );
    } else if (_scrollController.hasClients) {
      await _scrollController.animateTo(
        (_scrollController.offset + 160).clamp(
          0.0,
          _scrollController.position.maxScrollExtent,
        ),
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
    if (!mounted) return;
    // Let the scroll settle, then open keyboard + suggestions.
    await Future<void>.delayed(const Duration(milliseconds: 40));
    if (!mounted) return;
    _fromFocusNode.requestFocus();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 0)),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (!mounted || picked == null) return;
    setState(() => _date = picked);
  }

  void _search({String? from, String? to}) {
    if (_mode == 1) {
      context.read<AppState>().setShellIndex(1);
      return;
    }
    final f = (from ?? _fromController.text).trim();
    final t = (to ?? _toController.text).trim();
    final state = context.read<AppState>();
    // Normalize date to calendar day so time-of-day never skews search.
    final searchDay = DateTime(_date.year, _date.month, _date.day);
    state.setSearch(
      from: f.isEmpty ? null : f,
      to: t.isEmpty ? null : t,
      date: searchDay,
      passengers: _passengers,
    );

    if (state.autoMatchEnabled) {
      final pass = state.autoMatchBestRide(
        from: f.isEmpty ? null : f,
        to: t.isEmpty ? null : t,
        date: searchDay,
        passengers: _passengers,
      );
      if (!mounted) return;
      if (pass != null) {
        showAppSnack(
          context,
          'Auto-Match · ${pass.ride.fromCity} → ${pass.ride.toCity} · OTP ${pass.rideStartOtp}',
        );
        state.setShellIndex(2);
        return;
      }
      showAppSnack(context, 'No instant match yet — showing all rides.');
    }

    if (!mounted) return;
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => ResultsScreen(
          initialFrom: f.isEmpty ? null : f,
          initialTo: t.isEmpty ? null : t,
          initialDate: searchDay,
          passengers: _passengers,
          recurringHint: _recurringCommute,
          initialVehicleFilter: state.vehicleFilter,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.04, 0.02),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              )),
              child: child,
            ),
          );
        },
      ),
    );
  }

  void _applyCommute({required bool toOffice}) {
    final state = context.read<AppState>();
    if (toOffice) {
      _fromController.text = state.homeCity;
      _toController.text = state.officeCity;
    } else {
      _fromController.text = state.officeCity;
      _toController.text = state.homeCity;
    }
    setState(() {});
  }

  void _swapCities() {
    final temp = _fromController.text;
    _fromController.text = _toController.text;
    _toController.text = temp;
    setState(() {});
  }

  Future<void> _postRideRequest() async {
    final state = context.read<AppState>();
    await showRideRequestSheet(
      context: context,
      initialFrom: _fromController.text.trim(),
      initialTo: _toController.text.trim(),
      initialDate: _date,
      initialSeats: _passengers,
      initialVehiclePref: state.vehicleFilter == 'instant'
          ? 'all'
          : state.vehicleFilter,
    );
  }

  void _onVoiceCommand(VoiceCommand cmd) {
    RideSaathiVoiceHandler.handle(context, cmd);
  }

  @override
  Widget build(BuildContext context) {
    final heroOffset = (_parallax * 0.28).clamp(0.0, 64.0);
    final heroScale = (1 - (_parallax / 900)).clamp(0.94, 1.0);
    final navClearance = 96.0 + MediaQuery.paddingOf(context).bottom;
    final floatingVoice =
        context.select<AppState, bool>((s) => s.floatingVoiceEnabled);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.backgroundWarm,
              AppColors.background,
              AppColors.scaffoldGlow,
            ],
            stops: const [0.0, 0.35, 1.0],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: CustomScrollView(
            controller: _scrollController,
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Header(
                        showVoiceMic: !floatingVoice,
                        onVoiceCommand: _onVoiceCommand,
                      )
                          .animate()
                          .fadeIn(duration: 420.ms)
                          .slideY(begin: -0.12, curve: Curves.easeOutCubic),
                      const _AdminBroadcastBanner(),
                      const SizedBox(height: AppSpacing.md),
                      Transform.translate(
                        offset: Offset(0, -heroOffset * 0.2),
                        child: Transform.scale(
                          scale: heroScale,
                          alignment: Alignment.topCenter,
                          child: _ModeSwitch(
                            mode: _mode,
                            onChanged: (m) {
                              setState(() => _mode = m);
                              if (m == 1) {
                                context.read<AppState>().setShellIndex(1);
                              }
                            },
                          ),
                        ),
                      )
                          .animate()
                          .fadeIn(delay: 40.ms, duration: 360.ms)
                          .slideY(begin: 0.05, curve: Curves.easeOutCubic),
                      const SizedBox(height: AppSpacing.sm),
                      _VehicleTypeToggle(
                        value: context.watch<AppState>().vehicleFilter,
                        instantController: _instantController,
                        onChanged: (v) {
                          context.read<AppState>().setVehicleFilter(v);
                          if (v == 'bike' && _passengers > 1) {
                            setState(() => _passengers = 1);
                          } else {
                            setState(() {});
                          }
                          if (v == 'instant') {
                            _onInstantSelected();
                          }
                        },
                      )
                          .animate()
                          .fadeIn(delay: 70.ms, duration: 360.ms)
                          .slideY(begin: 0.04, curve: Curves.easeOutCubic),
                      const SizedBox(height: AppSpacing.sm),
                      _TripModeToggle(
                        value: context.watch<AppState>().tripMode,
                        onChanged: (m) =>
                            context.read<AppState>().setTripMode(m),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _CommunityPoolsRow(
                        selected: context.watch<AppState>().communityFilter,
                        onSelect: (id) =>
                            context.read<AppState>().setCommunityFilter(id),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _CommuteShortcuts(
                        homeLabel: context.watch<AppState>().homeLabel,
                        officeLabel: context.watch<AppState>().officeLabel,
                        recurring: _recurringCommute,
                        onHomeToOffice: () => _applyCommute(toOffice: true),
                        onOfficeToHome: () => _applyCommute(toOffice: false),
                        onRecurringChanged: (v) =>
                            setState(() => _recurringCommute = v),
                      )
                          .animate()
                          .fadeIn(delay: 90.ms, duration: 360.ms),
                      const SizedBox(height: AppSpacing.sm),
                      KeyedSubtree(
                        key: _searchSectionKey,
                        child: _SearchPill(
                          fromController: _fromController,
                          toController: _toController,
                          fromFocusNode: _fromFocusNode,
                          date: _date,
                          passengers: _passengers,
                          maxPassengers:
                              context.watch<AppState>().vehicleFilter == 'bike'
                                  ? 1
                                  : 6,
                          searchLabel:
                              _mode == 1 ? 'Offer a ride' : 'Find rides',
                          onSwap: _swapCities,
                          onPickDate: _pickDate,
                          onPassengersChanged: (v) =>
                              setState(() => _passengers = v),
                          onSearch: () => _search(),
                          showVoiceMic: !floatingVoice,
                          onVoiceCommand: _onVoiceCommand,
                        ),
                      )
                          .animate()
                          .fadeIn(delay: 120.ms, duration: 400.ms)
                          .scale(
                            begin: const Offset(0.97, 0.97),
                            curve: Curves.easeOutCubic,
                          ),
                      const SizedBox(height: AppSpacing.sm),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _postRideRequest,
                          icon: const Icon(Icons.campaign_rounded),
                          label: const Text('Post a Ride Request'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.charcoal,
                            side: BorderSide(color: AppColors.softGray),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                      // Keep Post Request fully above the floating glass nav.
                      SizedBox(height: navClearance),
                      _SectionTitle(
                        title: 'Popular routes',
                        subtitle: 'Hot corridors across India',
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 52,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    itemCount: popularRoutes.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final route = popularRoutes[index];
                      return _RouteChip(
                        emoji: route.emoji,
                        label: route.label,
                        onTap: () {
                          _fromController.text = route.from;
                          _toController.text = route.to;
                          _search(from: route.from, to: route.to);
                        },
                      )
                          .animate(delay: (50 * index).ms)
                          .fadeIn(duration: 360.ms)
                          .slideX(begin: 0.12, curve: Curves.easeOutCubic);
                    },
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xl,
                    AppSpacing.lg,
                    navClearance,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SectionTitle(
                        title: 'Why RideSaathi',
                        subtitle: 'Trust-first carpooling for Gen-Z India',
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      const _TrustBento(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.muted,
                fontWeight: FontWeight.w500,
              ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.showVoiceMic,
    required this.onVoiceCommand,
  });

  final bool showVoiceMic;
  final ValueChanged<VoiceCommand> onVoiceCommand;

  @override
  Widget build(BuildContext context) {
    final alertCount = context.watch<AppState>().alerts.length;

    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.charcoal,
            borderRadius: BorderRadius.circular(14),
            boxShadow: AppShadows.soft,
          ),
          alignment: Alignment.center,
          child: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: AppColors.lime,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'RideSaathi',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.8,
                      height: 1.1,
                    ),
              ),
              Text(
                'Share the ride. Keep the vibe.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ],
          ),
        ),
        if (showVoiceMic) ...[
          AiVoiceMicButton(
            size: 42,
            showTranscriptChip: false,
            onCommandParsed: onVoiceCommand,
          ),
          const SizedBox(width: 8),
        ],
        Material(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          elevation: 0,
          shadowColor: Colors.transparent,
          child: InkWell(
            onTap: () {
              showAppSheet(
                context: context,
                title: 'Notifications',
                body: alertCount == 0
                    ? 'No new alerts. Create a ride alert from search when a route has no seats yet.'
                    : 'You have $alertCount ride alert(s) watching for new seats.',
                primaryLabel: alertCount == 0 ? 'Got it' : 'View alerts',
                onPrimary: () {
                  if (alertCount > 0) {
                    context.read<AppState>().setShellIndex(4);
                  }
                },
                secondaryLabel: 'Publish a ride',
                onSecondary: () => context.read<AppState>().setShellIndex(1),
              );
            },
            borderRadius: BorderRadius.circular(16),
            child: Ink(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.hairline),
                boxShadow: AppShadows.soft,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Icon(
                    Icons.notifications_none_rounded,
                    color: AppColors.charcoal,
                    size: 22,
                  ),
                  if (alertCount > 0)
                    Positioned(
                      right: 10,
                      top: 10,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.limeDeep,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.mode, required this.onChanged});

  final int mode;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: AppColors.hairline),
        boxShadow: AppShadows.soft,
      ),
      child: Row(
        children: [
          _modeSeg(
            context,
            label: 'Find Ride',
            icon: Icons.search_rounded,
            selected: mode == 0,
            onTap: () => onChanged(0),
          ),
          _modeSeg(
            context,
            label: 'Offer Ride',
            icon: Icons.add_road_rounded,
            selected: mode == 1,
            onTap: () => onChanged(1),
          ),
        ],
      ),
    );
  }

  Widget _modeSeg(
    BuildContext context, {
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.charcoal : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadii.pill),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17,
                color: selected ? AppColors.lime : AppColors.muted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: selected ? AppColors.lime : AppColors.muted,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CommuteShortcuts extends StatelessWidget {
  const _CommuteShortcuts({
    required this.homeLabel,
    required this.officeLabel,
    required this.recurring,
    required this.onHomeToOffice,
    required this.onOfficeToHome,
    required this.onRecurringChanged,
  });

  final String homeLabel;
  final String officeLabel;
  final bool recurring;
  final VoidCallback onHomeToOffice;
  final VoidCallback onOfficeToHome;
  final ValueChanged<bool> onRecurringChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _CommuteChip(
                icon: Icons.home_rounded,
                label: 'Home → Office',
                subtitle: homeLabel,
                onTap: onHomeToOffice,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _CommuteChip(
                icon: Icons.apartment_rounded,
                label: 'Office → Home',
                subtitle: officeLabel,
                onTap: onOfficeToHome,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Material(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          child: SwitchListTile.adaptive(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
            dense: true,
            title: Text(
              'Recurring (Mon–Fri)',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            subtitle: Text(
              'Daily commute schedule',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.muted,
                  ),
            ),
            value: recurring,
            activeThumbColor: AppColors.charcoal,
            activeTrackColor: AppColors.lime,
            onChanged: onRecurringChanged,
          ),
        ),
      ],
    );
  }
}

class _CommuteChip extends StatelessWidget {
  const _CommuteChip({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.hairline),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.lime.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: AppColors.text),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppColors.muted,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TripModeToggle extends StatelessWidget {
  const _TripModeToggle({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SegTile(
            label: 'Daily Commute',
            icon: Icons.work_outline_rounded,
            selected: value == 'commute',
            onTap: () => onChanged('commute'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SegTile(
            label: 'One-Time',
            icon: Icons.trip_origin_rounded,
            selected: value == 'onetime',
            onTap: () => onChanged('onetime'),
          ),
        ),
      ],
    );
  }
}

class _SegTile extends StatelessWidget {
  const _SegTile({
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
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.charcoal : AppColors.hairline,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? AppColors.lime : AppColors.muted,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: selected ? AppColors.lime : AppColors.muted,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CommunityPoolsRow extends StatelessWidget {
  const _CommunityPoolsRow({
    required this.selected,
    required this.onSelect,
  });

  final String? selected;
  final ValueChanged<String> onSelect;

  IconData _icon(String key) => switch (key) {
        'school' => Icons.school_rounded,
        'favorite' => Icons.favorite_rounded,
        'park' => Icons.park_rounded,
        _ => Icons.business_rounded,
      };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Community Pools',
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 42,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: context.watch<AppState>().communityPools.length,
            separatorBuilder: (context, index) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final pool = context.read<AppState>().communityPools[i];
              final isOn = selected == pool.id;
              return Material(
                color: isOn ? AppColors.lime : AppColors.card,
                borderRadius: BorderRadius.circular(AppRadii.pill),
                child: InkWell(
                  onTap: () => onSelect(pool.id),
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      border: Border.all(
                        color: isOn ? AppColors.lime : AppColors.softGray,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(_icon(pool.iconKey), size: 16),
                        const SizedBox(width: 6),
                        Text(
                          pool.label,
                          style:
                              Theme.of(context).textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _VehicleTypeToggle extends StatelessWidget {
  const _VehicleTypeToggle({
    required this.value,
    required this.onChanged,
    required this.instantController,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final AnimationController instantController;

  static const _options = [
    ('all', 'All', Icons.apps_rounded),
    ('car', 'Car', Icons.directions_car_filled_rounded),
    ('bike', 'Bike', Icons.two_wheeler_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: AppColors.hairline),
        boxShadow: AppShadows.soft,
      ),
      child: Row(
        children: [
          ..._options.map((opt) {
            final selected = value == opt.$1;
            return Expanded(
              child: GestureDetector(
                onTap: () => onChanged(opt.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.charcoal : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        opt.$3,
                        size: 15,
                        color: selected ? AppColors.lime : AppColors.muted,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        opt.$2,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color:
                                  selected ? AppColors.lime : AppColors.muted,
                              fontSize: 11,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          Expanded(
            child: _InstantTab(
              selected: value == 'instant',
              controller: instantController,
              onTap: () => onChanged('instant'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Instant tab — same flat pill as All/Car/Bike; only the bolt icon animates.
class _InstantTab extends StatelessWidget {
  const _InstantTab({
    required this.selected,
    required this.controller,
    required this.onTap,
  });

  final bool selected;
  final AnimationController controller;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textColor = selected ? AppColors.lime : AppColors.muted;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.charcoal : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: controller,
              builder: (context, child) {
                final t =
                    Curves.easeInOutSine.transform(controller.value);
                final scale = 0.85 + (0.43 * t); // 0.85 → 1.28
                final color = selected
                    ? Color.lerp(
                        const Color(0xFFC6F432),
                        Colors.white,
                        t,
                      )!
                    : Color.lerp(
                        const Color(0xFF475569),
                        const Color(0xFF84CC16),
                        t,
                      )!;
                return Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.002)
                    ..rotateY((t - 0.5) * 0.9)
                    ..scaleByDouble(scale, scale, 1, 1),
                  child: Transform.translate(
                    offset: Offset(0, -3.5 * t),
                    child: Icon(
                      Icons.bolt_rounded,
                      size: 15,
                      color: color,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 2),
            Text(
              'Instant',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: textColor,
                    fontSize: 11,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchPill extends StatelessWidget {
  const _SearchPill({
    required this.fromController,
    required this.toController,
    this.fromFocusNode,
    required this.date,
    required this.passengers,
    this.maxPassengers = 6,
    this.searchLabel = 'Find rides',
    required this.onSwap,
    required this.onPickDate,
    required this.onPassengersChanged,
    required this.onSearch,
    this.showVoiceMic = true,
    this.onVoiceCommand,
  });

  final TextEditingController fromController;
  final TextEditingController toController;
  final FocusNode? fromFocusNode;
  final DateTime date;
  final int passengers;
  final int maxPassengers;
  final String searchLabel;
  final VoidCallback onSwap;
  final VoidCallback onPickDate;
  final ValueChanged<int> onPassengersChanged;
  final VoidCallback onSearch;
  final bool showVoiceMic;
  final ValueChanged<VoiceCommand>? onVoiceCommand;

  @override
  Widget build(BuildContext context) {
    final niceDate = date.day == DateTime.now().day &&
            date.month == DateTime.now().month &&
            date.year == DateTime.now().year
        ? 'Today'
        : MaterialLocalizations.of(context).formatMediumDate(date);

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.xxl),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.95),
            AppColors.lime.withValues(alpha: 0.08),
          ],
        ),
        boxShadow: AppShadows.card,
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Column(
          children: [
            Row(
              children: [
                const _RouteDot(filled: true),
                const SizedBox(width: 14),
                Expanded(
                  child: LocationAutocompleteField(
                    controller: fromController,
                    focusNode: fromFocusNode,
                    hintText: 'Leaving from…',
                    enableCurrentLocation: true,
                    textStyle:
                        Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                            ),
                  ),
                ),
                _IconAction(
                  icon: Icons.swap_vert_rounded,
                  onTap: onSwap,
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 5),
              child: Row(
                children: [
                  Container(
                    width: 2,
                    height: 18,
                    margin: const EdgeInsets.symmetric(horizontal: 5),
                    decoration: BoxDecoration(
                      color: AppColors.softGray,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Expanded(
                    child: Divider(
                      height: 1,
                      color: AppColors.hairline,
                    ),
                  ),
                ],
              ),
            ),
            Row(
              children: [
                const _RouteDot(filled: false),
                const SizedBox(width: 14),
                Expanded(
                  child: LocationAutocompleteField(
                    controller: toController,
                    hintText: 'Going to…',
                    textStyle:
                        Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                            ),
                  ),
                ),
                if (showVoiceMic && onVoiceCommand != null) ...[
                  const SizedBox(width: 4),
                  AiVoiceMicButton(
                    size: 36,
                    showTranscriptChip: false,
                    tooltip: 'Speak destination',
                    onCommandParsed: onVoiceCommand!,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: onPickDate,
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_today_rounded,
                              size: 15,
                              color: AppColors.muted,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                niceDate,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Container(width: 1, height: 22, color: AppColors.softGray),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _MiniIconButton(
                          icon: Icons.remove_rounded,
                          enabled: passengers > 1,
                          onTap: () => onPassengersChanged(passengers - 1),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            '$passengers',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                        ),
                        _MiniIconButton(
                          icon: Icons.add_rounded,
                          enabled: passengers < maxPassengers,
                          onTap: () => onPassengersChanged(passengers + 1),
                        ),
                        Text(
                          maxPassengers == 1 ? 'seat' : 'seats',
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: AppColors.muted,
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  _BounceButton(
                    onTap: onSearch,
                    child: Semantics(
                      label: searchLabel,
                      button: true,
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.charcoal,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: AppShadows.soft,
                        ),
                        child: const Icon(
                          Icons.search_rounded,
                          color: AppColors.lime,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RouteDot extends StatelessWidget {
  const _RouteDot({required this.filled});

  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        color: filled ? AppColors.lime : Colors.transparent,
        shape: BoxShape.circle,
        border: Border.all(
          color: filled ? AppColors.limeDeep : AppColors.charcoal,
          width: filled ? 0 : 2,
        ),
      ),
    );
  }
}

class _IconAction extends StatelessWidget {
  const _IconAction({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(icon, size: 20, color: AppColors.text),
        ),
      ),
    );
  }
}

class _MiniIconButton extends StatelessWidget {
  const _MiniIconButton({
    required this.icon,
    required this.onTap,
    required this.enabled,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(8),
        child: Opacity(
          opacity: enabled ? 1 : 0.35,
          child: Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.softGray),
            ),
            child: Icon(icon, size: 16, color: AppColors.text),
          ),
        ),
      ),
    );
  }
}

class _RouteChip extends StatelessWidget {
  const _RouteChip({
    required this.emoji,
    required this.label,
    required this.onTap,
  });

  final String emoji;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _BounceButton(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 16, 10),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(color: AppColors.hairline),
          boxShadow: AppShadows.soft,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 15)),
            const SizedBox(width: 8),
            Text(
              label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.1,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrustBento extends StatelessWidget {
  const _TrustBento();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: Tilt3DCard(
                maxTilt: 0.08,
                borderRadius: AppRadii.xl,
                shadows: AppShadows.card,
                padding: const EdgeInsets.all(18),
                onTap: () => showAppSheet(
                  context: context,
                  title: 'Verified IDs',
                  body:
                      'Drivers complete Aadhaar-linked verification before publishing rides. Look for the verified badge on results.',
                  primaryLabel: 'Find verified rides',
                  onPrimary: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ResultsScreen(
                          initialFrom: 'Delhi',
                          initialTo: 'Jaipur',
                          initialVehicleFilter:
                              context.read<AppState>().vehicleFilter,
                        ),
                      ),
                    );
                  },
                ),
                child: SizedBox(
                  height: 138,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.lime,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.verified_user_rounded,
                          color: AppColors.charcoal,
                          size: 22,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Verified IDs',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Aadhaar-linked drivers only',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.muted,
                            ),
                      ),
                    ],
                  ),
                ),
              ).animate().fadeIn(delay: 80.ms).slideY(begin: 0.08),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: Tilt3DCard(
                maxTilt: 0.08,
                borderRadius: AppRadii.xl,
                shadows: AppShadows.card,
                backgroundColor: AppColors.charcoal,
                padding: const EdgeInsets.all(18),
                onTap: () => showAppSnack(
                  context,
                  'Filter Instant Book on search results ⚡',
                ),
                child: SizedBox(
                  height: 138,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.bolt_rounded,
                        color: AppColors.lime,
                        size: 30,
                      ),
                      const Spacer(),
                      Text(
                        'Instant\nBook',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                              letterSpacing: -0.2,
                            ),
                      ),
                    ],
                  ),
                ),
              ).animate().fadeIn(delay: 140.ms).slideY(begin: 0.08),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Tilt3DCard(
                maxTilt: 0.08,
                borderRadius: AppRadii.xl,
                shadows: AppShadows.card,
                padding: const EdgeInsets.all(18),
                onTap: () => showAppSheet(
                  context: context,
                  title: 'Women-Only rides',
                  body:
                      'Prefer safer travel? Enable Women-Only on the results filters, or set it as default in Profile → Account.',
                  primaryLabel: 'Open Profile',
                  onPrimary: () =>
                      context.read<AppState>().setShellIndex(4),
                  secondaryLabel: 'Search now',
                  onSecondary: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ResultsScreen(
                          initialFrom: 'Mumbai',
                          initialTo: 'Pune',
                          initialVehicleFilter:
                              context.read<AppState>().vehicleFilter,
                        ),
                      ),
                    );
                  },
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.womenOnly.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.favorite_rounded,
                        color: AppColors.womenOnly,
                        size: 18,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Women-Only',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Safer rides, your way',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.muted,
                          ),
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 180.ms).slideY(begin: 0.08),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Tilt3DCard(
                maxTilt: 0.08,
                borderRadius: AppRadii.xl,
                shadows: AppShadows.card,
                padding: const EdgeInsets.all(18),
                onTap: () => showAppSnack(
                  context,
                  'All fares shown in ₹ · no hidden fees',
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.currency_rupee_rounded,
                        color: AppColors.success,
                        size: 18,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Fair fares',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Transparent ₹ pricing',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.muted,
                          ),
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 220.ms).slideY(begin: 0.08),
            ),
          ],
        ),
      ],
    );
  }
}

class _BounceButton extends StatefulWidget {
  const _BounceButton({required this.child, required this.onTap});

  final Widget child;
  final VoidCallback onTap;

  @override
  State<_BounceButton> createState() => _BounceButtonState();
}

class _BounceButtonState extends State<_BounceButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onTap,
        onHighlightChanged: (v) {
          if (!mounted) return;
          setState(() => _pressed = v);
        },
        borderRadius: BorderRadius.circular(AppRadii.pill),
        child: AnimatedScale(
          scale: _pressed ? 0.96 : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutBack,
          child: widget.child,
        ),
      ),
    );
  }
}


class _AdminBroadcastBanner extends StatelessWidget {
  const _AdminBroadcastBanner();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final show = state.isBroadcastEnabled &&
        state.broadcastMessage.trim().isNotEmpty;
    if (!show) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Material(
        color: AppColors.charcoal,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.lg),
            border: Border.all(color: AppColors.lime.withValues(alpha: 0.55)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.campaign_rounded,
                color: AppColors.lime,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  state.broadcastMessage,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: AppColors.lime,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              IconButton(
                onPressed: () {
                  if (!context.mounted) return;
                  context.read<AppState>().dismissBroadcast();
                },
                icon: const Icon(
                  Icons.close_rounded,
                  color: AppColors.lime,
                  size: 18,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
