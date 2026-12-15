import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/location_service.dart';
import '../theme/app_theme.dart';
import '../utils/app_feedback.dart';

/// Shared Leaving-from / Going-to field with Nominatim + local hubs + optional GPS.
class LocationAutocompleteField extends StatefulWidget {
  const LocationAutocompleteField({
    super.key,
    required this.controller,
    required this.hintText,
    this.labelText,
    this.focusNode,
    this.enableCurrentLocation = false,
    this.filledStyle = false,
    this.textStyle,
    this.contentPadding,
  });

  final TextEditingController controller;
  final String hintText;
  final String? labelText;
  final FocusNode? focusNode;
  final bool enableCurrentLocation;
  final bool filledStyle;
  final TextStyle? textStyle;
  final EdgeInsetsGeometry? contentPadding;

  @override
  State<LocationAutocompleteField> createState() =>
      _LocationAutocompleteFieldState();
}

class _LocationAutocompleteFieldState extends State<LocationAutocompleteField> {
  FocusNode? _ownedFocus;
  final _layerLink = LayerLink();
  OverlayEntry? _overlay;
  Timer? _debounce;
  List<PlaceSuggestion> _suggestions = const [];
  bool _loadingGps = false;
  bool _loadingSearch = false;
  int _searchGen = 0;

  FocusNode get _focus => widget.focusNode ?? _ownedFocus!;

  @override
  void initState() {
    super.initState();
    if (widget.focusNode == null) {
      _ownedFocus = FocusNode();
    }
    _focus.addListener(_onFocusChange);
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(covariant LocationAutocompleteField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode?.removeListener(_onFocusChange);
      if (oldWidget.focusNode == null) {
        _ownedFocus?.removeListener(_onFocusChange);
        _ownedFocus?.dispose();
        _ownedFocus = null;
      }
      if (widget.focusNode == null) {
        _ownedFocus = FocusNode();
      }
      _focus.addListener(_onFocusChange);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _removeOverlay();
    _focus.removeListener(_onFocusChange);
    widget.controller.removeListener(_onTextChanged);
    _ownedFocus?.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (_focus.hasFocus) {
      _scheduleSearch(widget.controller.text, immediateLocal: true);
    } else {
      // Delay so tap on suggestion registers before overlay closes.
      Future<void>.delayed(const Duration(milliseconds: 120), () {
        if (!mounted) return;
        if (!_focus.hasFocus) {
          _removeOverlay();
          if (mounted) setState(() {});
        }
      });
    }
    // Rebuild PopScope so Android back dismisses suggestions instead of app.
    if (mounted) setState(() {});
  }

  void _dismissSuggestions() {
    _debounce?.cancel();
    _removeOverlay();
    if (_focus.hasFocus) {
      _focus.unfocus();
    } else if (mounted) {
      setState(() {});
    }
  }

  void _onTextChanged() {
    if (!_focus.hasFocus) return;
    _scheduleSearch(widget.controller.text);
  }

  void _scheduleSearch(String query, {bool immediateLocal = false}) {
    _debounce?.cancel();
    if (immediateLocal) {
      setState(() {
        _suggestions = LocationService.localMatches(query, limit: 6);
        _loadingSearch = query.trim().length >= 2;
      });
      _showOverlay();
    }
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      final gen = ++_searchGen;
      final q = query.trim();
      if (!mounted || !_focus.hasFocus) return;
      setState(() => _loadingSearch = q.length >= 2);
      final results = await LocationService.searchPlaces(q);
      if (!mounted || gen != _searchGen || !_focus.hasFocus) return;
      setState(() {
        _suggestions = results;
        _loadingSearch = false;
      });
      _showOverlay();
    });
  }

  Future<void> _useCurrentLocation() async {
    if (_loadingGps) return;
    setState(() => _loadingGps = true);
    _showOverlay();
    try {
      final label = await LocationService.detectCurrentLocationLabel();
      if (!mounted) return;
      widget.controller.text = label;
      widget.controller.selection =
          TextSelection.collapsed(offset: label.length);
      _removeOverlay();
      _focus.unfocus();
      showAppSnack(context, 'Using current location');
    } catch (e) {
      if (!mounted) return;
      showAppSnack(
        context,
        e is StateError ? e.message : 'Could not get current location',
      );
    } finally {
      if (mounted) setState(() => _loadingGps = false);
    }
  }

  void _select(PlaceSuggestion place) {
    widget.controller.text = place.display;
    widget.controller.selection =
        TextSelection.collapsed(offset: place.display.length);
    _removeOverlay();
    _focus.unfocus();
  }

  void _showOverlay() {
    _removeOverlay();
    if (!_focus.hasFocus) return;

    final overlay = Overlay.of(context);
    _overlay = OverlayEntry(
      builder: (context) {
        return Positioned(
          width: _fieldWidth(),
          child: CompositedTransformFollower(
            link: _layerLink,
            showWhenUnlinked: false,
            offset: Offset(0, _fieldHeight() + 6),
            child: Material(
              color: AppColors.card,
              elevation: 0,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: _SuggestionCard(
                enableCurrentLocation: widget.enableCurrentLocation,
                loadingGps: _loadingGps,
                loadingSearch: _loadingSearch,
                suggestions: _suggestions,
                onUseCurrentLocation: _useCurrentLocation,
                onSelect: _select,
              ),
            ),
          ),
        );
      },
    );
    overlay.insert(_overlay!);
  }

  void _removeOverlay() {
    _overlay?.remove();
    _overlay = null;
  }

  double _fieldWidth() {
    final box = context.findRenderObject() as RenderBox?;
    return box?.size.width ?? MediaQuery.sizeOf(context).width - 48;
  }

  double _fieldHeight() {
    final box = context.findRenderObject() as RenderBox?;
    return box?.size.height ?? 48;
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.textStyle ??
        Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            );

    final field = TextField(
      controller: widget.controller,
      focusNode: _focus,
      style: style,
      decoration: InputDecoration(
        labelText: widget.labelText,
        hintText: widget.hintText,
        filled: widget.filledStyle,
        border: widget.filledStyle ? null : InputBorder.none,
        enabledBorder: widget.filledStyle ? null : InputBorder.none,
        focusedBorder: widget.filledStyle ? null : InputBorder.none,
        contentPadding: widget.contentPadding ??
            (widget.filledStyle ? null : EdgeInsets.zero),
        isDense: !widget.filledStyle,
      ),
    );

    final suggestionsOpen = _focus.hasFocus || _overlay != null;

    // When suggestions/keyboard are open, Android back must dismiss them —
    // not pop Shell and exit the app.
    return PopScope(
      canPop: !suggestionsOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (suggestionsOpen) _dismissSuggestions();
      },
      child: CompositedTransformTarget(
        link: _layerLink,
        child: Row(
          children: [
            Expanded(child: field),
            if (widget.enableCurrentLocation)
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: _loadingGps
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : IconButton(
                        tooltip: 'Use current location',
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 36,
                        ),
                        onPressed: _useCurrentLocation,
                        icon: Icon(
                          Icons.my_location_rounded,
                          size: 20,
                          color: AppColors.text,
                        ),
                      ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({
    required this.enableCurrentLocation,
    required this.loadingGps,
    required this.loadingSearch,
    required this.suggestions,
    required this.onUseCurrentLocation,
    required this.onSelect,
  });

  final bool enableCurrentLocation;
  final bool loadingGps;
  final bool loadingSearch;
  final List<PlaceSuggestion> suggestions;
  final VoidCallback onUseCurrentLocation;
  final ValueChanged<PlaceSuggestion> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxHeight: 280),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
        boxShadow: AppShadows.lift,
      ),
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 6),
        shrinkWrap: true,
        children: [
          if (enableCurrentLocation)
            ListTile(
              dense: true,
              tileColor: AppColors.card,
              leading: loadingGps
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(
                      Icons.my_location_rounded,
                      color: AppColors.charcoal,
                    ),
              title: Text(
                'Use current location',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              subtitle: Text(
                'Detect via GPS',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.muted,
                    ),
              ),
              onTap: loadingGps ? null : onUseCurrentLocation,
            ),
          if (enableCurrentLocation &&
              (suggestions.isNotEmpty || loadingSearch))
            const Divider(height: 1),
          if (loadingSearch)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
          ...suggestions.map(
            (s) => ListTile(
              dense: true,
              tileColor: AppColors.card,
              leading: Icon(
                Icons.location_on_outlined,
                color: AppColors.muted,
              ),
              title: Text(
                s.primary,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              subtitle: Text(
                s.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.muted,
                    ),
              ),
              onTap: () => onSelect(s),
            ),
          ),
          if (!loadingSearch &&
              suggestions.isEmpty &&
              !enableCurrentLocation)
            Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                'No matches yet — try a city or landmark',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.muted,
                    ),
              ),
            ),
        ],
      ),
    );
  }
}
