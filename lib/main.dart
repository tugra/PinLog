import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import 'core/l10n.dart';
import 'core/preferences.dart';
import 'data/store.dart';

const _appName = 'PinLog';
const _seed = Color(0xFF79D8B9);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final store = LocationStore();
  final preferences = AppPreferences();
  runApp(_PinLogBootstrap(store: store, preferences: preferences));
}

class _PinLogBootstrap extends StatefulWidget {
  const _PinLogBootstrap({required this.store, required this.preferences});
  final LocationStore store;
  final AppPreferences preferences;
  @override
  State<_PinLogBootstrap> createState() => _PinLogBootstrapState();
}

class _PinLogBootstrapState extends State<_PinLogBootstrap> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    unawaited(_initialize());
  }

  Future<void> _initialize() async {
    await AppTranslations.load();
    await Future.wait([widget.store.load(), widget.preferences.load()]);
    if (!mounted) return;
    setState(() => _ready = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_ready)
      return PinlogApp(store: widget.store, preferences: widget.preferences);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: _appName,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorSchemeSeed: _seed,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorSchemeSeed: _seed,
        scaffoldBackgroundColor: const Color(0xFF090B0C),
      ),
      themeMode: ThemeMode.system,
      home: const Scaffold(
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _appName,
                  style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 24),
                CircularProgressIndicator(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PinlogApp extends StatefulWidget {
  const PinlogApp({super.key, required this.store, required this.preferences});
  final LocationStore store;
  final AppPreferences preferences;

  @override
  State<PinlogApp> createState() => _PinlogAppState();
}

class _PinlogAppState extends State<PinlogApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeLocales(List<Locale>? locales) => setState(() {});

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.preferences.refreshSystemUnits();
    }
  }

  ThemeData _theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: brightness,
      surface: dark ? const Color(0xFF111514) : const Color(0xFFF9FBFA),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: dark
          ? const Color(0xFF090B0C)
          : const Color(0xFFF3F6F5),
      cardTheme: const CardThemeData(elevation: 0, margin: EdgeInsets.zero),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 78,
        backgroundColor: dark
            ? const Color(0xFF141A18)
            : const Color(0xFFE8EFEC),
        indicatorColor: scheme.primaryContainer.withValues(alpha: 0.82),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w800
                : FontWeight.w600,
            color: states.contains(WidgetState.selected)
                ? scheme.onSurface
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withValues(
          alpha: dark ? 0.52 : 0.72,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        backgroundColor: dark
            ? const Color(0xFF202724)
            : const Color(0xFF24302C),
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.preferences,
      builder: (context, _) {
        final systemLocale = PlatformDispatcher.instance.locale;
        final tag =
            widget.preferences.localeTag ??
            resolveSupportedLocale(systemLocale);
        final themeMode = switch (widget.preferences.themeMode) {
          AppThemeMode.light => ThemeMode.light,
          AppThemeMode.dark => ThemeMode.dark,
          AppThemeMode.system => ThemeMode.system,
        };
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: _appName,
          locale: localeForTag(tag),
          themeMode: themeMode,
          theme: _theme(Brightness.light),
          darkTheme: _theme(Brightness.dark),
          builder: (context, child) {
            final brightness = Theme.of(context).brightness;
            final dark = brightness == Brightness.dark;
            final overlay = SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: dark
                  ? Brightness.light
                  : Brightness.dark,
              statusBarBrightness: dark ? Brightness.dark : Brightness.light,
              systemNavigationBarColor: Theme.of(
                context,
              ).scaffoldBackgroundColor,
              systemNavigationBarIconBrightness: dark
                  ? Brightness.light
                  : Brightness.dark,
              systemNavigationBarDividerColor: Colors.transparent,
            );
            return L10nScope(
              tag: tag,
              child: Directionality(
                textDirection: isRtlTag(tag)
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                child: AnnotatedRegion<SystemUiOverlayStyle>(
                  value: overlay,
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            );
          },
          home: HomeShell(store: widget.store, preferences: widget.preferences),
        );
      },
    );
  }
}

void showAppSnack(BuildContext context, String text) {
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

Future<T?> showAppSheet<T>({
  required BuildContext context,
  required Widget child,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.55),
    builder: (_) => _AppSheetFrame(child: child),
  );
}

class _AppSheetFrame extends StatelessWidget {
  const _AppSheetFrame({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    final keyboardOpen = keyboard > 0;
    final maxHeight = math.max(
      320.0,
      media.size.height - keyboard - media.padding.top - 8,
    );
    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(bottom: keyboard),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: SafeArea(
            top: false,
            bottom: !keyboardOpen,
            child: Material(
              color: Theme.of(context).colorScheme.surface,
              clipBehavior: Clip.antiAlias,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();
  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 42,
      height: 5,
      margin: const EdgeInsets.only(top: 10, bottom: 22),
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.onSurfaceVariant.withValues(alpha: 0.38),
        borderRadius: BorderRadius.circular(10),
      ),
    ),
  );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.store, required this.preferences});
  final LocationStore store;
  final AppPreferences preferences;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      QuickSaveScreen(store: widget.store, preferences: widget.preferences),
      SavedLocationsScreen(
        store: widget.store,
        preferences: widget.preferences,
      ),
      SettingsScreen(store: widget.store, preferences: widget.preferences),
    ];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(index: _index, children: pages),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.add_location_alt_outlined),
            selectedIcon: const Icon(Icons.add_location_alt_rounded),
            label: context.tr('saveTab'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.bookmarks_outlined),
            selectedIcon: const Icon(Icons.bookmarks_rounded),
            label: context.tr('savedTab'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.tune_outlined),
            selectedIcon: const Icon(Icons.tune_rounded),
            label: context.tr('settingsTab'),
          ),
        ],
      ),
    );
  }
}

class QuickSaveScreen extends StatelessWidget {
  const QuickSaveScreen({
    super.key,
    required this.store,
    required this.preferences,
  });
  final LocationStore store;
  final AppPreferences preferences;

  Future<void> _openCapture(BuildContext context) async {
    final saved = await showAppSheet<bool>(
      context: context,
      child: CaptureLocationSheet(store: store, preferences: preferences),
    );
    if (saved == true && context.mounted)
      showAppSnack(context, context.tr('savedTab'));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _appName,
            style: theme.textTheme.headlineLarge?.copyWith(
              fontWeight: FontWeight.w900,
              letterSpacing: -1.1,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            context.tr('homeSubtitle'),
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            height: 222,
            child: FilledButton(
              onPressed: () => _openCapture(context),
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(34),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.my_location_rounded,
                    size: 62,
                    color: theme.colorScheme.onPrimary,
                  ),
                  const SizedBox(height: 19),
                  Text(
                    context.tr('saveLocation'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: theme.colorScheme.onPrimary,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          Center(
            child: Text(
              context.tr('offlineTagline'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _LocationFailure { unavailable, permanentlyDenied }

class CaptureLocationSheet extends StatefulWidget {
  const CaptureLocationSheet({
    super.key,
    required this.store,
    required this.preferences,
  });
  final LocationStore store;
  final AppPreferences preferences;

  @override
  State<CaptureLocationSheet> createState() => _CaptureLocationSheetState();
}

class _CaptureLocationSheetState extends State<CaptureLocationSheet> {
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  StreamSubscription<Position>? _subscription;
  Position? _bestPosition;
  bool _locating = true;
  bool _saving = false;
  _LocationFailure? _failure;
  late String _categoryId;

  @override
  void initState() {
    super.initState();
    _categoryId = widget.store.lastCategoryId;
    _startLocationCapture();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _startLocationCapture() async {
    if (!mounted) return;
    setState(() {
      _locating = true;
      _failure = null;
    });
    if (!await Geolocator.isLocationServiceEnabled()) {
      if (mounted)
        setState(() {
          _locating = false;
          _failure = _LocationFailure.unavailable;
        });
      return;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied)
      permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      if (mounted)
        setState(() {
          _locating = false;
          _failure = permission == LocationPermission.deniedForever
              ? _LocationFailure.permanentlyDenied
              : _LocationFailure.unavailable;
        });
      return;
    }
    const settings = LocationSettings(
      accuracy: LocationAccuracy.best,
      distanceFilter: 0,
    );
    await _subscription?.cancel();
    _subscription = Geolocator.getPositionStream(locationSettings: settings)
        .listen(
          _considerPosition,
          onError: (_) {
            if (mounted)
              setState(() {
                _locating = false;
                _failure = _LocationFailure.unavailable;
              });
          },
        );
    try {
      _considerPosition(
        await Geolocator.getCurrentPosition(locationSettings: settings),
      );
    } catch (_) {}
  }

  void _considerPosition(Position position) {
    if (!mounted) return;
    final replace =
        _bestPosition == null || position.accuracy < _bestPosition!.accuracy;
    setState(() {
      _locating = false;
      _failure = null;
      if (replace) _bestPosition = position;
    });
  }

  Future<void> _createCategory() async {
    final category = await showCreateCategoryDialog(
      context: context,
      store: widget.store,
    );
    if (category != null && mounted) setState(() => _categoryId = category.id);
  }

  Future<void> _save() async {
    final position = _bestPosition;
    final name = _nameController.text.trim();
    if (position == null || name.isEmpty || _saving) return;
    setState(() => _saving = true);
    await widget.store.addLocation(
      name: name,
      description: _descriptionController.text.trim(),
      categoryId: _categoryId,
      latitude: position.latitude,
      longitude: position.longitude,
      accuracy: position.accuracy,
    );
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canSave =
        _nameController.text.trim().isNotEmpty &&
        _bestPosition != null &&
        !_saving;
    return SizedBox(
      width: double.infinity,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _SheetHandle(),
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('newLocation'),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _nameController,
                    autofocus: true,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: context.tr('name'),
                      hintText: context.tr('nameHint'),
                      prefixIcon: const Icon(Icons.label_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _descriptionController,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.newline,
                    textAlignVertical: TextAlignVertical.center,
                    decoration: InputDecoration(
                      labelText: context.tr('description'),
                      hintText: context.tr('descriptionHint'),
                      prefixIcon: const Icon(Icons.notes_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  AnimatedBuilder(
                    animation: widget.store,
                    builder: (context, _) {
                      if (!widget.store.hasCategory(_categoryId))
                        _categoryId = LocationStore.generalCategoryId;
                      return _CategorySelector(
                        store: widget.store,
                        selectedId: _categoryId,
                        onChanged: (value) {
                          if (value != null)
                            setState(() => _categoryId = value);
                        },
                        onCreate: _createCategory,
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  _LocationStatusCard(
                    locating: _locating,
                    failure: _failure,
                    position: _bestPosition,
                    units: widget.preferences.resolvedUnits,
                    onRetry: _startLocationCapture,
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton.icon(
                onPressed: canSave ? _save : null,
                icon: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_rounded),
                label: Text(context.tr('save')),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategorySelector extends StatelessWidget {
  const _CategorySelector({
    required this.store,
    required this.selectedId,
    required this.onChanged,
    required this.onCreate,
  });
  final LocationStore store;
  final String selectedId;
  final ValueChanged<String?> onChanged;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final categories = store.categories;
    return Row(
      children: [
        Expanded(
          child: DropdownButtonFormField<String>(
            key: ValueKey('$selectedId-${categories.length}'),
            initialValue: categories.any((item) => item.id == selectedId)
                ? selectedId
                : LocationStore.generalCategoryId,
            decoration: InputDecoration(
              labelText: context.tr('category'),
              prefixIcon: const Icon(Icons.folder_outlined),
            ),
            items: categories
                .map(
                  (category) => DropdownMenuItem(
                    value: category.id,
                    child: Text(
                      _categoryName(context, category),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: onChanged,
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 54,
          height: 54,
          child: IconButton.filledTonal(
            onPressed: onCreate,
            icon: const Icon(Icons.create_new_folder_outlined),
          ),
        ),
      ],
    );
  }
}

class _LocationStatusCard extends StatelessWidget {
  const _LocationStatusCard({
    required this.locating,
    required this.failure,
    required this.position,
    required this.units,
    required this.onRetry,
  });
  final bool locating;
  final _LocationFailure? failure;
  final Position? position;
  final UnitSystem units;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget child;
    if (failure != null) {
      child = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.error_outline, color: theme.colorScheme.error),
              const SizedBox(width: 10),
              Expanded(child: Text(context.tr('locationUnavailable'))),
            ],
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: failure == _LocationFailure.permanentlyDenied
                ? Geolocator.openAppSettings
                : onRetry,
            icon: Icon(
              failure == _LocationFailure.permanentlyDenied
                  ? Icons.settings_outlined
                  : Icons.refresh_rounded,
            ),
            label: Text(
              context.tr(
                failure == _LocationFailure.permanentlyDenied
                    ? 'appSettings'
                    : 'retry',
              ),
            ),
          ),
        ],
      );
    } else if (position == null) {
      child = Row(
        children: [
          const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.2),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(context.tr('gettingLocation'))),
        ],
      );
    } else {
      final good = position!.accuracy <= 10;
      final accuracy = _formatAccuracy(position!.accuracy, units);
      child = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                good ? Icons.gps_fixed_rounded : Icons.gps_not_fixed_rounded,
                color: good
                    ? theme.colorScheme.primary
                    : theme.colorScheme.tertiary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  context.tr('accuracy', {'value': accuracy}),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${position!.latitude.toStringAsFixed(6)}, ${position!.longitude.toStringAsFixed(6)}',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontFamily: 'monospace',
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (!good) ...[
            const SizedBox(height: 7),
            Text(
              context.tr('improving'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      );
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.45,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: child,
    );
  }
}

class SavedLocationsScreen extends StatefulWidget {
  const SavedLocationsScreen({
    super.key,
    required this.store,
    required this.preferences,
  });
  final LocationStore store;
  final AppPreferences preferences;

  @override
  State<SavedLocationsScreen> createState() => _SavedLocationsScreenState();
}

class _SavedLocationsScreenState extends State<SavedLocationsScreen> {
  String? _filterCategoryId;

  Future<void> _copy(SavedLocation item) async {
    final text =
        '${item.latitude.toStringAsFixed(7)}, ${item.longitude.toStringAsFixed(7)}';
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) showAppSnack(context, context.tr('copy'));
  }

  Future<void> _openInMap(SavedLocation item) async {
    final query = Uri.encodeComponent(
      '${item.latitude},${item.longitude} (${item.name})',
    );
    final uri = Uri.parse('geo:${item.latitude},${item.longitude}?q=$query');
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) showAppSnack(context, context.tr('mapUnavailable'));
  }

  Future<void> _edit(SavedLocation item) async {
    await showAppSheet<bool>(
      context: context,
      child: EditLocationSheet(store: widget.store, item: item),
    );
  }

  Future<void> _delete(SavedLocation item) async {
    final yes = await _confirm(context, context.tr('deleteConfirm'));
    if (yes) await widget.store.removeLocation(item.id);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        if (_filterCategoryId != null &&
            !widget.store.hasCategory(_filterCategoryId!))
          _filterCategoryId = null;
        final allItems = widget.store.items;
        final items = _filterCategoryId == null
            ? allItems
            : allItems
                  .where((item) => item.categoryId == _filterCategoryId)
                  .toList();
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('savedTab'),
                      style: theme.textTheme.headlineLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1.0,
                      ),
                    ),
                  ),
                  IconButton.filledTonal(
                    onPressed: () => showAppSheet<void>(
                      context: context,
                      child: CategoriesSheet(store: widget.store),
                    ),
                    icon: const Icon(Icons.folder_copy_outlined),
                  ),
                  const SizedBox(width: 8),
                  _CountBadge(count: allItems.length),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    ChoiceChip(
                      label: Text(context.tr('all')),
                      selected: _filterCategoryId == null,
                      onSelected: (_) =>
                          setState(() => _filterCategoryId = null),
                    ),
                    const SizedBox(width: 8),
                    ...widget.store.categories.expand(
                      (category) => [
                        ChoiceChip(
                          avatar: const Icon(Icons.folder_outlined, size: 17),
                          label: Text(_categoryName(context, category)),
                          selected: _filterCategoryId == category.id,
                          onSelected: (_) =>
                              setState(() => _filterCategoryId = category.id),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (items.isEmpty)
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.location_off_outlined,
                          size: 54,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          context.tr('noLocations'),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.only(bottom: 22),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) => _LocationCard(
                      item: items[index],
                      categoryName: _categoryDisplayName(
                        context,
                        widget.store,
                        items[index].categoryId,
                      ),
                      units: widget.preferences.resolvedUnits,
                      onCopy: () => _copy(items[index]),
                      onOpen: () => _openInMap(items[index]),
                      onEdit: () => _edit(items[index]),
                      onDelete: () => _delete(items[index]),
                      onHistory: () => showAppSheet<void>(
                        context: context,
                        child: LocationHistorySheet(
                          store: widget.store,
                          locationId: items[index].id,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count});
  final int count;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primaryContainer,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      '$count',
      style: TextStyle(
        color: Theme.of(context).colorScheme.onPrimaryContainer,
        fontWeight: FontWeight.w900,
      ),
    ),
  );
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({
    required this.item,
    required this.categoryName,
    required this.units,
    required this.onCopy,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
    required this.onHistory,
  });
  final SavedLocation item;
  final String categoryName;
  final UnitSystem units;
  final VoidCallback onCopy;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onHistory;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.32),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  item.name,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
          if (item.description.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              item.description,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 13),
          ] else
            const SizedBox(height: 7),
          SelectableText(
            '${item.latitude.toStringAsFixed(7)}, ${item.longitude.toStringAsFixed(7)}',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontFamily: 'monospace',
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 9),
          Wrap(
            spacing: 7,
            runSpacing: 6,
            children: [
              _InfoChip(icon: Icons.folder_outlined, text: categoryName),
              _InfoChip(
                icon: Icons.gps_fixed_rounded,
                text: _formatAccuracy(item.accuracy, units),
              ),
              _InfoChip(
                icon: Icons.schedule_rounded,
                text: _formatDate(item.updatedAt ?? item.createdAt),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onCopy,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.copy_rounded, size: 20),
                        const SizedBox(width: 8),
                        Text(context.tr('copy'), maxLines: 1, softWrap: false),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: FilledButton.tonal(
                  onPressed: onOpen,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.map_outlined, size: 20),
                        const SizedBox(width: 8),
                        Text(context.tr('open'), maxLines: 1, softWrap: false),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 48,
                height: 48,
                child: IconButton.filledTonal(
                  onPressed: onHistory,
                  icon: const Icon(Icons.history_rounded),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class EditLocationSheet extends StatefulWidget {
  const EditLocationSheet({super.key, required this.store, required this.item});
  final LocationStore store;
  final SavedLocation item;

  @override
  State<EditLocationSheet> createState() => _EditLocationSheetState();
}

class _EditLocationSheetState extends State<EditLocationSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late String _categoryId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.item.name);
    _descriptionController = TextEditingController(
      text: widget.item.description,
    );
    _categoryId = widget.item.categoryId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty || _saving) return;
    setState(() => _saving = true);
    await widget.store.updateLocation(
      widget.item.id,
      name: name,
      description: _descriptionController.text.trim(),
      categoryId: _categoryId,
    );
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: double.infinity,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _SheetHandle(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('edit'),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _nameController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: context.tr('name'),
                      prefixIcon: const Icon(Icons.label_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _descriptionController,
                    minLines: 1,
                    maxLines: 4,
                    textAlignVertical: TextAlignVertical.center,
                    decoration: InputDecoration(
                      labelText: context.tr('description'),
                      prefixIcon: const Icon(Icons.notes_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  AnimatedBuilder(
                    animation: widget.store,
                    builder: (context, _) => _CategorySelector(
                      store: widget.store,
                      selectedId: widget.store.hasCategory(_categoryId)
                          ? _categoryId
                          : LocationStore.generalCategoryId,
                      onChanged: (value) {
                        if (value != null) setState(() => _categoryId = value);
                      },
                      onCreate: () async {
                        final category = await showCreateCategoryDialog(
                          context: context,
                          store: widget.store,
                        );
                        if (category != null && mounted)
                          setState(() => _categoryId = category.id);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton.icon(
                onPressed: _nameController.text.trim().isEmpty || _saving
                    ? null
                    : _save,
                icon: const Icon(Icons.check_rounded),
                label: Text(context.tr('saveChanges')),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class LocationHistorySheet extends StatelessWidget {
  const LocationHistorySheet({
    super.key,
    required this.store,
    required this.locationId,
  });
  final LocationStore store;
  final String locationId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final item = store.locationById(locationId);
        final revisions =
            item?.revisions.reversed.toList() ?? const <LocationRevision>[];
        return SizedBox(
          width: double.infinity,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _SheetHandle(),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    context.tr('history'),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  itemCount: revisions.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 9),
                  itemBuilder: (context, index) {
                    final rev = revisions[index];
                    final general =
                        rev.categoryId == LocationStore.generalCategoryId;
                    return Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                rev.kind == RevisionKind.created
                                    ? Icons.add_circle_outline
                                    : Icons.edit_outlined,
                                size: 18,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  context.tr(
                                    rev.kind == RevisionKind.created
                                        ? 'created'
                                        : 'edited',
                                  ),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Text(
                                _formatDate(rev.timestamp),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            rev.name,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          if (rev.description.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(rev.description),
                          ],
                          const SizedBox(height: 7),
                          Text(
                            general ? context.tr('general') : rev.categoryName,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class CategoriesSheet extends StatelessWidget {
  const CategoriesSheet({super.key, required this.store});
  final LocationStore store;

  Future<void> _rename(BuildContext context, LocationCategory category) async {
    final controller = TextEditingController(text: category.name);
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.tr('rename')),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 40,
          decoration: InputDecoration(labelText: context.tr('categoryName')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: Text(context.tr('save')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null || !context.mounted) return;
    final errorKey = await store.renameCategory(category.id, result.trim());
    if (errorKey != null && context.mounted)
      showAppSnack(context, context.tr(errorKey));
  }

  Future<void> _delete(BuildContext context, LocationCategory category) async {
    final yes = await _confirm(
      context,
      '${context.tr('deleteConfirm')} ${context.tr('moveGeneral')}',
    );
    if (yes) await store.deleteCategory(category.id);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: double.infinity,
      child: AnimatedBuilder(
        animation: store,
        builder: (context, _) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _SheetHandle(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('categories'),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  IconButton.filledTonal(
                    onPressed: () => showCreateCategoryDialog(
                      context: context,
                      store: store,
                    ),
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                itemCount: store.categories.length,
                separatorBuilder: (_, _) => const SizedBox(height: 9),
                itemBuilder: (context, index) {
                  final category = store.categories[index];
                  final locked = category.id == LocationStore.generalCategoryId;
                  return Container(
                    padding: const EdgeInsets.fromLTRB(15, 10, 8, 10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          locked ? Icons.inbox_outlined : Icons.folder_outlined,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _categoryName(context, category),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                context.tr('records', {
                                  'count':
                                      '${store.countForCategory(category.id)}',
                                }),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!locked) ...[
                          IconButton(
                            onPressed: () => _rename(context, category),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            onPressed: () => _delete(context, category),
                            icon: const Icon(Icons.delete_outline_rounded),
                          ),
                        ],
                      ],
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

Future<LocationCategory?> showCreateCategoryDialog({
  required BuildContext context,
  required LocationStore store,
}) async {
  final controller = TextEditingController();
  final name = await showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(context.tr('newCategory')),
      content: TextField(
        controller: controller,
        autofocus: true,
        maxLength: 40,
        textInputAction: TextInputAction.done,
        onSubmitted: (value) => Navigator.pop(dialogContext, value),
        decoration: InputDecoration(
          labelText: context.tr('categoryName'),
          hintText: context.tr('categoryHint'),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: Text(context.tr('cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, controller.text),
          child: Text(context.tr('create')),
        ),
      ],
    ),
  );
  controller.dispose();
  if (name == null || !context.mounted) return null;
  final result = await store.addCategory(name.trim());
  if (result.category == null && context.mounted)
    showAppSnack(context, context.tr(result.errorKey ?? 'categoryRequired'));
  return result.category;
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.store,
    required this.preferences,
  });
  final LocationStore store;
  final AppPreferences preferences;

  Future<void> _chooseLanguage(BuildContext context) async {
    await showAppSheet<void>(
      context: context,
      child: _OptionSheet<String?>(
        title: context.tr('language'),
        selected: preferences.localeTag,
        options: [
          _Option<String?>(null, context.tr('systemLanguage')),
          ...supportedLanguages.map(
            (item) => _Option<String?>(item.tag, item.label),
          ),
        ],
        onSelected: (value) async {
          await preferences.setLocaleTag(value);
          if (context.mounted) Navigator.pop(context);
        },
      ),
    );
  }

  Future<void> _chooseUnits(BuildContext context) async {
    await showAppSheet<void>(
      context: context,
      child: _OptionSheet<UnitMode>(
        title: context.tr('units'),
        selected: preferences.unitMode,
        options: [
          _Option(UnitMode.automatic, context.tr('automatic')),
          _Option(UnitMode.metric, context.tr('metric')),
          _Option(UnitMode.imperial, context.tr('imperial')),
        ],
        onSelected: (value) async {
          await preferences.setUnitMode(value);
          if (context.mounted) Navigator.pop(context);
        },
      ),
    );
  }

  Future<void> _chooseTheme(BuildContext context) async {
    await showAppSheet<void>(
      context: context,
      child: _OptionSheet<AppThemeMode>(
        title: context.tr('theme'),
        selected: preferences.themeMode,
        options: [
          _Option(AppThemeMode.system, context.tr('system')),
          _Option(AppThemeMode.light, context.tr('light')),
          _Option(AppThemeMode.dark, context.tr('dark')),
        ],
        onSelected: (value) async {
          await preferences.setThemeMode(value);
          if (context.mounted) Navigator.pop(context);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final autoUnits = preferences.resolvedUnits == UnitSystem.metric
        ? context.tr('metric')
        : context.tr('imperial');
    final unitsLabel = preferences.unitMode == UnitMode.automatic
        ? '${context.tr('automatic')} · $autoUnits'
        : preferences.unitMode == UnitMode.metric
        ? context.tr('metric')
        : context.tr('imperial');
    final themeLabel = switch (preferences.themeMode) {
      AppThemeMode.system => context.tr('system'),
      AppThemeMode.light => context.tr('light'),
      AppThemeMode.dark => context.tr('dark'),
    };
    return AnimatedBuilder(
      animation: preferences,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 26, 20, 24),
        children: [
          Text(
            context.tr('settingsTab'),
            style: theme.textTheme.headlineLarge?.copyWith(
              fontWeight: FontWeight.w900,
              letterSpacing: -1.0,
            ),
          ),
          const SizedBox(height: 22),
          _SettingsTile(
            icon: Icons.language_rounded,
            title: context.tr('language'),
            value: languageLabel(
              preferences.localeTag,
              context.tr('systemLanguage'),
            ),
            onTap: () => _chooseLanguage(context),
          ),
          const SizedBox(height: 10),
          _SettingsTile(
            icon: Icons.straighten_rounded,
            title: context.tr('units'),
            value: unitsLabel,
            onTap: () => _chooseUnits(context),
          ),
          const SizedBox(height: 10),
          _SettingsTile(
            icon: Icons.brightness_6_outlined,
            title: context.tr('theme'),
            value: themeLabel,
            onTap: () => _chooseTheme(context),
          ),
          const SizedBox(height: 10),
          _SettingsTile(
            icon: Icons.folder_copy_outlined,
            title: context.tr('categories'),
            value: '${store.categories.length}',
            onTap: () => showAppSheet<void>(
              context: context,
              child: CategoriesSheet(store: store),
            ),
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        context.tr('offlineTagline'),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'PinLog 3.1.2',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          child: Row(
            children: [
              Icon(icon, color: theme.colorScheme.primary),
              const SizedBox(width: 13),
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
              const Spacer(),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * 0.42,
                ),
                child: Text(
                  value,
                  maxLines: 1,
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _Option<T> {
  const _Option(this.value, this.label);
  final T value;
  final String label;
}

class _OptionSheet<T> extends StatelessWidget {
  const _OptionSheet({
    required this.title,
    required this.selected,
    required this.options,
    required this.onSelected,
  });
  final String title;
  final T selected;
  final List<_Option<T>> options;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenHeight = MediaQuery.sizeOf(context).height;
    final desiredHeight = 118.0 + options.length * 56.0;
    final sheetHeight = math.min(desiredHeight, screenHeight * 0.76);
    return SizedBox(
      width: double.infinity,
      height: sheetHeight,
      child: Column(
        children: [
          const _SheetHandle(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 18),
              itemCount: options.length,
              itemBuilder: (context, index) {
                final option = options[index];
                final active = option.value == selected;
                return ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: Text(
                    option.label,
                    style: TextStyle(
                      fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                    ),
                  ),
                  trailing: active
                      ? Icon(
                          Icons.check_rounded,
                          color: theme.colorScheme.primary,
                        )
                      : null,
                  onTap: () => onSelected(option.value),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.55,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 5),
          Text(
            text,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

Future<bool> _confirm(BuildContext context, String message) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(context.tr('delete')),
          ),
        ],
      ),
    ) ??
    false;

String _categoryName(BuildContext context, LocationCategory category) =>
    category.id == LocationStore.generalCategoryId
    ? context.tr('general')
    : category.name;

String _categoryDisplayName(
  BuildContext context,
  LocationStore store,
  String id,
) => id == LocationStore.generalCategoryId
    ? context.tr('general')
    : store.rawCategoryName(id);

String _formatAccuracy(double meters, UnitSystem units) {
  if (units == UnitSystem.imperial) {
    final feet = meters * 3.280839895;
    return '${feet.toStringAsFixed(feet < 10 ? 1 : 0)} ft';
  }
  return '${meters.toStringAsFixed(meters < 10 ? 1 : 0)} m';
}

String _formatDate(DateTime value) {
  final local = value.toLocal();
  String two(int number) => number.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)} ${two(local.hour)}:${two(local.minute)}';
}
