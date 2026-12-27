// lib/widgets/ocr_model_selector.dart
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../model_manager.dart';
import '../ocr_models.dart';

class OcrModelSelector extends StatefulWidget {
  final AppState appState;
  const OcrModelSelector({super.key, required this.appState});

  @override
  State<OcrModelSelector> createState() => _OcrModelSelectorState();
}

class _OcrModelSelectorState extends State<OcrModelSelector> {
  Set<String> _downloadedOptional = {};
  bool _loading = true;
  bool _downloading = false;
  double _downloadProgress = 0;
  String _downloadMessage = '';

  // `medium` è ridondante con `auto` (stesso modello ONNX) → nascosto.
  static const List<OcrModel> _visibleModels = [
    OcrModel.auto,
    OcrModel.arabic,
    OcrModel.cyrillic,
  ];

  @override
  void initState() {
    super.initState();
    _refreshAvailability();
  }

  Future<void> _refreshAvailability() async {
    final models = ModelManager();
    final available = await models.availableOptionalModels();
    if (!mounted) return;
    setState(() {
      _downloadedOptional = available;
      _loading = false;
    });
  }

  bool _isModelAvailable(OcrModel model) {
    if (model == OcrModel.auto) return true;
    final key = ModelManager().optionalKeyForModel(model);
    if (key == null) return false;
    return _downloadedOptional.contains(key);
  }

  Future<void> _onModelSelected(OcrModel? model) async {
    if (model == null || widget.appState.isProcessing || _downloading) return;
    if (_isModelAvailable(model)) {
      widget.appState.setOcrModel(model);
      return;
    }

    final key = ModelManager().optionalKeyForModel(model);
    if (key == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Scarica ${model.label}?'),
        content: Text(
          'Il modello ${model.label} non è ancora stato scaricato (~8 MB).\n'
          'Vuoi scaricarlo ora?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Scarica'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _downloading = true;
      _downloadProgress = 0;
      _downloadMessage = 'Avvio download...';
    });

    try {
      await ModelManager().ensureOptional(
        key,
        onProgress: (v, msg) {
          if (!mounted) return;
          setState(() {
            _downloadProgress = v < 0 ? 0 : v;
            _downloadMessage = msg;
          });
        },
      );
      await _refreshAvailability();
      if (mounted) {
        widget.appState.setOcrModel(model);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Modello ${model.label} scaricato'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Download fallito: $e'),
            duration: const Duration(seconds: 6),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _downloading = false;
          _downloadProgress = 0;
          _downloadMessage = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final appState = widget.appState;
    final isDisabled = appState.isProcessing || _downloading;

    // Normalizza medium → auto per la UI (medium è nascosto).
    final rawModel = appState.ocrModel;
    final displayModel =
        rawModel == OcrModel.medium ? OcrModel.auto : rawModel;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor, width: 1),
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.document_scanner_outlined,
              size: 14, color: scheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(
            'Modello OCR:',
            style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(width: 8),
          if (_loading)
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            DropdownButton<OcrModel>(
              value: displayModel,
              isDense: true,
              underline: const SizedBox.shrink(),
              onChanged: isDisabled ? null : _onModelSelected,
              items: _visibleModels.map((m) {
                final available = _isModelAvailable(m);
                return DropdownMenuItem<OcrModel>(
                  value: m,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(m.label, style: const TextStyle(fontSize: 12)),
                      if (!available) ...[
                        const SizedBox(width: 6),
                        Icon(Icons.download_for_offline_outlined,
                            size: 14, color: scheme.primary),
                      ],
                    ],
                  ),
                );
              }).toList(),
            ),
          const Spacer(),
          if (_downloading)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: LinearProgressIndicator(
                        value:
                            _downloadProgress > 0 ? _downloadProgress : null,
                        minHeight: 4,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _downloadMessage,
                      style: TextStyle(
                        fontSize: 10,
                        color: scheme.onSurfaceVariant,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            )
          else if (displayModel != OcrModel.auto)
            Text(
              'Riavvia scansione dopo il cambio',
              style: TextStyle(
                fontSize: 10,
                fontStyle: FontStyle.italic,
                color: scheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}