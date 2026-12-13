import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../utils/app_colors.dart';
import '../utils/app_routes.dart';
import '../utils/messages.dart';
import '../utils/profile_link.dart';
import '../widgets/app_text.dart';
import '../widgets/round_icon_button.dart';

/// Lê o código QR do perfil de um colega com a câmara e abre o perfil dele.
class ScanQrScreen extends StatefulWidget {
  const ScanQrScreen({super.key});

  @override
  State<ScanQrScreen> createState() => _ScanQrScreenState();
}

class _ScanQrScreenState extends State<ScanQrScreen> {
  final MobileScannerController _scanner = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: [BarcodeFormat.qrCode],
  );

  /// Depois do primeiro código certo, os seguintes são ignorados.
  bool _found = false;

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_found) return;
    for (final barcode in capture.barcodes) {
      final userId = ProfileLink.userIdFrom(barcode.rawValue);
      if (userId != null) {
        _found = true;
        Navigator.pushReplacementNamed(context, AppRoutes.person,
            arguments: userId);
        return;
      }
    }
    showMessage(context, 'Este código QR não é de um perfil do MyDay.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
              child: MobileScanner(controller: _scanner, onDetect: _onDetect)),
          // Moldura no centro, para a pessoa saber onde pôr o código.
          Center(
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: Colors.white, width: 3),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RoundIconButton(
                    icon: Icons.chevron_left_rounded,
                    tooltip: 'Voltar',
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Spacer(),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                        color: const Color(0xCC0B0B0E),
                        borderRadius: BorderRadius.circular(16)),
                    child: const AppText(
                      'Aponta a câmara para o código QR do perfil de um colega.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 15, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
