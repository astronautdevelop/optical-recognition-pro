// lib/widgets/left_pane.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../app_state.dart';
import 'log_panel.dart';

class LeftPane extends StatelessWidget {
  final AppState appState;
  const LeftPane({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _InteractiveImagePreview(appState: appState)),
                const SizedBox(width: 12),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final avail = constraints.maxHeight;
                      if (avail < 400) {
                        // Finestra molto bassa: solo opzioni
                        return _OptionsPanel(appState: appState);
                      }
                      final optH = (avail * 0.45).clamp(200.0, 500.0);
                      return Column(
                        children: [
                          Expanded(
                              child: _ImageSlotsPanel(appState: appState)),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: optH,
                            child: _OptionsPanel(appState: appState),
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
        LogPanel(appState: appState),
      ],
    );
  }
}

class _InteractiveImagePreview extends StatefulWidget {
  final AppState appState;
  const _InteractiveImagePreview({required this.appState});

  @override
  State<_InteractiveImagePreview> createState() =>
      _InteractiveImagePreviewState();
}

class _InteractiveImagePreviewState extends State<_InteractiveImagePreview> {
  double _imgW = 0;
  double _imgH = 0;
  String? _loadedPath;
  Offset? _dragStart;
  Rect? _currentDrag;

  @override
  void initState() {
    super.initState();
    _tryLoadImage();
  }

  @override
  void didUpdateWidget(covariant _InteractiveImagePreview old) {
    super.didUpdateWidget(old);
    _tryLoadImage();
  }

  Future<void> _tryLoadImage() async {
    final path = widget.appState.imagePath;
    if (path == _loadedPath) return;
    _loadedPath = path;

    if (path == null) {
      if (mounted) {
        setState(() {
          _imgW = 0;
          _imgH = 0;
        });
      }
      return;
    }

    if (mounted) {
      setState(() {
        _imgW = 0;
        _imgH = 0;
      });
    }

    try {
      final bytes = await File(path).readAsBytes();
      final ui.Codec codec = await ui.instantiateImageCodec(bytes);
      final ui.FrameInfo frame = await codec.getNextFrame();
      final w = frame.image.width.toDouble();
      final h = frame.image.height.toDouble();
      frame.image.dispose();
      codec.dispose();

      if (!mounted) return;
      if (_loadedPath != path) return;
      setState(() {
        _imgW = w;
        _imgH = h;
      });
    } catch (e, st) {
      debugPrint('Image preview load error: $e\n$st');
    }
  }

  Size _fitSize(double iw, double ih, Size avail) {
    final scale = math.min(avail.width / iw, avail.height / ih);
    return Size(iw * scale, ih * scale);
  }

  @override
  Widget build(BuildContext context) {
    final appState = widget.appState;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Anteprima documento',
                    style: Theme.of(context).textTheme.titleSmall),
                const Spacer(),
                if (appState.imagePath != null) ...[
                  TextButton.icon(
                    icon: Icon(
                        appState.drawMode ? Icons.close : Icons.crop_free,
                        size: 16),
                    label: Text(
                      appState.drawMode ? 'Esci' : 'Disegna',
                      style: const TextStyle(fontSize: 12),
                    ),
                    onPressed: appState.toggleDrawMode,
                  ),
                  if (appState.manualImageRects.isNotEmpty)
                    TextButton.icon(
                      icon: const Icon(Icons.clear, size: 16),
                      label: const Text('Pulisci',
                          style: TextStyle(fontSize: 12)),
                      onPressed: appState.clearManualImageRects,
                    ),
                ],
              ],
            ),
            if (appState.drawMode)
              const Padding(
                padding: EdgeInsets.only(bottom: 6),
                child: Text(
                  'Trascina sull\'immagine per selezionare un\'area da estrarre come immagine.',
                  style: TextStyle(fontSize: 11, color: Colors.blue),
                ),
              ),
            const SizedBox(height: 8),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? const Color(0xFF1A1612)
                      : const Color(0xFFF0EAE0),
                  borderRadius: BorderRadius.circular(6),
                ),
                padding: const EdgeInsets.all(8),
                child: appState.imagePath == null
                    ? const Center(
                        child: Text(
                          'Nessuna immagine selezionata\nUsa "Apri documento"',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      )
                    : _imgW == 0
                        ? const Center(child: Text('Caricamento...'))
                        : _buildInteractiveImage(appState),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInteractiveImage(AppState appState) {
    return LayoutBuilder(builder: (context, constraints) {
      final avail = Size(constraints.maxWidth, constraints.maxHeight);
      final display = _fitSize(_imgW, _imgH, avail);
      final offsetX = (avail.width - display.width) / 2;
      final offsetY = (avail.height - display.height) / 2;

      Offset toImg(Offset local) {
        final x = (local.dx - offsetX) * _imgW / display.width;
        final y = (local.dy - offsetY) * _imgH / display.height;
        return Offset(x, y);
      }

      return Listener(
        onPointerDown: appState.drawMode
            ? (e) {
                setState(() => _dragStart = toImg(e.localPosition));
              }
            : null,
        onPointerMove: appState.drawMode
            ? (e) {
                if (_dragStart == null) return;
                setState(() {
                  _currentDrag =
                      Rect.fromPoints(_dragStart!, toImg(e.localPosition));
                });
              }
            : null,
        onPointerUp: appState.drawMode
            ? (e) {
                if (_currentDrag != null &&
                    _currentDrag!.width > 20 &&
                    _currentDrag!.height > 20) {
                  appState.addManualImageRect(_currentDrag!);
                }
                setState(() {
                  _dragStart = null;
                  _currentDrag = null;
                });
              }
            : null,
        child: Stack(
          children: [
            Positioned(
              left: offsetX,
              top: offsetY,
              width: display.width,
              height: display.height,
              child: Image.file(
                File(appState.imagePath!),
                fit: BoxFit.fill,
              ),
            ),
            ...appState.manualImageRects.asMap().entries.map((e) {
              final idx = e.key;
              final r = e.value;
              return Positioned(
                left: offsetX + r.left * display.width / _imgW,
                top: offsetY + r.top * display.height / _imgH,
                width: r.width * display.width / _imgW,
                height: r.height * display.height / _imgH,
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.green, width: 2),
                    color: Colors.green.withOpacity(0.15),
                  ),
                  child: Align(
                    alignment: Alignment.topRight,
                    child: GestureDetector(
                      onTap: () => appState.removeManualImageRect(idx),
                      child: Container(
                        color: Colors.green,
                        padding: const EdgeInsets.all(2),
                        child: const Icon(Icons.close,
                            size: 12, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              );
            }),
            if (_currentDrag != null)
              Positioned(
                left: offsetX + _currentDrag!.left * display.width / _imgW,
                top: offsetY + _currentDrag!.top * display.height / _imgH,
                width: _currentDrag!.width * display.width / _imgW,
                height: _currentDrag!.height * display.height / _imgH,
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.blue, width: 2),
                    color: Colors.blue.withOpacity(0.15),
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }
}

class _ImageSlotsPanel extends StatelessWidget {
  final AppState appState;
  const _ImageSlotsPanel({required this.appState});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Immagini rilevate',
                    style: Theme.of(context).textTheme.titleSmall),
                const Spacer(),
                if (appState.detectedImages.isNotEmpty)
                  Text(
                    '${appState.detectedImages.where((i) => i.included).length}/${appState.detectedImages.length} incluse',
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: appState.imagePath == null
                  ? const Center(
                      child: Text('Carica un documento',
                          style: TextStyle(color: Colors.grey)))
                  : appState.detectedImages.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(8),
                            child: Text(
                              'Nessuna immagine rilevata.\n'
                              'Usa "Disegna" sull\'anteprima per selezionare manualmente.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: Colors.grey, fontSize: 12),
                            ),
                          ),
                        )
                      : ListView.builder(
                          itemCount: appState.detectedImages.length,
                          itemBuilder: (context, i) {
                            final img = appState.detectedImages[i];
                            return _ImageSlotTile(
                              image: img,
                              index: i,
                              onToggle: () =>
                                  appState.toggleImageInclusion(i),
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

class _ImageSlotTile extends StatelessWidget {
  final dynamic image;
  final int index;
  final VoidCallback onToggle;
  const _ImageSlotTile({
    required this.image,
    required this.index,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final included = image.included as bool;
    final cropPath = image.cropPath as String?;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              border: Border.all(
                color: included
                    ? Theme.of(context).colorScheme.primary
                    : Colors.grey.withOpacity(0.4),
                width: included ? 2 : 1,
              ),
              borderRadius: BorderRadius.circular(4),
            ),
            clipBehavior: Clip.antiAlias,
            child: cropPath != null && File(cropPath).existsSync()
                ? Image.file(File(cropPath), fit: BoxFit.cover)
                : const Icon(Icons.image_not_supported, color: Colors.grey),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Immagine ${index + 1}',
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
                Text(
                  '${image.width.toInt()}×${image.height.toInt()} px',
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ],
            ),
          ),
          Checkbox(
            value: included,
            onChanged: (_) => onToggle(),
          ),
        ],
      ),
    );
  }
}

class _OptionsPanel extends StatelessWidget {
  final AppState appState;
  const _OptionsPanel({required this.appState});

  static const List<String> _fonts = [
    'Lora',
    'Source Serif 4',
    'Segoe UI',
    'Arial',
    'Calibri',
    'Times New Roman',
    'Georgia',
    'Courier New',
    'Verdana',
  ];

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Opzioni impaginazione',
                  style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 12),
              const Text('Font', style: TextStyle(fontSize: 12)),
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                value: appState.fontFamily,
                isExpanded: true,
                items: _fonts
                    .map((f) => DropdownMenuItem(
                          value: f,
                          child: Text(f, overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) appState.setFontFamily(v);
                },
              ),
              const SizedBox(height: 12),
              const Text('Impaginazione', style: TextStyle(fontSize: 12)),
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                value: appState.layoutPreset,
                isExpanded: true,
                items: const [
                  DropdownMenuItem(
                      value: 'original',
                      child: Text('Originale (dalla scansione)',
                          overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: '1', child: Text('1 colonna')),
                  DropdownMenuItem(value: '2', child: Text('2 colonne')),
                  DropdownMenuItem(value: '3', child: Text('3 colonne')),
                ],
                onChanged: (v) {
                  if (v != null) appState.setLayoutPreset(v);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(
                    child: Text('Contorno pagina',
                        style: TextStyle(fontSize: 12)),
                  ),
                  Switch(
                    value: appState.pageBorder,
                    onChanged: appState.setPageBorder,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Text('Bordo (px)', style: TextStyle(fontSize: 12)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Slider(
                      value: appState.marginSize,
                      min: 20,
                      max: 120,
                      divisions: 10,
                      label: appState.marginSize.toInt().toString(),
                      onChanged: appState.setMarginSize,
                    ),
                  ),
                  SizedBox(
                    width: 32,
                    child: Text(
                      '${appState.marginSize.toInt()}',
                      style: const TextStyle(fontSize: 12),
                      textAlign: TextAlign.right,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}