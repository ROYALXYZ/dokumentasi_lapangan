import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';

/// Halaman pratinjau kamera langsung (live preview) memakai package
/// camera sebagai alternatif image_picker (Latihan 4).
class KameraPreviewScreen extends StatefulWidget {
  const KameraPreviewScreen({super.key});

  @override
  State<KameraPreviewScreen> createState() => _KameraPreviewScreenState();
}

class _KameraPreviewScreenState extends State<KameraPreviewScreen> {
  CameraController? _controller;
  String? _pesanError;
  bool _sedangMengambil = false;

  @override
  void initState() {
    super.initState();
    _siapkanKamera();
  }

  Future<void> _siapkanKamera() async {
    try {
      final kamera = await availableCameras();
      if (kamera.isEmpty) {
        setState(() => _pesanError = 'Tidak ada kamera yang tersedia.');
        return;
      }
      final belakang = kamera.firstWhere(
        (k) => k.lensDirection == CameraLensDirection.back,
        orElse: () => kamera.first,
      );
      final controller = CameraController(
        belakang,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() => _controller = controller);
    } on CameraException catch (e) {
      setState(() {
        _pesanError = e.code == 'CameraAccessDenied'
            ? 'Izin kamera ditolak. Aktifkan izin kamera untuk menggunakan '
                'pratinjau langsung.'
            : 'Kamera gagal dibuka: ${e.description ?? e.code}.';
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _ambilFoto() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (_sedangMengambil) return;
    setState(() => _sedangMengambil = true);
    try {
      final hasil = await controller.takePicture();
      if (!mounted) return;
      context.read<DokumentasiProvider>().tambahFoto(
            FotoDokumentasi.dariPath(hasil.path),
          );
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto dari kamera langsung ditambahkan')),
      );
    } on CameraException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil foto: ${e.code}')),
      );
    } finally {
      if (mounted) setState(() => _sedangMengambil = false);
    }
  }

  Future<void> _bukaPengaturan() async {
    await bukaPengaturanAplikasi();
    if (!mounted) return;
    setState(() => _pesanError = null);
    await _siapkanKamera();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kamera Langsung'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: _pesanError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.no_photography, size: 64),
                    const SizedBox(height: 16),
                    Text(_pesanError!, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _bukaPengaturan,
                      child: const Text('Buka Pengaturan'),
                    ),
                  ],
                ),
              ),
            )
          : controller == null || !controller.value.isInitialized
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    Expanded(child: CameraPreview(controller)),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: IconButton.filled(
                        iconSize: 42,
                        tooltip: 'Ambil foto',
                        onPressed: _sedangMengambil ? null : _ambilFoto,
                        icon: _sedangMengambil
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.camera_alt),
                      ),
                    ),
                  ],
                ),
    );
  }
}
