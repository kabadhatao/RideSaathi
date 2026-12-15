import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/ride_model.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/location_autocomplete_field.dart';

class PublishRideScreen extends StatefulWidget {
  const PublishRideScreen({super.key});

  @override
  State<PublishRideScreen> createState() => _PublishRideScreenState();
}

class _PublishRideScreenState extends State<PublishRideScreen> {
  int _step = 0;

  final _fromCity = TextEditingController(text: 'Delhi');
  final _toCity = TextEditingController(text: 'Jaipur');
  final _fromPoint = TextEditingController(text: 'Kashmere Gate ISBT');
  final _toPoint = TextEditingController(text: 'Sindhi Camp');
  final _price = TextEditingController(text: '499');
  final _carModel = TextEditingController(text: 'Hyundai Creta');
  final _carColor = TextEditingController(text: 'Atlas White');
  final _driverNote = TextEditingController(
    text: 'AC on · soft playlist · flexible pickup near metro.',
  );

  DateTime _departure = DateTime.now().add(const Duration(hours: 6));
  int _seats = 3;
  bool _womenOnly = false;
  bool _instantBook = true;
  String _vehicleType = 'car';
  bool _helmetProvided = true;
  bool _isRecurring = false;
  double _distanceKm = 280;
  final List<String> _stopovers = [];
  final _stopoverCtrl = TextEditingController();
  bool _prefMusic = true;
  bool _prefNoSmoking = true;
  bool _prefPets = false;
  bool _prefAc = true;
  String _luggage = 'M';
  final Set<String> _vibes = {'AC On', 'Good Playlist'};
  String? _selectedGarageId;
  bool _didApplyGarage = false;
  int _seenVoicePublishTicket = 0;
  AppState? _voiceListenState;

  int get _suggestedFare {
    final perKm = _vehicleType == 'bike' ? 1.8 : 2.4;
    return (perKm * _distanceKm).round().clamp(
          _vehicleType == 'bike' ? 49 : 149,
          _vehicleType == 'bike' ? 499 : 999,
        );
  }

  static const _vibeOptions = [
    'AC On',
    'Good Playlist',
    'Quiet Ride',
    'Pet Friendly',
    'Snacks OK',
    'No Smoking',
    'Charging Ports',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _didApplyGarage) return;
      _didApplyGarage = true;
      final garage = context.read<AppState>().garageVehicles;
      final match = garage.where((v) => v.type == _vehicleType).toList();
      if (match.isNotEmpty) {
        _applyGarageVehicle(match.first);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = context.read<AppState>();
    if (!identical(_voiceListenState, state)) {
      _voiceListenState?.removeListener(_onVoicePublishTicket);
      _voiceListenState = state;
      _seenVoicePublishTicket = state.voicePublishTicket;
      _voiceListenState!.addListener(_onVoicePublishTicket);
    }
  }

  void _onVoicePublishTicket() {
    final state = _voiceListenState;
    if (state == null || !mounted) return;
    if (state.voicePublishTicket == _seenVoicePublishTicket) return;
    _seenVoicePublishTicket = state.voicePublishTicket;
    setState(() {
      if (state.voicePublishDestination != null) {
        _toCity.text = state.voicePublishDestination!;
        _toPoint.text = 'Drop · ${state.voicePublishDestination}';
      }
      if (state.voicePublishOrigin != null) {
        _fromCity.text = state.voicePublishOrigin!;
        _fromPoint.text = 'Pickup · ${state.voicePublishOrigin}';
      }
      final v = state.voicePublishVehicle?.toLowerCase();
      if (v == 'bike' || v == 'car') {
        _vehicleType = v!;
        if (v == 'bike') _seats = 1;
      }
      _step = 0;
    });
  }

  @override
  void dispose() {
    _voiceListenState?.removeListener(_onVoicePublishTicket);
    _fromCity.dispose();
    _toCity.dispose();
    _fromPoint.dispose();
    _toPoint.dispose();
    _price.dispose();
    _carModel.dispose();
    _carColor.dispose();
    _driverNote.dispose();
    _stopoverCtrl.dispose();
    super.dispose();
  }

  void _applyGarageVehicle(GarageVehicle vehicle) {
    setState(() {
      _selectedGarageId = vehicle.id;
      _vehicleType = vehicle.type;
      _carModel.text = vehicle.model;
      _carColor.text = vehicle.color;
      _helmetProvided = vehicle.helmetProvided;
      if (vehicle.isBike) {
        _seats = 1;
        _price.text = '149';
        _driverNote.text =
            'Extra helmet ready · chill pace · flexible meetup near metro.';
        _vibes
          ..clear()
          ..addAll({'No Smoking', 'Helmet Ready'});
      } else {
        if (_seats < 1) _seats = 3;
        _price.text = '499';
        _driverNote.text =
            'AC on · soft playlist · flexible pickup near metro.';
        _vibes
          ..clear()
          ..addAll({'AC On', 'Good Playlist'});
      }
    });
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _departure,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 60)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_departure),
    );
    if (!mounted || time == null) return;
    setState(() {
      _departure = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  void _next() {
    if (_step < 2) {
      setState(() => _step++);
    } else {
      _publish();
    }
  }

  void _back() {
    if (_step > 0) setState(() => _step--);
  }

  void _publish() {
    final price = int.tryParse(_price.text.trim()) ?? 0;
    if (_fromCity.text.trim().isEmpty ||
        _toCity.text.trim().isEmpty ||
        price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fill route & a valid ₹ price.')),
      );
      return;
    }

    final isBike = _vehicleType == 'bike';
    context.read<AppState>().publishRide(
          fromCity: _fromCity.text.trim(),
          toCity: _toCity.text.trim(),
          fromPoint: _fromPoint.text.trim().isEmpty
              ? 'Pickup point'
              : _fromPoint.text.trim(),
          toPoint: _toPoint.text.trim().isEmpty
              ? 'Drop point'
              : _toPoint.text.trim(),
          departureTime: _departure,
          priceInr: price,
          seatsTotal: isBike ? 1 : _seats,
          carModel: _carModel.text.trim().isEmpty
              ? (isBike ? 'Bike' : 'Car')
              : _carModel.text.trim(),
          carColor: _carColor.text.trim().isEmpty
              ? '—'
              : _carColor.text.trim(),
          vibeTags: _vibes.toList(),
          womenOnly: _womenOnly,
          instantBook: _instantBook,
          driverNote: _driverNote.text.trim(),
          vehicleType: _vehicleType,
          helmetProvided: isBike && _helmetProvided,
          isRecurring: _isRecurring,
          distanceKm: _distanceKm,
          stopovers: List<String>.from(_stopovers),
          prefersMusic: _prefMusic,
          noSmoking: _prefNoSmoking,
          petsAllowed: _prefPets,
          acOn: _prefAc,
          luggageSize: _luggage,
        );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.charcoal,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Text(
          isBike
              ? 'Bike ride published! Live on Explore now.'
              : 'Ride published! Live on Explore now.',
          style: const TextStyle(
            color: AppColors.lime,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );

    setState(() {
      _step = 0;
      _price.text = isBike ? '149' : '499';
    });
  }

  void _setVehicleType(String type) {
    if (_vehicleType == type) return;
    final garage = context.read<AppState>().garageVehicles;
    final match = garage.where((v) => v.type == type).toList();
    if (match.isNotEmpty) {
      _applyGarageVehicle(match.first);
      return;
    }
    setState(() {
      _selectedGarageId = null;
      _vehicleType = type;
      if (type == 'bike') {
        _seats = 1;
        _carModel.text = 'Royal Enfield Classic 350';
        _carColor.text = 'Desert Storm';
        _price.text = '149';
        _driverNote.text =
            'Extra helmet ready · chill pace · flexible meetup near metro.';
        _vibes
          ..clear()
          ..addAll({'No Smoking', 'Helmet Ready'});
      } else {
        _seats = 3;
        _carModel.text = 'Hyundai Creta';
        _carColor.text = 'Atlas White';
        _price.text = '499';
        _driverNote.text =
            'AC on · soft playlist · flexible pickup near metro.';
        _vibes
          ..clear()
          ..addAll({'AC On', 'Good Playlist'});
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Publish a ride',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
              ),
              Text(
                '3 quick steps · go live instantly',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.muted,
                    ),
              ),
              const SizedBox(height: 18),
              _StepperBar(step: _step),
              const SizedBox(height: 20),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 320),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, anim) {
                    return FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0.04, 0),
                          end: Offset.zero,
                        ).animate(anim),
                        child: child,
                      ),
                    );
                  },
                  child: SingleChildScrollView(
                    key: ValueKey(_step),
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 120),
                    child: _buildStep(),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.only(
                  bottom: 100 + MediaQuery.paddingOf(context).bottom * 0.2,
                ),
                child: Row(
                  children: [
                    if (_step > 0)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _back,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.charcoal,
                            side: BorderSide(color: AppColors.softGray),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          child: const Text('Back'),
                        ),
                      ),
                    if (_step > 0) const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: _PrimaryCta(
                        label: _step == 2 ? 'Publish ride' : 'Continue',
                        onTap: _next,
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

  Widget _buildStep() {
    switch (_step) {
      case 0:
        return _RouteStep(
          fromCity: _fromCity,
          toCity: _toCity,
          fromPoint: _fromPoint,
          toPoint: _toPoint,
          departure: _departure,
          onPickDateTime: _pickDateTime,
          isRecurring: _isRecurring,
          onRecurringChanged: (v) => setState(() => _isRecurring = v),
          stopovers: _stopovers,
          stopoverCtrl: _stopoverCtrl,
          onAddStopover: () {
            final t = _stopoverCtrl.text.trim();
            if (t.isEmpty) return;
            setState(() {
              _stopovers.add(t);
              _stopoverCtrl.clear();
            });
          },
          onRemoveStopover: (i) => setState(() => _stopovers.removeAt(i)),
        );
      case 1:
        return _CarStep(
          vehicleType: _vehicleType,
          onVehicleTypeChanged: _setVehicleType,
          garageVehicles: context.watch<AppState>().garageVehicles,
          selectedGarageId: _selectedGarageId,
          onGarageSelected: _applyGarageVehicle,
          carModel: _carModel,
          carColor: _carColor,
          seats: _seats,
          onSeatsChanged: (v) => setState(() => _seats = v),
          womenOnly: _womenOnly,
          instantBook: _instantBook,
          helmetProvided: _helmetProvided,
          onWomenOnly: (v) => setState(() => _womenOnly = v),
          onInstantBook: (v) => setState(() => _instantBook = v),
          onHelmetProvided: (v) => setState(() => _helmetProvided = v),
          prefMusic: _prefMusic,
          prefNoSmoking: _prefNoSmoking,
          prefPets: _prefPets,
          prefAc: _prefAc,
          luggage: _luggage,
          onPrefMusic: (v) => setState(() => _prefMusic = v),
          onPrefNoSmoking: (v) => setState(() => _prefNoSmoking = v),
          onPrefPets: (v) => setState(() => _prefPets = v),
          onPrefAc: (v) => setState(() => _prefAc = v),
          onLuggage: (v) => setState(() => _luggage = v),
        );
      default:
        return _PriceStep(
          price: _price,
          driverNote: _driverNote,
          vibes: _vibes,
          vibeOptions: _vehicleType == 'bike'
              ? const [
                  'Helmet Ready',
                  'No Smoking',
                  'Scenic',
                  'Fast Lane',
                  'Quiet Ride',
                  'City Hop',
                ]
              : _vibeOptions,
          isBike: _vehicleType == 'bike',
          distanceKm: _distanceKm,
          suggestedFare: _suggestedFare,
          onDistanceChanged: (v) => setState(() {
            _distanceKm = v;
            _price.text = '$_suggestedFare';
          }),
          onApplySuggested: () => setState(() {
            _price.text = '$_suggestedFare';
          }),
          onToggleVibe: (vibe) {
            setState(() {
              if (_vibes.contains(vibe)) {
                _vibes.remove(vibe);
              } else {
                _vibes.add(vibe);
              }
            });
          },
        );
    }
  }
}

class _StepperBar extends StatelessWidget {
  const _StepperBar({required this.step});
  final int step;

  @override
  Widget build(BuildContext context) {
    const labels = ['Route', 'Vehicle', 'Price'];
    return Row(
      children: List.generate(3, (i) {
        final active = i <= step;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i < 2 ? 8 : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  height: 6,
                  decoration: BoxDecoration(
                    color: active ? AppColors.lime : AppColors.softGray,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${i + 1}. ${labels[i]}',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                        color: active ? AppColors.text : AppColors.muted,
                      ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

class _RouteStep extends StatelessWidget {
  const _RouteStep({
    required this.fromCity,
    required this.toCity,
    required this.fromPoint,
    required this.toPoint,
    required this.departure,
    required this.onPickDateTime,
    required this.isRecurring,
    required this.onRecurringChanged,
    required this.stopovers,
    required this.stopoverCtrl,
    required this.onAddStopover,
    required this.onRemoveStopover,
  });

  final TextEditingController fromCity;
  final TextEditingController toCity;
  final TextEditingController fromPoint;
  final TextEditingController toPoint;
  final DateTime departure;
  final VoidCallback onPickDateTime;
  final bool isRecurring;
  final ValueChanged<bool> onRecurringChanged;
  final List<String> stopovers;
  final TextEditingController stopoverCtrl;
  final VoidCallback onAddStopover;
  final ValueChanged<int> onRemoveStopover;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('EEE, d MMM · h:mm a');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadii.pill),
            border: Border.all(color: AppColors.hairline),
          ),
          child: Row(
            children: [
              Expanded(
                child: _PublishModeChip(
                  label: 'One-Time',
                  selected: !isRecurring,
                  onTap: () => onRecurringChanged(false),
                ),
              ),
              Expanded(
                child: _PublishModeChip(
                  label: 'Daily Recurring',
                  selected: isRecurring,
                  onTap: () => onRecurringChanged(true),
                ),
              ),
            ],
          ),
        ),
        if (isRecurring) ...[
          const SizedBox(height: 10),
          Text(
            'Runs Mon–Fri at the same departure time',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.muted,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
        const SizedBox(height: 16),
        LocationAutocompleteField(
          controller: fromCity,
          labelText: 'From city',
          hintText: 'Leaving from…',
          enableCurrentLocation: true,
          filledStyle: true,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: fromPoint,
          decoration: const InputDecoration(labelText: 'Pickup point'),
        ),
        const SizedBox(height: 12),
        LocationAutocompleteField(
          controller: toCity,
          labelText: 'To city',
          hintText: 'Going to…',
          filledStyle: true,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: toPoint,
          decoration: const InputDecoration(labelText: 'Drop point'),
        ),
        const SizedBox(height: 16),
        Text(
          'Add Stopovers',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: stopoverCtrl,
                decoration: const InputDecoration(
                  labelText: 'City / point (e.g. Sector 62)',
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: onAddStopover,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.charcoal,
                foregroundColor: AppColors.lime,
              ),
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
        if (stopovers.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < stopovers.length; i++)
                InputChip(
                  label: Text(stopovers[i]),
                  onDeleted: () => onRemoveStopover(i),
                ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        GestureDetector(
          onTap: onPickDateTime,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(18),
              boxShadow: AppShadows.soft,
            ),
            child: Row(
              children: [
                const Icon(Icons.schedule_rounded),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isRecurring ? 'First departure (Mon–Fri)' : 'Departure',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: AppColors.muted,
                            ),
                      ),
                      Text(
                        fmt.format(departure),
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
        ),
      ],
    ).animate().fadeIn().slideY(begin: 0.06);
  }
}

class _PublishModeChip extends StatelessWidget {
  const _PublishModeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.charcoal : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: selected ? AppColors.lime : AppColors.muted,
              ),
        ),
      ),
    );
  }
}

class _CarStep extends StatelessWidget {
  const _CarStep({
    required this.vehicleType,
    required this.onVehicleTypeChanged,
    required this.garageVehicles,
    required this.selectedGarageId,
    required this.onGarageSelected,
    required this.carModel,
    required this.carColor,
    required this.seats,
    required this.onSeatsChanged,
    required this.womenOnly,
    required this.instantBook,
    required this.helmetProvided,
    required this.onWomenOnly,
    required this.onInstantBook,
    required this.onHelmetProvided,
    required this.prefMusic,
    required this.prefNoSmoking,
    required this.prefPets,
    required this.prefAc,
    required this.luggage,
    required this.onPrefMusic,
    required this.onPrefNoSmoking,
    required this.onPrefPets,
    required this.onPrefAc,
    required this.onLuggage,
  });

  final String vehicleType;
  final ValueChanged<String> onVehicleTypeChanged;
  final List<GarageVehicle> garageVehicles;
  final String? selectedGarageId;
  final ValueChanged<GarageVehicle> onGarageSelected;
  final TextEditingController carModel;
  final TextEditingController carColor;
  final int seats;
  final ValueChanged<int> onSeatsChanged;
  final bool womenOnly;
  final bool instantBook;
  final bool helmetProvided;
  final ValueChanged<bool> onWomenOnly;
  final ValueChanged<bool> onInstantBook;
  final ValueChanged<bool> onHelmetProvided;
  final bool prefMusic;
  final bool prefNoSmoking;
  final bool prefPets;
  final bool prefAc;
  final String luggage;
  final ValueChanged<bool> onPrefMusic;
  final ValueChanged<bool> onPrefNoSmoking;
  final ValueChanged<bool> onPrefPets;
  final ValueChanged<bool> onPrefAc;
  final ValueChanged<String> onLuggage;

  bool get _isBike => vehicleType == 'bike';

  @override
  Widget build(BuildContext context) {
    final garageForType =
        garageVehicles.where((v) => v.type == vehicleType).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Vehicle type',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _VehicleTypeChip(
                label: 'Car',
                icon: Icons.directions_car_filled_rounded,
                selected: !_isBike,
                onTap: () => onVehicleTypeChanged('car'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _VehicleTypeChip(
                label: 'Bike',
                icon: Icons.two_wheeler_rounded,
                selected: _isBike,
                onTap: () => onVehicleTypeChanged('bike'),
              ),
            ),
          ],
        ),
        if (garageForType.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'From My Garage',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: garageForType.map((v) {
              final selected = selectedGarageId == v.id;
              return Material(
                color: selected ? AppColors.charcoal : AppColors.card,
                borderRadius: BorderRadius.circular(AppRadii.pill),
                child: InkWell(
                  onTap: () => onGarageSelected(v),
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      border: Border.all(
                        color: selected
                            ? AppColors.lime
                            : AppColors.muted.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Text(
                      '${v.model} · ${v.color}',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color:
                                selected ? AppColors.lime : AppColors.charcoal,
                          ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
        const SizedBox(height: 16),
        TextField(
          controller: carModel,
          decoration: InputDecoration(
            labelText: _isBike
                ? 'Bike model (RE Classic / Activa / MT-15…)'
                : 'Car model (Creta / Nexon / Swift…)',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: carColor,
          decoration: InputDecoration(
            labelText: _isBike ? 'Bike color' : 'Car color',
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(18),
            boxShadow: AppShadows.soft,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isBike ? 'Pillion seats' : 'Seats to offer',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    if (_isBike)
                      Text(
                        'Bikes are locked to 1 seat',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.muted,
                            ),
                      ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _isBike || seats <= 1
                    ? null
                    : () => onSeatsChanged(seats - 1),
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text(
                '$seats',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
              ),
              IconButton(
                onPressed: _isBike || seats >= 6
                    ? null
                    : () => onSeatsChanged(seats + 1),
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_isBike)
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Extra Helmet Available'),
            subtitle: const Text('Show Extra Helmet tag on your ride'),
            value: helmetProvided,
            activeThumbColor: AppColors.charcoal,
            activeTrackColor: AppColors.lime,
            onChanged: onHelmetProvided,
          ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Women-Only ride'),
          subtitle: const Text('Only women passengers can book'),
          value: womenOnly,
          activeThumbColor: AppColors.charcoal,
          activeTrackColor: AppColors.lime,
          onChanged: onWomenOnly,
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Instant Booking'),
          subtitle: const Text(
            'On for Car & Bike · skip approval · auto-confirm',
          ),
          value: instantBook,
          activeThumbColor: AppColors.charcoal,
          activeTrackColor: AppColors.lime,
          onChanged: onInstantBook,
        ),
        const SizedBox(height: 8),
        Text(
          'Ride preferences',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Music'),
          value: prefMusic,
          activeThumbColor: AppColors.charcoal,
          activeTrackColor: AppColors.lime,
          onChanged: onPrefMusic,
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('AC On'),
          value: prefAc,
          activeThumbColor: AppColors.charcoal,
          activeTrackColor: AppColors.lime,
          onChanged: onPrefAc,
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('No Smoking'),
          value: prefNoSmoking,
          activeThumbColor: AppColors.charcoal,
          activeTrackColor: AppColors.lime,
          onChanged: onPrefNoSmoking,
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Pets OK'),
          value: prefPets,
          activeThumbColor: AppColors.charcoal,
          activeTrackColor: AppColors.lime,
          onChanged: onPrefPets,
        ),
        const SizedBox(height: 6),
        Text(
          'Luggage size',
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 8),
        Row(
          children: ['S', 'M', 'L'].map((size) {
            final on = luggage == size;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(size),
                selected: on,
                onSelected: (_) => onLuggage(size),
                selectedColor: AppColors.lime,
              ),
            );
          }).toList(),
        ),
      ],
    ).animate().fadeIn().slideY(begin: 0.06);
  }
}

class _VehicleTypeChip extends StatelessWidget {
  const _VehicleTypeChip({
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
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? AppColors.charcoal : AppColors.softGray,
            ),
            boxShadow: selected ? null : AppShadows.soft,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 20,
                color: selected ? AppColors.lime : AppColors.text,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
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

class _PriceStep extends StatelessWidget {
  const _PriceStep({
    required this.price,
    required this.driverNote,
    required this.vibes,
    required this.vibeOptions,
    required this.onToggleVibe,
    required this.isBike,
    required this.distanceKm,
    required this.suggestedFare,
    required this.onDistanceChanged,
    required this.onApplySuggested,
  });

  final TextEditingController price;
  final TextEditingController driverNote;
  final Set<String> vibes;
  final List<String> vibeOptions;
  final ValueChanged<String> onToggleVibe;
  final bool isBike;
  final double distanceKm;
  final int suggestedFare;
  final ValueChanged<double> onDistanceChanged;
  final VoidCallback onApplySuggested;

  @override
  Widget build(BuildContext context) {
    final perKm = isBike ? 1.8 : 2.4;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Distance · ${distanceKm.toStringAsFixed(0)} km',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        Slider(
          value: distanceKm.clamp(10, 600),
          min: 10,
          max: 600,
          divisions: 59,
          activeColor: AppColors.lime,
          inactiveColor: AppColors.softGray,
          label: '${distanceKm.round()} km',
          onChanged: onDistanceChanged,
        ),
        Text(
          'Fuel Split Calculator',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.hairline),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Fair INR / seat (zero commission)',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: AppColors.muted,
                          ),
                    ),
                    Text(
                      '₹$suggestedFare · ~₹${perKm.toStringAsFixed(1)}/km',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onApplySuggested,
                child: const Text('Apply'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: price,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: isBike ? 'Price for pillion (₹)' : 'Price per seat (₹)',
            prefixText: '₹ ',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: driverNote,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Details for passengers',
            hintText: 'Pickup tips, luggage, stops…',
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Vibe tags',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: vibeOptions.map((vibe) {
            final selected = vibes.contains(vibe);
            return Material(
              color: selected ? AppColors.lime : AppColors.card,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                onTap: () => onToggleVibe(vibe),
                borderRadius: BorderRadius.circular(16),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: selected ? AppColors.lime : AppColors.softGray,
                    ),
                  ),
                  child: Text(
                    vibe,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.charcoal,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            isBike
                ? 'Fuel-share tip: bikes ~₹1.5–₹2/km. NCR hops often ₹79–₹199.'
                : 'Fuel-share tip: cars ~₹2–₹3/km. Delhi–Jaipur often ₹450–₹550.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white70,
                ),
          ),
        ),
      ],
    ).animate().fadeIn().slideY(begin: 0.06);
  }
}

class _PrimaryCta extends StatefulWidget {
  const _PrimaryCta({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  State<_PrimaryCta> createState() => _PrimaryCtaState();
}

class _PrimaryCtaState extends State<_PrimaryCta> {
  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.charcoal,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(18),
        splashColor: AppColors.lime.withValues(alpha: 0.2),
        child: Container(
          height: 54,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: AppShadows.soft,
          ),
          child: Text(
            widget.label,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppColors.lime,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
      ),
    );
  }
}
