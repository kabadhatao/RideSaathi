import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/mock_rides.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/app_feedback.dart';
import '../widgets/tilt_3d_card.dart';
import 'results_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _fromController = TextEditingController();
  final _toController = TextEditingController();
  final _scrollController = ScrollController();
  DateTime _date = DateTime.now();
  int _passengers = 1;
  double _parallax = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!mounted) return;
    setState(() => _parallax = _scrollController.offset);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _fromController.dispose();
    _toController.dispose();
    _scrollController.dispose();
    super.dispose();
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
    final f = from ?? _fromController.text.trim();
    final t = to ?? _toController.text.trim();
    context.read<AppState>().setSearch(
          from: f.isEmpty ? null : f,
          to: t.isEmpty ? null : t,
          date: _date,
          passengers: _passengers,
        );
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => ResultsScreen(
          initialFrom: f,
          initialTo: t,
          initialDate: _date,
          passengers: _passengers,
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

  void _swapCities() {
    final temp = _fromController.text;
    _fromController.text = _toController.text;
    _toController.text = temp;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final heroOffset = (_parallax * 0.28).clamp(0.0, 64.0);
    final heroScale = (1 - (_parallax / 900)).clamp(0.94, 1.0);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.backgroundWarm,
              AppColors.background,
              Color(0xFFEEF0F6),
            ],
            stops: [0.0, 0.35, 1.0],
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
                      _Header()
                          .animate()
                          .fadeIn(duration: 420.ms)
                          .slideY(begin: -0.12, curve: Curves.easeOutCubic),
                      const SizedBox(height: AppSpacing.xl),
                      Transform.translate(
                        offset: Offset(0, -heroOffset * 0.35),
                        child: Transform.scale(
                          scale: heroScale,
                          alignment: Alignment.topCenter,
                          child: _HeroBanner(
                            parallax: _parallax,
                            onExplore: () =>
                                _search(from: 'Delhi', to: 'Jaipur'),
                          ),
                        ),
                      )
                          .animate()
                          .fadeIn(delay: 60.ms, duration: 520.ms)
                          .slideY(begin: 0.08, curve: Curves.easeOutCubic),
                      const SizedBox(height: AppSpacing.xl),
                      _VehicleTypeToggle(
                        value: context.watch<AppState>().vehicleFilter,
                        onChanged: (v) {
                          context.read<AppState>().setVehicleFilter(v);
                          if (v == 'bike' && _passengers > 1) {
                            setState(() => _passengers = 1);
                          } else {
                            setState(() {});
                          }
                        },
                      )
                          .animate()
                          .fadeIn(delay: 90.ms, duration: 360.ms)
                          .slideY(begin: 0.04, curve: Curves.easeOutCubic),
                      const SizedBox(height: AppSpacing.sm),
                      _SearchPill(
                        fromController: _fromController,
                        toController: _toController,
                        date: _date,
                        passengers: _passengers,
                        maxPassengers:
                            context.watch<AppState>().vehicleFilter == 'bike'
                                ? 1
                                : 6,
                        onSwap: _swapCities,
                        onPickDate: _pickDate,
                        onPassengersChanged: (v) =>
                            setState(() => _passengers = v),
                        onSearch: () => _search(),
                      )
                          .animate()
                          .fadeIn(delay: 120.ms, duration: 400.ms)
                          .scale(
                            begin: const Offset(0.97, 0.97),
                            curve: Curves.easeOutCubic,
                          ),
                      const SizedBox(height: AppSpacing.xl),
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
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xl,
                    AppSpacing.lg,
                    120,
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

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.parallax, required this.onExplore});

  final double parallax;
  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    final floatY = (parallax * 0.07).clamp(-10.0, 10.0);

    return Tilt3DCard(
      maxTilt: 0.10,
      borderRadius: AppRadii.xxl,
      shadows: AppShadows.lift,
      backgroundColor: AppColors.charcoal,
      child: SizedBox(
        height: 210,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadii.xxl),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.charcoal,
                      const Color(0xFF1E293B),
                      AppColors.charcoal,
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              right: -28 + floatY,
              top: -40 - floatY,
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.lime.withValues(alpha: 0.42),
                      AppColors.lime.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 18 + floatY * 0.4,
              bottom: -18,
              child: Transform.translate(
                offset: Offset(0, -floatY),
                child: Icon(
                  Icons.directions_car_filled_rounded,
                  size: 110,
                  color: AppColors.lime.withValues(alpha: 0.12),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.lime.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      border: Border.all(
                        color: AppColors.lime.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      'TRENDING TODAY',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppColors.lime,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                          ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Delhi → Jaipur',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.6,
                        ),
                  ),
                  const SizedBox(height: 6),
                  RichText(
                    text: TextSpan(
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontWeight: FontWeight.w500,
                          ),
                      children: const [
                        TextSpan(
                          text: 'From ₹499',
                          style: TextStyle(
                            color: AppColors.lime,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        TextSpan(text: '  ·  Verified  ·  Instant book'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Material(
                    color: AppColors.lime,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      onTap: onExplore,
                      borderRadius: BorderRadius.circular(14),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        child: Text(
                          'Explore rides',
                          style:
                              Theme.of(context).textTheme.labelLarge?.copyWith(
                                    color: AppColors.charcoal,
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                      ),
                    ),
                  )
                      .animate()
                      .scaleXY(
                        begin: 0.97,
                        end: 1,
                        duration: 560.ms,
                        curve: Curves.easeOutBack,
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

class _VehicleTypeToggle extends StatelessWidget {
  const _VehicleTypeToggle({
    required this.value,
    required this.onChanged,
  });

  final String value;
  final ValueChanged<String> onChanged;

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
        children: _options.map((opt) {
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
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      opt.$3,
                      size: 16,
                      color: selected ? AppColors.lime : AppColors.muted,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      opt.$2,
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
        }).toList(),
      ),
    );
  }
}

class _SearchPill extends StatelessWidget {
  const _SearchPill({
    required this.fromController,
    required this.toController,
    required this.date,
    required this.passengers,
    this.maxPassengers = 6,
    required this.onSwap,
    required this.onPickDate,
    required this.onPassengersChanged,
    required this.onSearch,
  });

  final TextEditingController fromController;
  final TextEditingController toController;
  final DateTime date;
  final int passengers;
  final int maxPassengers;
  final VoidCallback onSwap;
  final VoidCallback onPickDate;
  final ValueChanged<int> onPassengersChanged;
  final VoidCallback onSearch;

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
                  child: TextField(
                    controller: fromController,
                    decoration: const InputDecoration(
                      hintText: 'Leaving from…',
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      isDense: true,
                    ),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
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
                  child: TextField(
                    controller: toController,
                    decoration: const InputDecoration(
                      hintText: 'Going to…',
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      isDense: true,
                    ),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                  ),
                ),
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
          child: Icon(icon, size: 20, color: AppColors.charcoal),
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
            child: Icon(icon, size: 16, color: AppColors.charcoal),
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
                        builder: (_) => const ResultsScreen(
                          initialFrom: 'Delhi',
                          initialTo: 'Jaipur',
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
                        builder: (_) => const ResultsScreen(
                          initialFrom: 'Mumbai',
                          initialTo: 'Pune',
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
