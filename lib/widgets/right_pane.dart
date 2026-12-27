// lib/widgets/right_pane.dart
import 'dart:io';
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../document_model.dart';
import '../theme.dart';

class RightPane extends StatelessWidget {
  final AppState appState;
  const RightPane({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(child: _DocumentView(appState: appState)),
        _BottomControls(appState: appState),
      ],
    );
  }
}

class _DocumentView extends StatefulWidget {
  final AppState appState;
  const _DocumentView({required this.appState});

  @override
  State<_DocumentView> createState() => _DocumentViewState();
}

class _DocumentViewState extends State<_DocumentView> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  int _currentMatchIndex = 0;
  int _totalMatches = 0;
  List<int> _matchLineIndices = [];

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _DocumentView old) {
    super.didUpdateWidget(old);
    if (_searchQuery.isNotEmpty) {
      _recomputeMatches();
      if (_totalMatches == 0 || _currentMatchIndex >= _totalMatches) {
        _currentMatchIndex = 0;
      }
    }
  }

  void _updateSearch(String query) {
    setState(() {
      _searchQuery = query.trim();
      _recomputeMatches();
      _currentMatchIndex = 0;
    });
    if (_totalMatches > 0) _scrollToCurrentMatch();
  }

  void _recomputeMatches() {
    _matchLineIndices.clear();
    if (_searchQuery.isEmpty) {
      _totalMatches = 0;
      return;
    }
    final all = widget.appState.lines;
    for (int i = 0; i < all.length; i++) {
      final count = _findWordMatches(all[i].text, _searchQuery).length;
      for (int k = 0; k < count; k++) {
        _matchLineIndices.add(i);
      }
    }
    _totalMatches = _matchLineIndices.length;
  }

  void _nextMatch() {
    if (_totalMatches == 0) return;
    setState(() {
      _currentMatchIndex = (_currentMatchIndex + 1) % _totalMatches;
    });
    _scrollToCurrentMatch();
  }

  void _prevMatch() {
    if (_totalMatches == 0) return;
    setState(() {
      _currentMatchIndex =
          (_currentMatchIndex - 1 + _totalMatches) % _totalMatches;
    });
    _scrollToCurrentMatch();
  }

  void _scrollToCurrentMatch() {
    if (_totalMatches == 0 || _currentMatchIndex >= _matchLineIndices.length) {
      return;
    }
    final lineIdx = _matchLineIndices[_currentMatchIndex];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final max = _scrollController.position.maxScrollExtent;
      if (max <= 0) return;
      final total = widget.appState.lines.length;
      if (total == 0) return;
      final target = (max * lineIdx / total).clamp(0.0, max);
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      );
    });
  }

  List<int> _findWordMatches(String text, String query) {
    final indices = <int>[];
    if (query.isEmpty) return indices;
    final lower = text.toLowerCase();
    final lowerQuery = query.toLowerCase();
    int pos = 0;
    final queryStartsLetter = _isLetterChar(lowerQuery[0]);
    final queryEndsLetter = _isLetterChar(lowerQuery[lowerQuery.length - 1]);
    while (pos <= lower.length - lowerQuery.length) {
      final idx = lower.indexOf(lowerQuery, pos);
      if (idx == -1) break;
      bool leftOk = true;
      bool rightOk = true;
      if (queryStartsLetter && idx > 0) {
        leftOk = !_isLetterChar(lower[idx - 1]);
      }
      final endIdx = idx + lowerQuery.length;
      if (queryEndsLetter && endIdx < lower.length) {
        rightOk = !_isLetterChar(lower[endIdx]);
      }
      if (leftOk && rightOk) indices.add(idx);
      pos = idx + 1;
    }
    return indices;
  }

  bool _isLetterChar(String c) {
    final code = c.codeUnitAt(0);
    if (code >= 65 && code <= 90) return true;
    if (code >= 97 && code <= 122) return true;
    const accented = [
      0x00C0, 0x00C8, 0x00CC, 0x00D2, 0x00D9,
      0x00E0, 0x00E8, 0x00EC, 0x00F2, 0x00F9,
    ];
    return accented.contains(code);
  }

  @override
  Widget build(BuildContext context) {
    final appState = widget.appState;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Cerca nel documento...',
                  prefixIcon: const Icon(Icons.search, size: 18),
                  suffixIcon: _searchQuery.isEmpty
                      ? null
                      : _buildSearchSuffix(context),
                ),
                onChanged: _updateSearch,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Text('Documento generato',
                      style: theme.textTheme.titleSmall),
                  const Spacer(),
                  Text(
                    _statsText(appState),
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: appState.lines.isEmpty
                  ? _EmptyState()
                  : Scrollbar(
                      controller: _scrollController,
                      thumbVisibility: true,
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        child: _RenderedDocument(
                          appState: appState,
                          searchQuery: _searchQuery,
                          findMatches: _findWordMatches,
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchSuffix(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final noMatches = _totalMatches == 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            noMatches ? '0/0' : '${_currentMatchIndex + 1}/$_totalMatches',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: noMatches ? scheme.error : scheme.onSurfaceVariant,
            ),
          ),
        ),
        _SearchIconBtn(
          icon: Icons.keyboard_arrow_up,
          tooltip: 'Match precedente',
          onPressed: noMatches ? null : _prevMatch,
        ),
        _SearchIconBtn(
          icon: Icons.keyboard_arrow_down,
          tooltip: 'Match successivo',
          onPressed: noMatches ? null : _nextMatch,
        ),
        _SearchIconBtn(
          icon: Icons.clear,
          tooltip: 'Cancella ricerca',
          onPressed: () {
            _searchController.clear();
            _updateSearch('');
          },
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  String _statsText(AppState appState) {
    final totalPages = appState.pages.length;
    final current = appState.currentPage;
    final count = current.lines.length;
    final totalWords = current.lines.fold<int>(0, (s, l) {
      final trimmed = l.text.trim();
      if (trimmed.isEmpty) return s;
      return s + trimmed.split(RegExp(r'\s+')).length;
    });
    final imgCount =
        current.detectedImages.where((i) => i.included).length;
    final imgText = imgCount > 0 ? ' · $imgCount img' : '';

    if (totalPages > 1) {
      return 'Pag. ${appState.currentPageIndex + 1}/$totalPages · $count par. · $totalWords parole$imgText';
    }
    final label = count == 1 ? 'paragrafo' : 'paragrafi';
    final colsText = appState.layoutPreset == 'original'
        ? '${appState.detectedColumns} col.'
        : '${appState.layoutPreset} col.';
    return '$count $label · $totalWords parole · $colsText$imgText';
  }
}

class _SearchIconBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  const _SearchIconBtn({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(
            icon,
            size: 18,
            color: onPressed == null
                ? scheme.onSurfaceVariant.withOpacity(0.4)
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.article_outlined, size: 48, color: scheme.outlineVariant),
          const SizedBox(height: 12),
          Text(
            'Avvia la scansione per vedere il documento',
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _RenderedDocument extends StatelessWidget {
  final AppState appState;
  final String searchQuery;
  final List<int> Function(String, String) findMatches;

  const _RenderedDocument({
    required this.appState,
    required this.searchQuery,
    required this.findMatches,
  });

  @override
  Widget build(BuildContext context) {
    final inner = _buildInnerContent(context);
    return _applyBorderAndMargin(context, inner);
  }

  Widget _applyBorderAndMargin(BuildContext context, Widget content) {
    final scheme = Theme.of(context).colorScheme;
    Widget result = SizedBox(width: double.infinity, child: content);
    if (appState.pageBorder) {
      result = Container(
        padding: EdgeInsets.all(appState.marginSize),
        decoration: BoxDecoration(
          border:
              Border.all(color: scheme.onSurface.withOpacity(0.6), width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 12,
              spreadRadius: 1,
            ),
          ],
          borderRadius: BorderRadius.circular(4),
        ),
        child: result,
      );
    } else if (appState.marginSize > 0) {
      result = Padding(
        padding: EdgeInsets.all(appState.marginSize),
        child: result,
      );
    }
    return result;
  }

  Widget _buildInnerContent(BuildContext context) {
    final isOriginal = appState.layoutPreset == 'original';
    final presetCols =
        (appState.layoutPreset == '2' || appState.layoutPreset == '3')
            ? int.parse(appState.layoutPreset)
            : 0;

    final includedImages =
        appState.detectedImages.where((i) => i.included).toList();

    final summary = appState.summary;
    final summaryWidget = (summary != null && summary.trim().isNotEmpty)
        ? _SummaryBox(appState: appState, text: summary)
        : null;

    final isRtl = appState.currentLanguage == 'ar' ||
        appState.currentLanguage == 'he' ||
        appState.currentLanguage == 'fa';

    Widget content;
    if (isOriginal && appState.detectedColumns == 2) {
      final leftImgs = <DetectedImage>[];
      final rightImgs = <DetectedImage>[];
      if (appState.columnBoundaryX > 0) {
        for (final img in includedImages) {
          final cx = img.x + img.width / 2;
          if (cx < appState.columnBoundaryX) {
            leftImgs.add(img);
          } else {
            rightImgs.add(img);
          }
        }
      } else {
        leftImgs.addAll(includedImages);
      }

      final leftItems = <_RenderItem>[];
      for (final l in appState.leftLines) {
        leftItems.add(_RenderItem(y: l.y, line: l));
      }
      for (final img in leftImgs) {
        leftItems.add(_RenderItem(y: img.y, image: img));
      }
      leftItems.sort((a, b) => a.y.compareTo(b.y));

      final rightItems = <_RenderItem>[];
      for (final l in appState.rightLines) {
        rightItems.add(_RenderItem(y: l.y, line: l));
      }
      for (final img in rightImgs) {
        rightItems.add(_RenderItem(y: img.y, image: img));
      }
      rightItems.sort((a, b) => a.y.compareTo(b.y));

      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (summaryWidget != null) ...[
            summaryWidget,
            const SizedBox(height: 16),
          ],
          ..._renderLines(context, appState.spanLines),
          if (appState.spanLines.isNotEmpty) const SizedBox(height: 12),
          _buildColumnsStack(context, [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children:
                  leftItems.map((it) => _renderItem(context, it)).toList(),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children:
                  rightItems.map((it) => _renderItem(context, it)).toList(),
            ),
          ]),
        ],
      );
    } else if (presetCols > 1) {
      final allLines = [
        ...appState.spanLines,
        ...appState.leftLines,
        ...appState.rightLines,
      ];
      final items = <_RenderItem>[];
      for (final l in allLines) {
        items.add(_RenderItem(y: l.y, line: l));
      }
      for (final img in includedImages) {
        items.add(_RenderItem(y: img.y, image: img));
      }
      items.sort((a, b) => a.y.compareTo(b.y));

      final columns = _splitItemsIntoColumns(items, presetCols);
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (summaryWidget != null) ...[
            summaryWidget,
            const SizedBox(height: 16),
          ],
          _buildColumnsStack(
            context,
            [
              for (final col in columns)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: col.map((it) => _renderItem(context, it)).toList(),
                ),
            ],
          ),
        ],
      );
    } else {
      final allLines = [
        ...appState.spanLines,
        ...appState.leftLines,
        ...appState.rightLines,
      ];
      final items = <_RenderItem>[];
      for (final l in allLines) {
        items.add(_RenderItem(y: l.y, line: l));
      }
      for (final img in includedImages) {
        items.add(_RenderItem(y: img.y, image: img));
      }
      items.sort((a, b) => a.y.compareTo(b.y));

      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (summaryWidget != null) ...[
            summaryWidget,
            const SizedBox(height: 16),
          ],
          ...items.map((it) => _renderItem(context, it)).toList(),
        ],
      );
    }

    if (isRtl) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: content,
      );
    }
    return content;
  }

  Widget _buildColumnsStack(BuildContext context, List<Widget> columns) {
    final dividerColor = Colors.grey.withOpacity(0.4);
    return ClipRect(
      child: Stack(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (int i = 0; i < columns.length; i++) ...[
                Expanded(child: columns[i]),
                if (i < columns.length - 1) const SizedBox(width: 24),
              ],
            ],
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int i = 0; i < columns.length; i++) ...[
                    const Expanded(child: SizedBox()),
                    if (i < columns.length - 1)
                      VerticalDivider(
                        width: 24,
                        thickness: 1,
                        color: dividerColor,
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _renderItem(BuildContext context, _RenderItem it) {
    if (it.line != null) return _buildLineWidget(context, it.line!);
    if (it.image != null) return _buildImageWidget(it.image!);
    return const SizedBox.shrink();
  }

  Widget _buildImageWidget(DetectedImage img) {
    if (img.cropPath == null || !File(img.cropPath!).existsSync()) {
      return const SizedBox.shrink();
    }
    if (img.width <= 0 || img.height <= 0) {
      return const SizedBox.shrink();
    }
    final aspect = img.width / img.height;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 400),
          child: AspectRatio(
            aspectRatio: aspect,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Image.file(
                File(img.cropPath!),
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLineWidget(BuildContext context, GroupedLine l) {
    final isParagraph = l.headingLevel == 0;
    final inkColor = Theme.of(context).colorScheme.onSurface;
    final fontSize = l.headingLevel == 2
        ? 20.0
        : l.headingLevel == 3
            ? 16.0
            : 14.0;
    final weight = l.headingLevel > 0 ? FontWeight.w700 : FontWeight.w400;

    final style = documentBodyStyle(
      preferredFamily: appState.fontFamily,
      fontSize: fontSize,
      weight: weight,
      color: inkColor,
    );

    return Padding(
      padding: EdgeInsets.only(
        top: l.headingLevel > 0 ? 14 : 0,
        bottom: l.headingLevel > 0 ? 6 : 10,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onDoubleTapDown: (details) {
              final word = _wordAtPosition(
                context,
                l.text,
                style,
                details.localPosition,
                constraints.maxWidth,
                justify: isParagraph,
              );
              if (word != null) {
                _showLearnWordDialog(context, word);
              }
            },
            child: _buildHighlightedText(l.text, style, justify: isParagraph),
          );
        },
      ),
    );
  }

  String? _wordAtPosition(
    BuildContext context,
    String text,
    TextStyle style,
    Offset localPos,
    double maxWidth, {
    bool justify = false,
  }) {
    if (text.isEmpty || maxWidth <= 0) return null;

    final spans = <InlineSpan>[];
    final matches =
        searchQuery.isEmpty ? <int>[] : findMatches(text, searchQuery);
    if (matches.isEmpty) {
      spans.add(TextSpan(text: text));
    } else {
      int cursor = 0;
      for (final idx in matches) {
        if (idx > cursor) {
          spans.add(TextSpan(text: text.substring(cursor, idx)));
        }
        spans.add(TextSpan(
          text: text.substring(idx, idx + searchQuery.length),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ));
        cursor = idx + searchQuery.length;
      }
      if (cursor < text.length) {
        spans.add(TextSpan(text: text.substring(cursor)));
      }
    }

    final painter = TextPainter(
      text: TextSpan(children: spans, style: style),
      textDirection: Directionality.of(context),
      textAlign: justify ? TextAlign.justify : TextAlign.start,
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
      maxLines: null,
    );
    painter.layout(maxWidth: maxWidth);

    final textPos = painter.getPositionForOffset(localPos);
    final letterRegex = RegExp(r'\p{L}', unicode: true);

    try {
      final wordRange = painter.getWordBoundary(textPos);
      if (wordRange.start < wordRange.end) {
        final candidate = text.substring(wordRange.start, wordRange.end);
        if (letterRegex.hasMatch(candidate)) {
          return candidate;
        }
      }
    } catch (_) {}

    final offset = textPos.offset;
    if (offset < text.length && letterRegex.hasMatch(text[offset])) {
      return _extractWordAt(text, offset);
    }
    if (offset > 0 && letterRegex.hasMatch(text[offset - 1])) {
      return _extractWordAt(text, offset - 1);
    }
    return null;
  }

  String _extractWordAt(String text, int charIndex) {
    final letterRegex = RegExp(r'\p{L}', unicode: true);
    int start = charIndex;
    int end = charIndex + 1;
    while (start > 0 && letterRegex.hasMatch(text[start - 1])) {
      start--;
    }
    while (end < text.length && letterRegex.hasMatch(text[end])) {
      end++;
    }
    return text.substring(start, end);
  }

  Future<void> _showLearnWordDialog(BuildContext context, String word) async {
    String value = word.toLowerCase();

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Impara parola'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Aggiungi al dizionario personalizzato. '
              'Verrà usata nelle prossime scansioni.',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: value,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Parola',
                hintText: 'es. peraccendere',
              ),
              onChanged: (v) => value = v,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Impara'),
          ),
        ],
      ),
    );

    final cleaned = value.trim().toLowerCase();
    if (result == true && cleaned.isNotEmpty) {
      await appState.learnWord(cleaned);
    }
  }

  List<Widget> _renderLines(BuildContext context, List<GroupedLine> lines) {
    return lines.map((l) => _buildLineWidget(context, l)).toList();
  }

  List<List<_RenderItem>> _splitItemsIntoColumns(
      List<_RenderItem> items, int n) {
    if (n <= 1 || items.isEmpty) return [items];
    int totalWeight = 0;
    for (final it in items) {
      if (it.line != null) {
        totalWeight += it.line!.text.split(' ').length;
      } else {
        totalWeight += 30;
      }
    }
    final target = totalWeight / n;
    final columns = List.generate(n, (_) => <_RenderItem>[]);
    int col = 0;
    int weightInCol = 0;
    for (final it in items) {
      final w = it.line != null ? it.line!.text.split(' ').length : 30;
      if (col < n - 1 && weightInCol >= target && weightInCol > 0) {
        col++;
        weightInCol = 0;
      }
      columns[col].add(it);
      weightInCol += w;
    }
    return columns;
  }

  Widget _buildHighlightedText(String fullText, TextStyle baseStyle,
      {bool justify = false}) {
    final textAlign = justify ? TextAlign.justify : null;
    if (searchQuery.isEmpty) {
      return Text(fullText, style: baseStyle, textAlign: textAlign);
    }
    final matches = findMatches(fullText, searchQuery);
    if (matches.isEmpty) {
      return Text(fullText, style: baseStyle, textAlign: textAlign);
    }
    final spans = <InlineSpan>[];
    int cursor = 0;
    for (final idx in matches) {
      if (idx > cursor) {
        spans.add(TextSpan(text: fullText.substring(cursor, idx)));
      }
      spans.add(TextSpan(
        text: fullText.substring(idx, idx + searchQuery.length),
        style: const TextStyle(
          color: Colors.black,
          backgroundColor: Color(0xFFFFEB3B),
          fontWeight: FontWeight.bold,
        ),
      ));
      cursor = idx + searchQuery.length;
    }
    if (cursor < fullText.length) {
      spans.add(TextSpan(text: fullText.substring(cursor)));
    }
    return Text.rich(
      TextSpan(children: spans),
      style: baseStyle,
      textAlign: textAlign,
    );
  }
}

class _SummaryBox extends StatelessWidget {
  final AppState appState;
  final String text;
  const _SummaryBox({required this.appState, required this.text});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final expanded = appState.summaryExpanded;
    return Container(
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withOpacity(0.35),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: scheme.primary.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: appState.toggleSummaryExpanded,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    expanded
                        ? Icons.keyboard_arrow_down
                        : Icons.keyboard_arrow_right,
                    size: 18,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.auto_awesome, size: 14, color: scheme.primary),
                  const SizedBox(width: 6),
                  Text(
                    'Riassunto',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.55,
                  color: scheme.onSurface,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RenderItem {
  final double y;
  final GroupedLine? line;
  final DetectedImage? image;
  _RenderItem({required this.y, this.line, this.image});
}

class _BottomControls extends StatelessWidget {
  final AppState appState;
  const _BottomControls({required this.appState});

  static const _languages = [
    {'code': 'it', 'label': 'Italiano'},
    {'code': 'en', 'label': 'Inglese'},
    {'code': 'zh', 'label': 'Cinese'},
    {'code': 'ru', 'label': 'Russo'},
    {'code': 'ar', 'label': 'Arabo'},
  ];

  String _labelFor(String code) {
    for (final l in _languages) {
      if (l['code'] == code) return l['label']!;
    }
    return code;
  }

  String? _safeDropdownValue(String code) {
    for (final l in _languages) {
      if (l['code'] == code) return code;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: theme.dividerColor)),
      ),
      child: Row(
        children: [
          FilledButton.icon(
            onPressed: (appState.lines.isNotEmpty && !appState.isProcessing)
                ? appState.runExport
                : null,
            icon: const Icon(Icons.download, size: 18),
            label: const Text('Esporta tutto'),
            style: FilledButton.styleFrom(
              backgroundColor: scheme.primary,
              foregroundColor: scheme.onPrimary,
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6)),
              textStyle: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'HTML · PDF · TXT · ZIM',
            style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
          ),
          const Spacer(),
          Text('Traduci in:',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
          const SizedBox(width: 8),
          DropdownButton<String>(
            value: _safeDropdownValue(appState.currentLanguage),
            isDense: true,
            underline: const SizedBox.shrink(),
            hint: Text(
              appState.currentLanguage.toUpperCase(),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: scheme.error,
              ),
            ),
            items: _languages
                .map((l) => DropdownMenuItem(
                      value: l['code']!,
                      child: Text(l['label']!),
                    ))
                .toList(),
            onChanged: appState.isProcessing || appState.lines.isEmpty
                ? null
                : (v) {
                    if (v != null && v != appState.currentLanguage) {
                      appState.translateDocument(v);
                    }
                  },
          ),
          const SizedBox(width: 8),
          if (appState.lines.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: scheme.primaryContainer.withOpacity(0.6),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: scheme.primary.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle, size: 14, color: scheme.primary),
                  const SizedBox(width: 4),
                  Text(
                    _labelFor(appState.currentLanguage),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: scheme.onPrimaryContainer,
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