import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';

class KameraPreviewScreen extends StatefulWidget {
  const KameraPreviewScreen({super.key});

  @override
  State<KameraPreviewScreen> createState() => _KameraPreviewScreenState();
}

class _KameraPreviewScreenState extends State<KameraPreviewScreen> {
  CameraController? _controller;
  bool _sedangInisialisasi = true;
  bool _sedangMengambil = false;
  bool _izinDitolakPermanen = false;
  String? _pesanError;

  @override
  void initState() {
    super.initState();
    _inisialisasiKamera();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _inisialisasiKamera() async {
    setState(() {
      _sedangInisialisasi = true;
      _pesanError = null;
      _izinDitolakPermanen = false;
    });

    final status = await mintaIzinKamera();
    if (!mounted) return;

    if (status == StatusIzin.ditolak) {
      setState(() {
        _pesanError = 'Izin kamera ditolak. Aktifkan izin untuk membuka pratinjau kamera.';
        _sedangInisialisasi = false;
      });
      return;
    }

    if (status == StatusIzin.ditolakPermanen) {
      setState(() {
        _pesanError = 'Izin kamera ditolak permanen. Aktifkan izin melalui Pengaturan aplikasi.';
        _izinDitolakPermanen = true;
        _sedangInisialisasi = false;
      });
      return;
    }

    try {
      final daftarKamera = await availableCameras();
      if (!mounted) return;

      if (daftarKamera.isEmpty) {
        setState(() {
          _pesanError = 'Kamera tidak tersedia pada perangkat ini.';
          _sedangInisialisasi = false;
        });
        return;
      }

      final kameraBelakang = daftarKamera.firstWhere(
        (kamera) => kamera.lensDirection == CameraLensDirection.back,
        orElse: () => daftarKamera.first,
      );

      final controller = CameraController(
        kameraBelakang,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _sedangInisialisasi = false;
      });
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(() {
        _pesanError = 'Gagal membuka kamera: ${e.description ?? e.code}';
        _sedangInisialisasi = false;
      });
    }
  }

  Future<void> _ambilFoto() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized || _sedangMengambil) {
      return;
    }

    setState(() {
      _sedangMengambil = true;
    });

    try {
      final XFile hasil = await controller.takePicture();
      if (!mounted) return;
      context.read<DokumentasiProvider>().tambahFoto(
            FotoDokumentasi.dariPath(hasil.path),
          );
      Navigator.of(context).pop();
    } on CameraException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengambil foto: ${e.description ?? e.code}'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _sedangMengambil = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pratinjau Kamera'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: _sedangInisialisasi
          ? const Center(child: CircularProgressIndicator())
          : _pesanError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.videocam_off,
                          size: 64,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _pesanError!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _izinDitolakPermanen
                              ? bukaPengaturanAplikasi
                              : _inisialisasiKamera,
                          child: Text(
                            _izinDitolakPermanen
                                ? 'Buka Pengaturan'
                                : 'Coba Lagi',
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: Container(
                        color: Colors.black,
                        width: double.infinity,
                        child: controller != null && controller.value.isInitialized
                            ? Center(child: CameraPreview(controller))
                            : const SizedBox.shrink(),
                      ),
                    ),
                    Container(
                      color: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: FloatingActionButton(
                          onPressed: _sedangMengambil ? null : _ambilFoto,
                          tooltip: 'Ambil foto',
                          child: _sedangMengambil
                              ? const CircularProgressIndicator()
                              : const Icon(Icons.camera_alt),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}
