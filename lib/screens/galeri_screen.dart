import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';
import '../widgets/empty_state.dart';
import '../widgets/foto_card.dart';
import 'detail_foto_screen.dart';
import 'kamera_preview_screen.dart';

enum _UrutanGaleri { terbaru, terlama, judulAZ, judulZA }

/// Layar utama: galeri foto dokumentasi lapangan.
class GaleriScreen extends StatefulWidget {
  const GaleriScreen({super.key});

  @override
  State<GaleriScreen> createState() => _GaleriScreenState();
}

class _GaleriScreenState extends State<GaleriScreen> {
  final Set<String> _idTerpilih = {};
  final TextEditingController _pencarianController = TextEditingController();
  String _kataKunci = '';
  _UrutanGaleri _urutan = _UrutanGaleri.terbaru;

  bool get _modeSeleksi => _idTerpilih.isNotEmpty;

  @override
  void dispose() {
    _pencarianController.dispose();
    super.dispose();
  }

  List<FotoDokumentasi> _filterDanUrutkan(List<FotoDokumentasi> sumber) {
    final kata = _kataKunci.toLowerCase();
    final hasil = sumber
        .where((foto) => foto.judul.toLowerCase().contains(kata))
        .toList();
    hasil.sort((a, b) {
      switch (_urutan) {
        case _UrutanGaleri.terbaru:
          return b.waktuAmbil.compareTo(a.waktuAmbil);
        case _UrutanGaleri.terlama:
          return a.waktuAmbil.compareTo(b.waktuAmbil);
        case _UrutanGaleri.judulAZ:
          return a.judul.toLowerCase().compareTo(b.judul.toLowerCase());
        case _UrutanGaleri.judulZA:
          return b.judul.toLowerCase().compareTo(a.judul.toLowerCase());
      }
    });
    return hasil;
  }

  void _alihSeleksi(String id) {
    setState(() {
      if (_idTerpilih.contains(id)) {
        _idTerpilih.remove(id);
      } else {
        _idTerpilih.add(id);
      }
    });
  }

  void _keluarSeleksi() {
    setState(() {
      _idTerpilih.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DokumentasiProvider>();
    final sedangMemuat = provider.sedangMemuat;
    return Scaffold(
      appBar: _modeSeleksi
          ? AppBar(
              leading: IconButton(
                onPressed: _keluarSeleksi,
                icon: const Icon(Icons.close),
                tooltip: 'Batal pilih',
              ),
              title: Text('${_idTerpilih.length} dipilih'),
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
              actions: [
                if (_idTerpilih.length == 1)
                  IconButton(
                    onPressed: () => _ubahJudulTerpilih(provider),
                    icon: const Icon(Icons.edit),
                    tooltip: 'Ubah Judul',
                  ),
                IconButton(
                  onPressed: () => _hapusTerpilih(context, provider),
                  icon: const Icon(Icons.delete),
                  tooltip: 'Hapus terpilih',
                ),
              ],
            )
          : AppBar(
              title: const Text('Dokumentasi Lapangan'),
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
              actions: [
                PopupMenuButton<_UrutanGaleri>(
                  icon: const Icon(Icons.sort),
                  tooltip: 'Urutkan foto',
                  initialValue: _urutan,
                  onSelected: (nilai) {
                    setState(() {
                      _urutan = nilai;
                    });
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: _UrutanGaleri.terbaru,
                      child: Text('Terbaru'),
                    ),
                    PopupMenuItem(
                      value: _UrutanGaleri.terlama,
                      child: Text('Terlama'),
                    ),
                    PopupMenuItem(
                      value: _UrutanGaleri.judulAZ,
                      child: Text('Judul A–Z'),
                    ),
                    PopupMenuItem(
                      value: _UrutanGaleri.judulZA,
                      child: Text('Judul Z–A'),
                    ),
                  ],
                ),
              ],
            ),
      body: Consumer<DokumentasiProvider>(
        builder: (context, provider, child) {
          if (provider.kosong) return const EmptyState();
          final hasil = _filterDanUrutkan(provider.daftarFoto);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: TextField(
                  controller: _pencarianController,
                  decoration: InputDecoration(
                    hintText: 'Cari judul foto...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _kataKunci.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _pencarianController.clear();
                              setState(() {
                                _kataKunci = '';
                              });
                            },
                            icon: const Icon(Icons.clear),
                          )
                        : null,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (nilai) {
                    setState(() {
                      _kataKunci = nilai.trim();
                    });
                  },
                ),
              ),
              Expanded(
                child: hasil.isEmpty
                    ? const Center(child: Text('Foto tidak ditemukan'))
                    : GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.85,
                        ),
                        itemCount: hasil.length,
                        itemBuilder: (context, indeks) {
                          final foto = hasil[indeks];
                          return _itemGaleri(context, provider, foto);
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: _modeSeleksi
          ? null
          : FloatingActionButton(
              onPressed: sedangMemuat
                  ? null
                  : () => _tampilkanPilihanSumber(context),
              tooltip: 'Tambah foto',
              child: sedangMemuat
                  ? const CircularProgressIndicator()
                  : const Icon(Icons.add_a_photo),
            ),
    );
  }

  Widget _itemGaleri(
    BuildContext context,
    DokumentasiProvider provider,
    FotoDokumentasi foto,
  ) {
    final terpilih = _idTerpilih.contains(foto.id);
    return Dismissible(
      key: ValueKey(foto.id),
      direction: _modeSeleksi
          ? DismissDirection.none
          : DismissDirection.endToStart,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) => _konfirmasiHapus(context, foto),
      onDismissed: (_) {
        provider.hapusFoto(foto.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Foto "${foto.judul}" dihapus')),
        );
      },
      child: FotoCard(
        foto: foto,
        terpilih: terpilih,
        onTap: () {
          if (_modeSeleksi) {
            _alihSeleksi(foto.id);
          } else {
            _bukaDetail(context, foto);
          }
        },
        onLongPress: () => _alihSeleksi(foto.id),
      ),
    );
  }

  void _ubahJudulTerpilih(DokumentasiProvider provider) {
    final id = _idTerpilih.first;
    final indeks = provider.daftarFoto.indexWhere((foto) => foto.id == id);
    if (indeks == -1) {
      _keluarSeleksi();
      return;
    }
    final foto = provider.daftarFoto[indeks];
    _keluarSeleksi();
    _tampilkanDialogUbahJudul(context, foto);
  }

  Future<void> _hapusTerpilih(
    BuildContext context,
    DokumentasiProvider provider,
  ) async {
    final jumlah = _idTerpilih.length;
    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Foto'),
        content: Text('Hapus $jumlah foto terpilih dari galeri?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin ?? false) {
      provider.hapusBanyak(Set<String>.from(_idTerpilih));
      _keluarSeleksi();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$jumlah foto dihapus')),
      );
    }
  }

  void _bukaDetail(BuildContext context, FotoDokumentasi foto) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailFotoScreen(foto: foto, pathFoto: foto.pathFoto),
      ),
    );
  }

  Future<bool> _konfirmasiHapus(
    BuildContext context,
    FotoDokumentasi foto,
  ) async {
    final hasil = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Foto'),
        content: Text('Hapus foto "${foto.judul}" dari galeri?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return hasil ?? false;
  }

  void _tampilkanPilihanSumber(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Ambil dari Kamera'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tambahFoto(context, dariKamera: true);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera),
              title: const Text('Pratinjau Kamera Langsung'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const KameraPreviewScreen(),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tambahFoto(context, dariKamera: false);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _tambahFoto(
    BuildContext context, {
    required bool dariKamera,
  }) async {
    final status = dariKamera
        ? await mintaIzinKamera()
        : await mintaIzinGaleri();
    if (!context.mounted) return;

    if (status == StatusIzin.ditolak) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Izin ditolak. Aktifkan izin untuk melanjutkan.',
          ),
        ),
      );
      return;
    }
    if (status == StatusIzin.ditolakPermanen) {
      await _tampilkanDialogPengaturan(context);
      return;
    }

    final provider = context.read<DokumentasiProvider>();
    if (dariKamera) {
      await provider.tambahDariKamera();
    } else {
      await provider.tambahDariGaleri();
    }
  }

  Future<void> _tampilkanDialogPengaturan(
    BuildContext context,
  ) async {
    final buka = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Izin Diperlukan'),
        content: const Text(
          'Izin kamera/galeri ditolak permanen. '
          'Aktifkan izin melalui Pengaturan aplikasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Nanti'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Buka Pengaturan'),
          ),
        ],
      ),
    );
    if (buka ?? false) await bukaPengaturanAplikasi();
  }

  Future<void> _tampilkanDialogUbahJudul(
    BuildContext context,
    FotoDokumentasi foto,
  ) async {
    final judulBaru = await showDialog<String>(
      context: context,
      builder: (_) => _DialogUbahJudul(judulAwal: foto.judul),
    );
    if (judulBaru != null && context.mounted) {
      context.read<DokumentasiProvider>().ubahJudul(foto.id, judulBaru);
    }
  }
}

class _DialogUbahJudul extends StatefulWidget {
  const _DialogUbahJudul({required this.judulAwal});

  final String judulAwal;

  @override
  State<_DialogUbahJudul> createState() => _DialogUbahJudulState();
}

class _DialogUbahJudulState extends State<_DialogUbahJudul> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.judulAwal);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _simpan() {
    if (_formKey.currentState!.validate()) {
      Navigator.of(context).pop(_controller.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ubah Judul'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Judul foto',
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Judul tidak boleh kosong';
            }
            return null;
          },
          onFieldSubmitted: (_) => _simpan(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: _simpan,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
