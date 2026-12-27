// lib/home_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_state.dart';
import 'widgets/top_menu_bar.dart';
import 'widgets/ocr_model_selector.dart';
import 'widgets/left_pane.dart';
import 'widgets/right_pane.dart';
import 'widgets/pages_sidebar.dart';
import 'widgets/drop_area.dart';

class HomeScreen extends StatefulWidget {
  final AppState appState;
  const HomeScreen({super.key, required this.appState});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  double _leftRatio = 0.40;
  String? _lastShownExportDir;

  static const double _minLeftPx = 480.0;
  static const double _maxRatio = 0.65;
  static const double _minRatioAbs = 0.20;
  static const double _sidebarWidth = 120.0;

  @override
  void initState() {
    super.initState();
    widget.appState.addListener(_onAppStateChange);
  }

  @override
  void dispose() {
    widget.appState.removeListener(_onAppStateChange);
    super.dispose();
  }

  void _onAppStateChange() {
    final dir = widget.appState.lastExportDir;
    if (dir != null && dir != _lastShownExportDir) {
      _lastShownExportDir = dir;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Esportato in $dir'),
            action: SnackBarAction(
              label: 'Apri cartella',
              onPressed: widget.appState.openLastExportFolder,
            ),
            duration: const Duration(seconds: 10),
          ),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = widget.appState;
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyO, control: true): () {
          if (!appState.isProcessing) appState.pickImage();
        },
        const SingleActivator(LogicalKeyboardKey.keyE, control: true): () {
          if (appState.lines.isNotEmpty && !appState.isProcessing) {
            appState.runExport();
          }
        },
        const SingleActivator(LogicalKeyboardKey.keyR, control: true): () {
          if (appState.imagePath != null && !appState.isProcessing) {
            appState.runScan();
          }
        },
        const SingleActivator(LogicalKeyboardKey.f5): () {
          if (appState.imagePath != null && !appState.isProcessing) {
            appState.runScan();
          }
        },
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: DropArea(
            appState: appState,
            child: Column(
              children: [
                TopMenuBar(appState: appState),
                OcrModelSelector(appState: appState),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final totalWidth =
                          constraints.maxWidth - _sidebarWidth;
                      final minRatio = (_minLeftPx / totalWidth)
                          .clamp(_minRatioAbs, _maxRatio);
                      final effectiveRatio =
                          _leftRatio.clamp(minRatio, _maxRatio);
                      final leftWidth = totalWidth * effectiveRatio;

                      return Row(
                        children: [
                          PagesSidebar(appState: appState),
                          SizedBox(
                            width: leftWidth,
                            child: LeftPane(appState: appState),
                          ),
                          _DraggableDivider(
                            onDrag: (dx) {
                              setState(() {
                                _leftRatio = (effectiveRatio + dx / totalWidth)
                                    .clamp(minRatio, _maxRatio);
                              });
                            },
                          ),
                          Expanded(
                            child: RightPane(appState: appState),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DraggableDivider extends StatefulWidget {
  final void Function(double dx) onDrag;
  const _DraggableDivider({required this.onDrag});

  @override
  State<_DraggableDivider> createState() => _DraggableDividerState();
}

class _DraggableDividerState extends State<_DraggableDivider> {
  bool _hover = false;
  bool _dragging = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = _hover || _dragging;
    return MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (_) => setState(() => _dragging = true),
        onHorizontalDragEnd: (_) => setState(() => _dragging = false),
        onHorizontalDragUpdate: (d) => widget.onDrag(d.delta.dx),
        child: SizedBox(
          width: 8,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              width: active ? 3 : 1,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: active ? theme.colorScheme.primary : theme.dividerColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ),
      ),
    );
  }
}