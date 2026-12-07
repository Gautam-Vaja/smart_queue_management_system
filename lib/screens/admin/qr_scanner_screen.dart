import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../controllers/admin_controller.dart';
import '../../core/app_theme.dart';
import '../../models/admin_models.dart';
import '../../widgets/common_widgets.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  final MobileScannerController _scannerController = MobileScannerController();
  bool _torchOn = false;
  bool _processing = false;

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _handleQrValue(String rawValue) async {
    if (_processing || rawValue.isEmpty) return;
    setState(() => _processing = true);

    final adminCtrl = Get.find<AdminController>();
    final preview = await adminCtrl.verifyQr(rawValue);
    if (!mounted) return;

    if (preview != null) {
      await _showConfirmSheet(preview, rawValue, adminCtrl);
    }
    if (mounted) {
      setState(() => _processing = false);
    }
  }

  Future<void> _showConfirmSheet(
    QrPreviewData preview,
    String rawValue,
    AdminController adminCtrl,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 18),
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  color: AppColors.secondaryLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.qr_code_2_rounded,
                  color: AppColors.secondary,
                  size: 32,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                preview.tokenCode,
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                preview.userName,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${preview.orgName} • ${preview.serviceName}',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                label: 'Confirm Check-in',
                backgroundColor: AppColors.secondary,
                onPressed: () async {
                  final ok = await adminCtrl.confirmQrCheckin(rawValue);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  if (ok && mounted) {
                    Get.back();
                    showAppNotice(
                      'Checked In',
                      'Token ${preview.tokenCode} is now serving.',
                    );
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text(
          'Scan Token QR',
          style: TextStyle(color: Colors.white),
        ),
        actions: [
          IconButton(
            icon: Icon(_torchOn ? Icons.flash_on : Icons.flash_off),
            onPressed: () {
              setState(() => _torchOn = !_torchOn);
              _scannerController.toggleTorch();
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _scannerController,
            onDetect: (capture) {
              for (final barcode in capture.barcodes) {
                final val = barcode.rawValue;
                if (val != null && val.isNotEmpty) {
                  _handleQrValue(val);
                  break;
                }
              }
            },
          ),
          Center(
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.primary, width: 3),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 32,
            child: Column(
              children: [
                const Text(
                  'Align the user QR code inside the frame',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 14),
                ),
                const SizedBox(height: 12),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.white12,
                  ),
                  icon: const Icon(Icons.qr_code_rounded),
                  label: const Text('Simulate Demo QR Check-in'),
                  onPressed: () =>
                      _handleQrValue('QE1:101:1:2026-12-07:demo-signature'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
