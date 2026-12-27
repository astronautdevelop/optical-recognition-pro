// lib/widgets/top_menu_bar.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../app_state.dart';
import '../update_service.dart';
import 'shimmer_progress_bar.dart';

class TopMenuBar extends StatelessWidget {
  final AppState appState;
  const TopMenuBar({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = appState.themeMode == ThemeMode.dark;
    final scheme = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(bottom: BorderSide(color: theme.dividerColor)),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 56,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Image.asset(
                    'assets/icons/logo_home.png',
                    width: 22,
                    height: 22,
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 220,
                    child: _BookTitleField(appState: appState),
                  ),
                  const SizedBox(width: 16),
                  TextButton.icon(
                    onPressed:
                        appState.isProcessing ? null : appState.pickImage,
                    icon: const Icon(Icons.folder_open, size: 16),
                    label: const Text('Apri'),
                    style: TextButton.styleFrom(
                      foregroundColor: scheme.onSurface,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6)),
                    ),
                  ),
                  const SizedBox(width: 4),
                  FilledButton.icon(
                    onPressed: (appState.imagePath != null &&
                            !appState.isProcessing)
                        ? appState.runScan
                        : null,
                    icon: const Icon(Icons.play_arrow, size: 16),
                    label: const Text('Avvia'),
                    style: FilledButton.styleFrom(
                      backgroundColor: scheme.primary,
                      foregroundColor: scheme.onPrimary,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6)),
                      textStyle: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 24),
                  _UpdateCheckButton(appState: appState),
                  const SizedBox(width: 8),
                  _VersionLabel(scheme: scheme),
                  const Spacer(),
                  IconButton(
                    tooltip: isDark ? 'Tema chiaro' : 'Tema scuro',
                    onPressed: appState.toggleTheme,
                    icon: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      transitionBuilder: (child, anim) => RotationTransition(
                        turns: Tween(begin: 0.75, end: 1.0).animate(anim),
                        child: FadeTransition(opacity: anim, child: child),
                      ),
                      child: Icon(
                        isDark ? Icons.wb_sunny : Icons.nightlight_round,
                        key: ValueKey(isDark),
                        size: 20,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                Icon(Icons.insert_drive_file_outlined,
                    size: 14, color: scheme.onSurfaceVariant),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    appState.imagePath ??
                        'Nessun documento selezionato (pagina ${appState.currentPageIndex + 1}/${appState.pages.length})',
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const _ProgressWithEta(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VersionLabel extends StatelessWidget {
  final ColorScheme scheme;
  const _VersionLabel({required this.scheme});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox.shrink();
        final info = snap.data!;
        return Tooltip(
          message: 'Versione ${info.version} (build ${info.buildNumber})',
          child: Text(
            'v${info.version}',
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        );
      },
    );
  }
}

class _UpdateCheckButton extends StatefulWidget {
  final AppState appState;
  const _UpdateCheckButton({required this.appState});

  @override
  State<_UpdateCheckButton> createState() => _UpdateCheckButtonState();
}

class _UpdateCheckButtonState extends State<_UpdateCheckButton> {
  bool _checking = false;

  Future<void> _onPressed() async {
    if (_checking) return;
    setState(() => _checking = true);
    final messenger = ScaffoldMessenger.of(context);
    final result = await UpdateService().checkForUpdates();
    if (!mounted) return;
    setState(() => _checking = false);

    messenger.clearSnackBars();
    if (result.error != null) {
      messenger.showSnackBar(SnackBar(
        content: Text('Errore verifica aggiornamenti: ${result.error}'),
        duration: const Duration(seconds: 6),
      ));
    } else if (result.updateAvailable) {
      messenger.showSnackBar(SnackBar(
        content: Text(
          'Aggiornamento disponibile: v${result.latestVersion} '
          '(attuale v${result.currentVersion})',
        ),
        duration: const Duration(seconds: 8),
      ));
    } else {
      messenger.showSnackBar(SnackBar(
        content: Text(
          'Nessun aggiornamento. Versione attuale: v${result.currentVersion}',
        ),
        duration: const Duration(seconds: 4),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return OutlinedButton.icon(
      onPressed:
          (widget.appState.isProcessing || _checking) ? null : _onPressed,
      icon: _checking
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.system_update, size: 16),
      label: const Text('Controlla aggiornamenti'),
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.onSurface,
        side: BorderSide(color: scheme.outline),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
    );
  }
}

class _ProgressWithEta extends StatefulWidget {
  const _ProgressWithEta();

  @override
  State<_ProgressWithEta> createState() => _ProgressWithEtaState();
}

class _ProgressWithEtaState extends State<_ProgressWithEta> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = _findAppState(context);
    if (appState == null || !appState.isProcessing) {
      return const SizedBox.shrink();
    }
    final scheme = Theme.of(context).colorScheme;
    final eta = appState.etaSeconds;
    final pct = (appState.progress * 100).toStringAsFixed(0);
    final label = eta != null
        ? '~${_fmtEta(eta)} · ${appState.progressMessage}'
        : '$pct% · ${appState.progressMessage}';

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(width: 12),
        SizedBox(
          width: 120,
          child: ShimmerProgressBar(
            value: appState.progress,
            color: scheme.primary,
            highlight: Colors.white.withOpacity(0.7),
            height: 5,
          ),
        ),
        const SizedBox(width: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 260),
          child: Text(
            label,
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  AppState? _findAppState(BuildContext context) {
    final topBar = context.findAncestorWidgetOfExactType<TopMenuBar>();
    return topBar?.appState;
  }

  String _fmtEta(int seconds) {
    if (seconds < 60) return '${seconds}s';
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m}m${s.toString().padLeft(2, '0')}s';
  }
}

class _BookTitleField extends StatefulWidget {
  final AppState appState;
  const _BookTitleField({required this.appState});

  @override
  State<_BookTitleField> createState() => _BookTitleFieldState();
}

class _BookTitleFieldState extends State<_BookTitleField> {
  late TextEditingController _controller;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.appState.bookTitle);
    widget.appState.addListener(_onAppStateChange);
    _focusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (!_focusNode.hasFocus) {
      final v = _controller.text.trim();
      widget.appState
          .setBookTitle(v.isEmpty ? 'Documento scansionato' : v);
    }
    setState(() {});
  }

  void _onAppStateChange() {
    if (!_focusNode.hasFocus &&
        _controller.text != widget.appState.bookTitle) {
      _controller.text = widget.appState.bookTitle;
    }
  }

  @override
  void dispose() {
    widget.appState.removeListener(_onAppStateChange);
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return TextField(
      controller: _controller,
      focusNode: _focusNode,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
      decoration: InputDecoration(
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide(color: scheme.primary, width: 1),
        ),
        filled: false,
      ),
      onSubmitted: (_) => _focusNode.unfocus(),
    );
  }
}