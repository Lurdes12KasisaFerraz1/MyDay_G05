import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../models/entry.dart';
import '../models/user.dart';
import '../utils/date_formatter.dart';
import '../utils/translations.dart';
import 'api_config.dart';

/// Cria os PDF do MyDay (um registo ou o diário todo) e abre a folha de
/// partilha do telemóvel para os guardar ou enviar.
class PdfExport {
  PdfExport._();

  static const PdfColor _purple = PdfColor.fromInt(0xFF7C5CFF);
  static const PdfColor _grey = PdfColor.fromInt(0xFF6B7280);

  /// PDF de um registo: foto, título, data, projeto, texto, local, tags e comentários.
  static Future<Uint8List> entry(Entry entry) async {
    final theme = await _theme();
    // Todas as fotos do registo (ou a imagem da disciplina, se não tiver fotos).
    final paths = entry.photos.isEmpty
        ? [if (entry.imagePath != null) entry.imagePath!]
        : [for (final photo in entry.photos) photo.path];
    final photos = <pw.MemoryImage>[];
    for (final path in paths) {
      final image = await _image(path);
      if (image != null) photos.add(image);
    }
    final pdf = pw.Document(theme: theme);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) => [
          _header('Registo do diário'),
          for (final photo in photos) ...[
            pw.Center(
                child: pw.Image(photo, height: 200, fit: pw.BoxFit.contain)),
            pw.SizedBox(height: 12),
          ],
          ..._entryBlock(entry),
          if (entry.comments.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            pw.Text(tr('Comentários'),
                style: const pw.TextStyle(
                    fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            for (final comment in entry.comments)
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 6),
                child: pw.Text(
                    '${comment.authorName} (${DateFormatter.shortDate(comment.createdAt)}): ${comment.text}'),
              ),
          ],
        ],
      ),
    );
    return pdf.save();
  }

  /// PDF com os dados da conta e todos os registos do diário.
  static Future<Uint8List> diary(User user, List<Entry> entries) async {
    final theme = await _theme();
    final pdf = pw.Document(theme: theme);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) => [
          _header('Os meus dados'),
          pw.Text(user.name,
              style: const pw.TextStyle(
                  fontSize: 20, fontWeight: pw.FontWeight.bold)),
          pw.Text(user.email),
          if (user.course.isNotEmpty) pw.Text(user.course),
          pw.SizedBox(height: 6),
          pw.Text(
            tr('{} registos · exportado a {}',
                [entries.length, DateFormatter.shortDate(DateTime.now())]),
            style: const pw.TextStyle(color: _grey),
          ),
          pw.Divider(color: _grey),
          if (entries.isEmpty) pw.Text(tr('Ainda não há registos.')),
          for (final entry in entries) ...[
            ..._entryBlock(entry),
            pw.Divider(color: _grey),
          ],
        ],
      ),
    );
    return pdf.save();
  }

  /// Abre a folha de partilha do telemóvel com o PDF.
  static Future<void> share(Uint8List bytes, String fileName) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, mimeType: 'application/pdf')],
        fileNameOverrides: [fileName],
      ),
    );
  }

  /// Nome do ficheiro sem acentos nem espaços: "Normalização 1FN" → "normalizacao_1fn".
  static String fileName(String title) {
    const from = 'áàâãäéèêëíìîïóòôõöúùûüç';
    const to = 'aaaaaeeeeiiiiooooouuuuc';
    var name = title.toLowerCase();
    for (var i = 0; i < from.length; i++) {
      name = name.replaceAll(from[i], to[i]);
    }
    name = name
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return name.isEmpty ? 'registo' : name;
  }

  // Cabeçalho comum: "MyDay" e o título da página.
  static pw.Widget _header(String title) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 16),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text('MyDay',
              style: const pw.TextStyle(
                  fontSize: 22,
                  fontWeight: pw.FontWeight.bold,
                  color: _purple)),
          pw.Text(tr(title), style: const pw.TextStyle(color: _grey)),
        ],
      ),
    );
  }

  // Os dados de um registo, usados nos dois PDF.
  static List<pw.Widget> _entryBlock(Entry entry) {
    return [
      pw.Text(entry.title,
          style:
              const pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 2),
      pw.Text(
        '${DateFormatter.shortDateTime(entry.createdAt)} · ${entry.project} · ${entry.visibility.label}',
        style: const pw.TextStyle(color: _grey),
      ),
      if (entry.text.isNotEmpty) ...[
        pw.SizedBox(height: 8),
        pw.Text(entry.text,
            style: const pw.TextStyle(fontSize: 12, lineSpacing: 3)),
      ],
      if (entry.location != null) ...[
        pw.SizedBox(height: 6),
        pw.Text(tr('Local: {}', [entry.location!])),
      ],
      if (entry.mediaLabel != null) ...[
        pw.SizedBox(height: 4),
        pw.Text(tr('Anexo: {}', [tr(entry.mediaLabel!)])),
      ],
      if (entry.tags.isNotEmpty) ...[
        pw.SizedBox(height: 4),
        pw.Text(entry.tags.map((tag) => '#$tag').join('  '),
            style: const pw.TextStyle(color: _purple)),
      ],
      pw.SizedBox(height: 10),
    ];
  }

  // A letra da app, para os acentos saírem bem no PDF.
  static Future<pw.ThemeData> _theme() async {
    final regular =
        await rootBundle.load('assets/fonts/PlusJakartaSans-Regular.ttf');
    final bold = await rootBundle.load('assets/fonts/PlusJakartaSans-Bold.ttf');
    return pw.ThemeData.withFont(
        base: pw.Font.ttf(regular), bold: pw.Font.ttf(bold));
  }

  // A foto do registo: uma imagem da app ou uma foto guardada na API.
  // Se não der para a carregar, o PDF sai sem foto.
  static Future<pw.MemoryImage?> _image(String path) async {
    try {
      if (path.startsWith('assets/')) {
        final data = await rootBundle.load(path);
        return pw.MemoryImage(data.buffer.asUint8List());
      }
      final response = await http.get(Uri.parse('${ApiConfig.baseUrl}$path'));
      if (response.statusCode != 200) return null;
      return pw.MemoryImage(response.bodyBytes);
    } catch (_) {
      return null;
    }
  }
}
