// lib/screens/scan/qr_scanner_mobile.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/medicine.dart';
import '../../providers/medicine_provider.dart';
import '../../widgets/custom_button.dart';
import '../../utils/constants.dart';

class QRScannerMobile extends StatefulWidget {
  final bool captureOnly;

  const QRScannerMobile({super.key, this.captureOnly = false});

  @override
  State<QRScannerMobile> createState() => _QRScannerMobileState();
}

class _QRScannerMobileState extends State<QRScannerMobile>
    with WidgetsBindingObserver {
  MobileScannerController? cameraController;
  bool isScanning = true;
  String? lastScannedCode;
  bool isTorchOn = false;
  bool isCameraInitialized = false;
  String? errorMessage;
  bool _medicinesLoaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!widget.captureOnly) _loadMedicines();
      _initCamera();
    });
  }

  Future<void> _loadMedicines() async {
    final provider = Provider.of<MedicineProvider>(context, listen: false);
    if (provider.medicines.isEmpty) {
      await provider.loadMedicines(refresh: true);
    }
    if (mounted) setState(() => _medicinesLoaded = true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    cameraController?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _initCamera();
    if (state == AppLifecycleState.paused) cameraController?.stop();
  }

  Future<void> _initCamera() async {
    try {
      if (cameraController != null) cameraController!.dispose();

      cameraController = MobileScannerController(
        formats: const [
          BarcodeFormat.qrCode,
          BarcodeFormat.code128,
          BarcodeFormat.ean13,
          BarcodeFormat.ean8,
          BarcodeFormat.code39,
          BarcodeFormat.code93,
          BarcodeFormat.codabar,
          BarcodeFormat.pdf417,
          BarcodeFormat.aztec,
          BarcodeFormat.dataMatrix,
          BarcodeFormat.upcA,
          BarcodeFormat.upcE,
        ],
        facing: CameraFacing.back,
        detectionSpeed: DetectionSpeed.normal,
      );

      await cameraController!.start();

      if (mounted) {
        setState(() {
          isCameraInitialized = true;
          errorMessage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          errorMessage =
              'Failed to initialize camera. Please check permissions.';
          isCameraInitialized = false;
        });
      }
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (!isScanning) return;

    for (final barcode in capture.barcodes) {
      final code = barcode.rawValue?.trim();
      if (code != null && code.isNotEmpty && code != lastScannedCode) {
        setState(() {
          lastScannedCode = code;
          isScanning = false;
        });

        HapticFeedback.mediumImpact();

        // ✅ CAPTURE MODE — just return the barcode to Add Medicine
        if (widget.captureOnly) {
          Navigator.pop(context, code);
          return;
        }

        // Existing search mode — unchanged
        _processScannedCode(code);
        break;
      }
    }
  }

  Future<void> _processScannedCode(String code) async {
    final provider = Provider.of<MedicineProvider>(context, listen: false);
    if (provider.medicines.isEmpty) {
      await provider.loadMedicines(refresh: true);
    }

    final normalized = code.trim().toLowerCase();
    Medicine? found;
    try {
      found = provider.medicines.firstWhere(
        (m) => (m.barcode ?? '').trim().toLowerCase() == normalized,
      );
    } catch (_) {
      found = null;
    }

    if (!mounted) return;
    if (found != null) {
      _showMedicineFoundDialog(code, found);
    } else {
      _showMedicineNotFoundDialog(code);
    }
  }

  void _showMedicineFoundDialog(String code, Medicine medicine) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primaryGreen.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle,
                  size: 48, color: AppColors.primaryGreen),
            ),
            const SizedBox(height: 16),
            Text('Medicine Found!',
                style: GoogleFonts.poppins(
                    fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Barcode: $code',
                style:
                    GoogleFonts.poppins(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 16),
            Card(
              color: AppColors.veryLightGreen,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(medicine.name,
                        style: GoogleFonts.poppins(
                            fontSize: 18, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    _row('Batch', medicine.batchNumber),
                    _row('Expiry',
                        '${medicine.expiryDate.day}/${medicine.expiryDate.month}/${medicine.expiryDate.year}'),
                    _row('Stock', '${medicine.quantity} units'),
                    _row('Price',
                        'UGX ${medicine.retailPrice.toStringAsFixed(0)}',
                        bold: true),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            CustomButton(
              text: 'VIEW DETAILS',
              onPressed: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/medicine-detail',
                    arguments: {'id': medicine.id});
              },
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                setState(() {
                  isScanning = true;
                  lastScannedCode = null;
                });
              },
              child: const Text('SCAN AGAIN'),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      if (mounted) setState(() => isScanning = true);
    });
  }

  Widget _row(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.poppins(fontSize: 13)),
          Flexible(
            child: Text(value,
                textAlign: TextAlign.right,
                style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          ),
        ],
      ),
    );
  }

  void _showMedicineNotFoundDialog(String code) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child:
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
            ),
            const SizedBox(height: 16),
            Text('Medicine Not Found',
                style: GoogleFonts.poppins(
                    fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Barcode: $code',
                style:
                    GoogleFonts.poppins(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: CustomButton(
                    text: 'SCAN AGAIN',
                    onPressed: () {
                      Navigator.pop(context);
                      setState(() {
                        isScanning = true;
                        lastScannedCode = null;
                      });
                    },
                    color: Colors.grey.shade200,
                    textColor: Colors.black,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CustomButton(
                    text: 'ADD NEW',
                    onPressed: () {
                      Navigator.pop(context, code);
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      if (mounted) setState(() => isScanning = true);
    });
  }

  void _showManualEntryDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enter Code Manually'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Barcode/QR Code',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
          onSubmitted: (v) {
            Navigator.pop(context);
            final trimmed = v.trim();
            if (widget.captureOnly) {
              Navigator.pop(context, trimmed);
            } else {
              _processScannedCode(trimmed);
            }
          },
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('CANCEL')),
          TextButton(
            onPressed: () {
              final trimmed = controller.text.trim();
              Navigator.pop(context);
              if (widget.captureOnly) {
                Navigator.pop(context, trimmed);
              } else {
                _processScannedCode(trimmed);
              }
            },
            child: const Text('USE CODE'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.captureOnly ? 'Scan Barcode' : 'Scan Medicine'),
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(isTorchOn ? Icons.flash_on : Icons.flash_off),
            onPressed: () {
              setState(() => isTorchOn = !isTorchOn);
              cameraController?.toggleTorch();
            },
          ),
          IconButton(
              icon: const Icon(Icons.edit), onPressed: _showManualEntryDialog),
        ],
      ),
      body: Stack(
        children: [
          if (!widget.captureOnly && !_medicinesLoaded)
            const Center(child: CircularProgressIndicator())
          else if (errorMessage != null)
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(errorMessage!,
                        style: GoogleFonts.poppins(fontSize: 16),
                        textAlign: TextAlign.center),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                      onPressed: _initCamera, child: const Text('Retry')),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _showManualEntryDialog,
                    icon: const Icon(Icons.keyboard),
                    label: const Text('Enter Manually'),
                  ),
                ],
              ),
            )
          else if (!isCameraInitialized)
            const Center(child: CircularProgressIndicator())
          else if (cameraController != null)
            MobileScanner(controller: cameraController!, onDetect: _onDetect),

          if (isCameraInitialized && cameraController != null)
            IgnorePointer(
              child: Container(
                decoration: const ShapeDecoration(
                  shape: ScannerOverlayShape(),
                  color: Colors.transparent,
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          widget.captureOnly
                              ? 'Point at the barcode on the box'
                              : 'Align barcode within the frame',
                          style: GoogleFonts.poppins(
                              color: Colors.white, fontSize: 14),
                        ),
                      ),
                      const SizedBox(height: 200),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ScannerOverlayShape extends ShapeBorder {
  const ScannerOverlayShape();

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRect(rect);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final path = Path()
      ..addRect(rect)
      ..fillType = PathFillType.evenOdd;
    const size = 250.0;
    final window = Rect.fromLTWH(
        (rect.width - size) / 2, (rect.height - size) / 2 - 40, size, size);
    path.addRect(window);
    return path;
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final paint = Paint()..color = Colors.black54;
    canvas.drawPath(getOuterPath(rect), paint);

    const size = 250.0;
    final left = (rect.width - size) / 2;
    final top = (rect.height - size) / 2 - 40;
    final right = left + size;
    final bottom = top + size;

    final corner = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;

    canvas.drawLine(Offset(left, top), Offset(left + 40, top), corner);
    canvas.drawLine(Offset(left, top), Offset(left, top + 40), corner);
    canvas.drawLine(Offset(right - 40, top), Offset(right, top), corner);
    canvas.drawLine(Offset(right, top), Offset(right, top + 40), corner);
    canvas.drawLine(Offset(left, bottom - 40), Offset(left, bottom), corner);
    canvas.drawLine(Offset(left, bottom), Offset(left + 40, bottom), corner);
    canvas.drawLine(Offset(right - 40, bottom), Offset(right, bottom), corner);
    canvas.drawLine(Offset(right, bottom - 40), Offset(right, bottom), corner);
  }

  @override
  ShapeBorder scale(double t) => this;
}