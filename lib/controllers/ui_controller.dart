// lib/controllers/ui_controller.dart
import 'dart:async';
import 'package:flutter/material.dart';

enum LogLevel { info, success, warning, error }

class LogEntry {
  final String message;
  final LogLevel level;
  final DateTime timestamp;
  LogEntry(this.message, this.level) : timestamp = DateTime.now();
}

/// Tema, opzioni globali, log e stato collapse.
class UiController extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.dark;
  ThemeMode get themeMode => _themeMode;
  void toggleTheme() {
    _themeMode =
        _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  String _fontFamily = 'Lora';
  String get fontFamily => _fontFamily;
  void setFontFamily(String f) {
    _fontFamily = f;
    notifyListeners();
  }

  double _marginSize = 40;
  double get marginSize => _marginSize;
  void setMarginSize(double m) {
    _marginSize = m;
    notifyListeners();
  }

  bool _pageBorder = false;
  bool get pageBorder => _pageBorder;
  void setPageBorder(bool v) {
    _pageBorder = v;
    notifyListeners();
  }

  String _layoutPreset = 'original';
  String get layoutPreset => _layoutPreset;
  void setLayoutPreset(String v) {
    _layoutPreset = v;
    notifyListeners();
  }

  bool _logExpanded = false;
  bool get logExpanded => _logExpanded;
  void toggleLogExpanded() {
    _logExpanded = !_logExpanded;
    notifyListeners();
  }

  LogLevel? _logFilter;
  LogLevel? get logFilter => _logFilter;
  void setLogFilter(LogLevel? l) {
    _logFilter = l;
    notifyListeners();
  }

  final List<LogEntry> _logs = [];
  List<LogEntry> get logs => _logs;

  List<LogEntry> get filteredLogs {
    final f = _logFilter;
    if (f == null) return _logs;
    if (f == LogLevel.warning) {
      return _logs
          .where((e) =>
              e.level == LogLevel.warning || e.level == LogLevel.error)
          .toList();
    }
    if (f == LogLevel.error) {
      return _logs.where((e) => e.level == LogLevel.error).toList();
    }
    return _logs;
  }

  void addLog(String message, {LogLevel level = LogLevel.info}) {
    final entry = LogEntry(message, level);
    _logs.add(entry);
    notifyListeners();
    Timer(const Duration(seconds: 8), () {
      if (_logs.remove(entry)) notifyListeners();
    });
  }

  void clearLogs() {
    _logs.clear();
    notifyListeners();
  }

  bool _summaryExpanded = true;
  bool get summaryExpanded => _summaryExpanded;
  void toggleSummaryExpanded() {
    _summaryExpanded = !_summaryExpanded;
    notifyListeners();
  }
}