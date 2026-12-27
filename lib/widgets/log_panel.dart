// lib/widgets/log_panel.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_state.dart';

class LogPanel extends StatelessWidget {
  final AppState appState;
  const LogPanel({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final expanded = appState.logExpanded;
    final filtered = appState.filteredLogs;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      height: expanded ? 220 : 40,
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1612) : const Color(0xFFEFE8DC),
        border: Border(top: BorderSide(color: theme.dividerColor)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: appState.toggleLogExpanded,
            child: SizedBox(
              height: 34,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Icon(
                      expanded
                          ? Icons.keyboard_arrow_down
                          : Icons.keyboard_arrow_right,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Log',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (filtered.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${filtered.length}',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    const Spacer(),
                    if (expanded) _LogFilterDropdown(appState: appState),
                    const SizedBox(width: 4),
                    if (expanded)
                      IconButton(
                        icon: const Icon(Icons.copy, size: 16),
                        tooltip: 'Copia log negli appunti',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: filtered.isEmpty
                            ? null
                            : () {
                                final text = filtered
                                    .map((l) =>
                                        '[${l.level.name.toUpperCase()}] ${l.message}')
                                    .join('\n');
                                Clipboard.setData(ClipboardData(text: text));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content:
                                        Text('Log copiati negli appunti'),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              },
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (expanded) const Divider(height: 1),
          if (expanded)
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        appState.logs.isEmpty
                            ? 'Nessun log'
                            : 'Nessun log con il filtro attivo',
                        style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurfaceVariant),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      itemCount: filtered.length,
                      itemBuilder: (context, i) {
                        final log = filtered[filtered.length - 1 - i];
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            children: [
                              Icon(_icon(log.level),
                                  size: 14, color: _color(log.level)),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  log.message,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: _color(log.level),
                                  ),
                                  overflow: TextOverflow.ellipsis,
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
  }

  IconData _icon(LogLevel l) {
    switch (l) {
      case LogLevel.success:
        return Icons.check_circle_outline;
      case LogLevel.warning:
        return Icons.warning_amber_outlined;
      case LogLevel.error:
        return Icons.error_outline;
      case LogLevel.info:
        return Icons.info_outline;
    }
  }

  Color _color(LogLevel l) {
    switch (l) {
      case LogLevel.success:
        return Colors.green.shade600;
      case LogLevel.warning:
        return Colors.orange.shade700;
      case LogLevel.error:
        return Colors.red.shade600;
      case LogLevel.info:
        return Colors.blueGrey.shade400;
    }
  }
}

class _LogFilterDropdown extends StatelessWidget {
  final AppState appState;
  const _LogFilterDropdown({required this.appState});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DropdownButtonHideUnderline(
      child: DropdownButton<LogLevel?>(
        value: appState.logFilter,
        isDense: true,
        style: TextStyle(
          fontSize: 11,
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
        ),
        iconSize: 16,
        padding: EdgeInsets.zero,
        items: const [
          DropdownMenuItem<LogLevel?>(
            value: null,
            child: Text('Tutto', style: TextStyle(fontSize: 11)),
          ),
          DropdownMenuItem<LogLevel?>(
            value: LogLevel.warning,
            child: Text('Avvisi+Errori', style: TextStyle(fontSize: 11)),
          ),
          DropdownMenuItem<LogLevel?>(
            value: LogLevel.error,
            child: Text('Solo errori', style: TextStyle(fontSize: 11)),
          ),
        ],
        onChanged: appState.setLogFilter,
      ),
    );
  }
}