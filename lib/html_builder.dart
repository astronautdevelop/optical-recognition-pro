// lib/html_builder.dart
import 'dart:io';
import 'package:path/path.dart' as p;
import 'document_model.dart';

class HtmlBuilder {
  static final _bulletStripRe = RegExp(r'^\s*[•·▪◦▫‣⁃\-–—\*]\s*');

  Future<void> writePages({
    required List<ScanPage> pages,
    required String bookTitle,
    required String baseName,
    required String language,
    required Map<DetectedImage, String> imageNames,
    required String fontFamily,
    required double marginSize,
    required bool pageBorder,
    required String layoutPreset,
    required String dir,
  }) async {
    final css = buildCss(fontFamily, marginSize, pageBorder, layoutPreset);
    final isRtl = language == 'ar' || language == 'he' || language == 'fa';
    final htmlOpen = '<html lang="$language"${isRtl ? ' dir="rtl"' : ''}><head>';

    for (int i = 0; i < pages.length; i++) {
      final page = pages[i];
      final body = buildPageBody(page, imageNames, layoutPreset: layoutPreset);
      final navBuf = StringBuffer('<nav class="nav">');
      navBuf.write('<a href="${baseName}_index.html">← Indice</a>');
      if (i > 0) {
        navBuf.write(' | <a href="${baseName}_page_$i.html">← Prec.</a>');
      }
      if (i < pages.length - 1) {
        navBuf.write(' | <a href="${baseName}_page_${i + 2}.html">Succ. →</a>');
      }
      navBuf.write('</nav>');

      final html = StringBuffer()
        ..writeln('<!DOCTYPE html>')
        ..writeln(htmlOpen)
        ..writeln('<meta charset="utf-8">')
        ..writeln(
            '<meta name="viewport" content="width=device-width, initial-scale=1">')
        ..writeln('<title>${_esc(bookTitle)} — Pagina ${i + 1}</title>')
        ..writeln('<style>$css</style>')
        ..writeln('</head><body>')
        ..writeln(pageBorder ? '<div class="page">' : '')
        ..writeln(navBuf.toString())
        ..writeln('<h1>Pagina ${i + 1}</h1>')
        ..writeln(body)
        ..writeln(pageBorder ? '</div>' : '')
        ..writeln('</body></html>');

      await File(p.join(dir, '${baseName}_page_${i + 1}.html'))
          .writeAsString(html.toString());
    }

    final indexBuf = StringBuffer()
      ..writeln('<!DOCTYPE html>')
      ..writeln(htmlOpen)
      ..writeln('<meta charset="utf-8">')
      ..writeln(
          '<meta name="viewport" content="width=device-width, initial-scale=1">')
      ..writeln('<title>${_esc(bookTitle)}</title>')
      ..writeln('<style>$css</style>')
      ..writeln('</head><body>')
      ..writeln('<h1>${_esc(bookTitle)}</h1>')
      ..writeln(
          '<p><em>${pages.length} ${pages.length == 1 ? "pagina" : "pagine"}</em></p>')
      ..writeln('<ol class="toc">');

    for (int i = 0; i < pages.length; i++) {
      final page = pages[i];
      final preview = page.lines.isNotEmpty
          ? page.lines.first.text
          : 'Pagina ${i + 1}';
      final truncated =
          preview.length > 80 ? '${preview.substring(0, 80)}…' : preview;
      indexBuf.writeln(
          '<li><a href="${baseName}_page_${i + 1}.html">${_esc(truncated)}</a></li>');
    }

    indexBuf
      ..writeln('</ol>')
      ..writeln('</body></html>');
    await File(p.join(dir, '${baseName}_index.html'))
        .writeAsString(indexBuf.toString());

    final printBuf = StringBuffer()
      ..writeln('<!DOCTYPE html>')
      ..writeln(htmlOpen)
      ..writeln('<meta charset="utf-8">')
      ..writeln('<title>${_esc(bookTitle)}</title>')
      ..writeln('<style>')
      ..writeln(css)
      ..writeln(
          '  .print-page { page-break-before: always; break-before: page; }')
      ..writeln('  .print-page:first-of-type { page-break-before: auto; }')
      ..writeln('</style>')
      ..writeln('</head><body>');

    for (int i = 0; i < pages.length; i++) {
      final page = pages[i];
      final body = buildPageBody(page, imageNames, layoutPreset: layoutPreset);
      printBuf.writeln('<section class="print-page">');
      printBuf.writeln(
          '<h1>${_esc(bookTitle)} <small style="font-size:0.6em;color:#888;">— pagina ${i + 1}</small></h1>');
      printBuf.writeln(body);
      printBuf.writeln('</section>');
    }

    printBuf
      ..writeln('</body></html>');
    await File(p.join(dir, '${baseName}_print.html'))
        .writeAsString(printBuf.toString());
  }

  String buildCss(
    String fontFamily,
    double marginSize,
    bool pageBorder,
    String layoutPreset,
  ) {
    final buf = StringBuffer();
    buf.writeln('  body { font-family: "$fontFamily", "Microsoft YaHei", "Malgun Gothic", "Yu Gothic", "Segoe UI", "Noto Naskh Arabic", "Tahoma", system-ui, sans-serif; max-width: 820px; margin: ${marginSize.toInt()}px auto; padding: 0 1em; line-height: 1.65; color: #222; }');
    buf.writeln('  h1 { font-size: 1.9em; margin: 0 0 1em 0; }');
    buf.writeln('  h2 { font-size: 1.35em; margin: 1.6em 0 .5em 0; }');
    buf.writeln('  h3 { font-size: 1.15em; margin: 1.4em 0 .4em 0; }');
    buf.writeln('  p  { margin: 0 0 1em 0; text-align: justify; overflow-wrap: break-word; word-wrap: break-word; }');
    buf.writeln('  ul { margin: 0 0 1em 0; padding-inline-start: 1.5em; }');
    buf.writeln('  ul li { margin: .3em 0; text-align: justify; overflow-wrap: break-word; word-wrap: break-word; }');
    buf.writeln('  figure { margin: 1em 0; text-align: center; break-inside: avoid; page-break-inside: avoid; }');
    buf.writeln('  figure img { max-width: 100%; height: auto; border-radius: 4px; box-shadow: 0 2px 8px rgba(0,0,0,0.12); }');
    buf.writeln('  .summary { background: #f5f0e6; border-left: 4px solid #B8865B; padding: 1em 1.2em; margin: 1em 0; font-style: italic; border-radius: 4px; }');
    buf.writeln('  .summary strong { display: block; margin-bottom: .5em; font-size: .85em; text-transform: uppercase; letter-spacing: .08em; color: #8B6F47; }');
    buf.writeln('  .summary p { margin: 0; font-style: italic; }');
    buf.writeln('  .nav { display: flex; gap: 1em; margin: 0 0 1.5em 0; font-size: .9em; }');
    buf.writeln('  .nav a { color: #8B6F47; text-decoration: none; }');
    buf.writeln('  .nav a:hover { text-decoration: underline; }');
    buf.writeln('  .toc { padding-left: 1.5em; }');
    buf.writeln('  .toc li { margin: .5em 0; }');
    buf.writeln('  .toc a { color: #8B6F47; text-decoration: none; }');
    buf.writeln('  .toc a:hover { text-decoration: underline; }');
    buf.writeln('  .two-column { display: flex; gap: 2em; align-items: flex-start; }');
    buf.writeln('  .left-col { flex: 1; min-width: 0; padding-right: 2em; border-right: 1px solid #ccc; }');
    buf.writeln('  .right-col { flex: 1; min-width: 0; }');
    if (pageBorder) {
      buf.writeln('  .page { border: 2px solid #333; padding: ${marginSize.toInt()}px; box-shadow: 0 0 12px rgba(0,0,0,0.15); border-radius: 4px; }');
    }
    final presetColumns = (layoutPreset == '2' || layoutPreset == '3')
        ? int.parse(layoutPreset)
        : 0;
    if (presetColumns > 0) {
      buf.writeln('  .content { column-count: $presetColumns; column-gap: 2em; column-rule: 1px solid #ccc; }');
      buf.writeln('  .content h1, .content h2, .content h3, .content figure { break-inside: avoid; }');
    }
    return buf.toString();
  }

  void _renderItems(
    StringBuffer buf,
    List<_HtmlItem> items,
    Map<DetectedImage, String> imageNames,
  ) {
    bool inList = false;
    void closeList() {
      if (inList) {
        buf.writeln('</ul>');
        inList = false;
      }
    }

    for (final it in items) {
      if (it.line != null) {
        final line = it.line!;
        if (line.isBullet) {
          if (!inList) {
            buf.writeln('<ul>');
            inList = true;
          }
          final clean = line.text.replaceFirst(_bulletStripRe, '');
          buf.writeln('<li>${_esc(clean)}</li>');
        } else {
          closeList();
          buf.writeln(_renderLine(line));
        }
      } else if (it.image != null) {
        closeList();
        final src = imageNames[it.image!];
        if (src != null) {
          buf.writeln('<figure><img src="$src" alt="Immagine"></figure>');
        }
      }
    }
    closeList();
  }

  String buildPageBody(
    ScanPage page,
    Map<DetectedImage, String> imageNames, {
    required String layoutPreset,
  }) {
    final buf = StringBuffer();

    if (page.summary != null && page.summary!.trim().isNotEmpty) {
      buf.writeln('<blockquote class="summary">');
      buf.writeln('<strong>Riassunto</strong>');
      buf.writeln('<p>${_esc(page.summary!)}</p>');
      buf.writeln('</blockquote>');
    }

    final includedImages =
        page.detectedImages.where((i) => i.included).toList();
    final isOriginal = layoutPreset == 'original';
    final presetColumns = (layoutPreset == '2' || layoutPreset == '3')
        ? int.parse(layoutPreset)
        : 0;

    if (isOriginal && page.detectedColumns == 2) {
      final leftImgs = <DetectedImage>[];
      final rightImgs = <DetectedImage>[];
      if (page.columnBoundaryX > 0) {
        for (final img in includedImages) {
          final cx = img.x + img.width / 2;
          if (cx < page.columnBoundaryX) {
            leftImgs.add(img);
          } else {
            rightImgs.add(img);
          }
        }
      } else {
        leftImgs.addAll(includedImages);
      }

      final spanItems = <_HtmlItem>[];
      for (final l in page.spanLines) {
        spanItems.add(_HtmlItem(y: l.y, line: l));
      }
      _renderItems(buf, spanItems, imageNames);

      final leftItems = <_HtmlItem>[];
      for (final l in page.leftLines) {
        leftItems.add(_HtmlItem(y: l.y, line: l));
      }
      for (final img in leftImgs) {
        leftItems.add(_HtmlItem(y: img.y, image: img));
      }
      leftItems.sort((a, b) => a.y.compareTo(b.y));

      final rightItems = <_HtmlItem>[];
      for (final l in page.rightLines) {
        rightItems.add(_HtmlItem(y: l.y, line: l));
      }
      for (final img in rightImgs) {
        rightItems.add(_HtmlItem(y: img.y, image: img));
      }
      rightItems.sort((a, b) => a.y.compareTo(b.y));

      buf.writeln('<div class="two-column">');
      buf.writeln('<div class="left-col">');
      _renderItems(buf, leftItems, imageNames);
      buf.writeln('</div>');
      buf.writeln('<div class="right-col">');
      _renderItems(buf, rightItems, imageNames);
      buf.writeln('</div></div>');

      for (final img in includedImages) {
        if (!leftImgs.contains(img) && !rightImgs.contains(img)) {
          final src = imageNames[img];
          if (src != null) {
            buf.writeln('<figure><img src="$src" alt="Immagine"></figure>');
          }
        }
      }
    } else if (presetColumns > 0) {
      final items = <_HtmlItem>[];
      for (final l in page.lines) {
        items.add(_HtmlItem(y: l.y, line: l));
      }
      for (final img in includedImages) {
        items.add(_HtmlItem(y: img.y, image: img));
      }
      items.sort((a, b) => a.y.compareTo(b.y));
      buf.writeln('<div class="content">');
      _renderItems(buf, items, imageNames);
      buf.writeln('</div>');
    } else {
      final items = <_HtmlItem>[];
      for (final l in page.lines) {
        items.add(_HtmlItem(y: l.y, line: l));
      }
      for (final img in includedImages) {
        items.add(_HtmlItem(y: img.y, image: img));
      }
      items.sort((a, b) => a.y.compareTo(b.y));
      _renderItems(buf, items, imageNames);
    }

    return buf.toString();
  }

  String _renderLine(GroupedLine l) {
    if (l.headingLevel == 0) return '<p>${_esc(l.text)}</p>';
    return '<h${l.headingLevel}>${_esc(l.text)}</h${l.headingLevel}>';
  }

  String _esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&#39;');
}

class _HtmlItem {
  final double y;
  final GroupedLine? line;
  final DetectedImage? image;
  _HtmlItem({required this.y, this.line, this.image});
}