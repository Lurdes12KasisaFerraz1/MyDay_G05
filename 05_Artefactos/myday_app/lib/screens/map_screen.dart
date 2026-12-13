import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../controllers/diary_controller.dart';
import '../models/entry.dart';
import '../utils/app_colors.dart';
import '../utils/app_images.dart';
import '../utils/app_routes.dart';
import '../utils/translations.dart';
import '../widgets/app_text.dart';
import '../widgets/entry_card.dart';

/// Mapa com os registos que têm localização GPS.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key, required this.diaryController, this.focusEntry});

  final DiaryController diaryController;

  /// Registo a destacar quando o mapa abre a partir do detalhe.
  final Entry? focusEntry;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  // Usado quando ainda não há registos com localização.
  static const LatLng _iade = LatLng(38.70735, -9.15265);

  late Entry? _selected = widget.focusEntry ?? _firstWithLocation;

  Entry? get _firstWithLocation {
    final entries = widget.diaryController.entriesWithLocation;
    return entries.isEmpty ? null : entries.first;
  }

  /// Cor do anel de cada marcador; o registo escolhido fica a dourado.
  static const List<Color> _markerColors = [
    AppColors.primaryLight,
    Color(0xFFA78BFA),
    Color(0xFF2DD4BF)
  ];

  LatLng _pointOf(Entry entry) => LatLng(entry.latitude!, entry.longitude!);

  @override
  Widget build(BuildContext context) {
    final entries = widget.diaryController.entriesWithLocation;
    final selected = _selected;
    final center = selected != null
        ? _pointOf(selected)
        : (entries.isEmpty ? _iade : _pointOf(entries.first));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Como no mockup 05b: voltar e o número de registos por cima do mapa.
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  IconButton(
                    tooltip: tr('Voltar'),
                    icon: const Icon(Icons.chevron_left_rounded,
                        size: 30, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(999)),
                    child: AppText(
                      entries.length == 1
                          ? '1 registo no mapa'
                          : '${entries.length} registos no mapa',
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: center,
                  initialZoom: widget.focusEntry != null ? 17 : 16,
                  onTap: (_, __) => setState(() => _selected = null),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'pt.iade.myday',
                  ),
                  MarkerLayer(
                    markers: [
                      for (final (index, entry) in entries.indexed)
                        Marker(
                          point: _pointOf(entry),
                          width: 130,
                          height: 86,
                          alignment: const Alignment(0, 0.42),
                          child: _EntryMarker(
                            entry: entry,
                            ringColor:
                                _markerColors[index % _markerColors.length],
                            isSelected: entry == selected,
                            onTap: () => setState(() => _selected = entry),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: AppText('© OpenStreetMap',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: selected != null
                  ? EntryCard(
                      entry: selected,
                      onTap: () => Navigator.pushNamed(
                          context, AppRoutes.entryDetail,
                          arguments: selected),
                    )
                  : const AppText(
                      'Toca num registo do mapa para o veres aqui.',
                      style:
                          TextStyle(fontSize: 14, color: AppColors.textMuted),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EntryMarker extends StatelessWidget {
  const _EntryMarker({
    required this.entry,
    required this.ringColor,
    required this.isSelected,
    required this.onTap,
  });

  final Entry entry;
  final Color ringColor;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final imagePath = entry.imagePath;

    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 50,
            height: 50,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSelected ? AppColors.gold : ringColor,
              boxShadow: const [
                BoxShadow(
                    color: Color(0x66000000),
                    blurRadius: 8,
                    offset: Offset(0, 3))
              ],
            ),
            child: CircleAvatar(
              backgroundColor: AppColors.primary,
              backgroundImage:
                  imagePath == null ? null : AppImages.provider(imagePath),
              child: imagePath == null
                  ? const Icon(Icons.edit_note_rounded,
                      color: Colors.white, size: 20)
                  : null,
            ),
          ),
          // O registo escolhido aparece no cartão por baixo; os outros mostram o título.
          if (!isSelected) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(999)),
              child: AppText(
                entry.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
