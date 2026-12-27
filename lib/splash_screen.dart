// lib/splash_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_langdetect/flutter_langdetect.dart' as langdetect;
import 'app_state.dart';
import 'home_screen.dart';
import 'model_manager.dart';
import 'ocr_service.dart';
import 'theme.dart';
import 'widgets/shimmer_progress_bar.dart';

class SplashScreen extends StatefulWidget {
  final AppState appState;
  const SplashScreen({super.key, required this.appState});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  double _progress = 0.0;
  String _message = 'Avvio...';
  String? _error;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    if (mounted) setState(() => _error = null);
    try {
      _updateProgress(0.05, 'Inizializzazione rilevamento lingua...');
      await langdetect.initLangDetect();

      _updateProgress(0.15, 'Verifica modelli OCR...');
      final models = ModelManager();
      await models.ensureBaseModels(
        onProgress: (v, msg) {
          _updateProgress(0.15 + v * 0.65, msg);
        },
      );

      _updateProgress(0.85, 'Caricamento modelli OCR...');
      final ocr = OcrService();
      await ocr.initialize();

      _updateProgress(0.95, 'Preparazione interfaccia...');
      await Future.delayed(const Duration(milliseconds: 200));

      _updateProgress(1.0, 'Pronto');

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => HomeScreen(appState: widget.appState),
          ),
        );
      }
    } catch (e) {
      debugPrint('[Splash] Init failed: $e');
      if (mounted) {
        setState(() {
          _error = e.toString();
          _message = 'Errore di inizializzazione';
          _progress = 0;
        });
      }
    }
  }

  void _updateProgress(double value, String message) {
    if (!mounted) return;
    setState(() {
      _progress = value;
      _message = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 64),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/icons/logo_splash.png',
                width: 120,
                height: 120,
              ),
              const SizedBox(height: 24),
              Text(
                'Optical Recognition Pro',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 48),
              if (_error == null) ...[
                ShimmerProgressBar(
                  value: _progress,
                  color: theme.colorScheme.primary,
                  highlight: Colors.white.withOpacity(0.7),
                  height: 8,
                ),
                const SizedBox(height: 12),
                Text(
                  _message,
                  style: theme.textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  '${(_progress * 100).toStringAsFixed(0)}%',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ] else ...[
                Icon(Icons.error_outline,
                    size: 48, color: theme.colorScheme.error),
                const SizedBox(height: 16),
                Text(
                  _error!,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: theme.colorScheme.error),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _initializeApp,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Riprova'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}