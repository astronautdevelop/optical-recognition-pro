// lib/widgets/pages_sidebar.dart
import 'dart:io';
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../document_model.dart';

class PagesSidebar extends StatelessWidget {
  final AppState appState;
  const PagesSidebar({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final pages = appState.pages;
    final canAdd = pages.length < AppState.kMaxPages && !appState.isProcessing;

    return Container(
      width: 120,
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(right: BorderSide(color: theme.dividerColor)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
            child: Row(
              children: [
                Icon(Icons.collections_bookmark,
                    size: 14, color: scheme.onSurfaceVariant),
                const SizedBox(width: 4),
                Text(
                  'Pagine',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                Text(
                  '${pages.length}',
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 4),
              itemCount: pages.length,
              itemBuilder: (context, i) {
                final page = pages[i];
                return _PageThumb(
                  key: ObjectKey(page),
                  page: page,
                  index: i,
                  isSelected: i == appState.currentPageIndex,
                  onTap: () => appState.selectPage(i),
                  onRemove: pages.length > 1
                      ? () => _confirmRemove(context, i)
                      : null,
                );
              },
            ),
          ),
          if (canAdd)
            Padding(
              padding: const EdgeInsets.all(8),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: appState.addPage,
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Pagina', style: TextStyle(fontSize: 12)),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 8),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _confirmRemove(BuildContext context, int i) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rimuovi pagina'),
        content: Text('Rimuovere pagina ${i + 1}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              appState.removePage(i);
            },
            child: const Text('Rimuovi'),
          ),
        ],
      ),
    );
  }
}

class _PageThumb extends StatelessWidget {
  final ScanPage page;
  final int index;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  const _PageThumb({
    super.key,
    required this.page,
    required this.index,
    required this.isSelected,
    required this.onTap,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final imagePath = page.imagePath;
    final hasImage = imagePath != null && File(imagePath).existsSync();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onLongPress: onRemove,
          borderRadius: BorderRadius.circular(6),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: isSelected ? scheme.primary : Colors.transparent,
                width: 2,
              ),
              color: isSelected
                  ? scheme.primary.withOpacity(0.08)
                  : theme.scaffoldBackgroundColor,
            ),
            padding: const EdgeInsets.all(4),
            child: Column(
              children: [
                AspectRatio(
                  aspectRatio: 3 / 4,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: hasImage
                        ? Image.file(File(imagePath), fit: BoxFit.cover)
                        : Container(
                            color: theme.dividerColor.withOpacity(0.3),
                            child: Icon(
                              Icons.description_outlined,
                              color: scheme.onSurfaceVariant,
                              size: 24,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pagina ${index + 1}',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight:
                        isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? scheme.primary
                        : scheme.onSurfaceVariant,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}