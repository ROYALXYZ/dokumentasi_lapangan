import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';
import '../widgets/empty_state.dart';
import '../widgets/foto_card.dart';
import 'detail_foto_screen.dart';
import 'kamera_preview_screen.dart';

/// Pilihan pengurutan galeri pada Latihan 3.
enum UrutanGaleri { terbaru, terlama, judulAZ, judulZA }

/// Layar utama: galeri foto dokumentasi lapangan.
class GaleriScreen extends StatefulWidget {
  const GaleriScreen({super.key});

  @override
  State<GaleriScreen> createState() => _GaleriScreenState();
}

class _GaleriScreenState extends State<GaleriScreen> {
  /// Id foto yang sedang ditandai pada mode seleksi banyak foto.
  final Set<String> _terpilih = <String>{};

  final TextEditingController _cariController = TextEditingController();
  String _kueri = '';
  UrutanGaleri _urutan = UrutanGaleri.terbaru;

  @override
  void dispose() {
    _cariController.dispose();
    super.dispose();
  }

  bool get _modeSeleksi => _terpilih.isNotEmpty;

  void _keluarSeleksi() {
    setState(() => _terpilih.clear());
  }

  void _alihSeleksi(FotoDokumentasi foto) {
    setState(() {
      if (!_terpilih.remove(foto.id)) {
        _terpilih.add(foto.id);
      }
    });
  }

  /// Daftar foto yang sudah disaring dan diurutkan, tanpa mengubah
  /// daftar asli milik provider (bekerja pada salinan).
  List<FotoDokumentasi> _daftarTampil(DokumentasiProvider provider) {
    final hasil = provider.daftarFoto
        .where((foto) =>
            _kueri.isEmpty ||
            foto.judul.toLowerCase().contains(_kueri.toLowerCase()))
        .toList();
    switch (_urutan) {
      case UrutanGaleri.terbaru:
        hasil.sort((a, b) => b.waktuAmbil.compareTo(a.waktuAmbil));
      case UrutanGaleri.terlama:
        hasil.sort((a, b) => a.waktuAmbil.compareTo(b.waktuAmbil));
      case UrutanGaleri.judulAZ:
        hasil.sort((a, b) => a.judul.toLowerCase().compareTo(b.judul.toLowerCase()));
      case UrutanGaleri.judulZA:
        hasil.sort((a, b) => b.judul.toLowerCase().compareTo(a.judul.toLowerCase()));
    }
    return hasil;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DokumentasiProvider>();
    final sedangMemuat = provider.sedangMemuat;
    return Scaffold(
      appBar: _modeSeleksi ? _appBarSeleksi(context, provider) : _appBarUtama(),
      body: Consumer<DokumentasiProvider>(
        builder: (context, provider, child) {
          if (provider.kosong) return const EmptyState();
          final daftar = _daftarTampil(provider);
          if (daftar.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Tidak ada foto dengan judul "$_kueri".',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.85,
            ),
            itemCount: daftar.length,
            itemBuilder: (context, indeks) {
              final foto = daftar[indeks];
              return _itemGaleri(context, provider, foto);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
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

  AppBar _appBarUtama() {
    return AppBar(
      title: const Text('Dokumentasi Lapangan'),
      backgroundColor: Colors.deepPurple,
      foregroundColor: Colors.white,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            controller: _cariController,
            onChanged: (nilai) => setState(() => _kueri = nilai.trim()),
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Cari judul foto...',
              hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
              prefixIcon: const Icon(Icons.search, color: Colors.white),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.15),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              isDense: true,
            ),
          ),
        ),
      ),
      actions: [
        PopupMenuButton<UrutanGaleri>(
          icon: const Icon(Icons.sort, color: Colors.white),
          tooltip: 'Urutkan galeri',
          onSelected: (nilai) => setState(() => _urutan = nilai),
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: UrutanGaleri.terbaru,
              child: Text('Terbaru'),
            ),
            PopupMenuItem(
              value: UrutanGaleri.terlama,
              child: Text('Terlama'),
            ),
            PopupMenuItem(
              value: UrutanGaleri.judulAZ,
              child: Text('Judul A–Z'),
            ),
            PopupMenuItem(
              value: UrutanGaleri.judulZA,
              child: Text('Judul Z–A'),
            ),
          ],
        ),
      ],
    );
  }

  AppBar _appBarSeleksi(
    BuildContext context,
    DokumentasiProvider provider,
  ) {
    return AppBar(
      backgroundColor: Colors.deepPurple,
      foregroundColor: Colors.white,
      leading: IconButton(
        icon: const Icon(Icons.close),
        tooltip: 'Batalkan seleksi',
        onPressed: _keluarSeleksi,
      ),
      title: Text('${_terpilih.length} foto dipilih'),
      actions: [
        IconButton(
          icon: const Icon(Icons.delete),
          tooltip: 'Hapus foto terpilih',
          onPressed: () => _hapusTerpilih(context, provider),
        ),
      ],
    );
  }

  Future<void> _hapusTerpilih(
    BuildContext context,
    DokumentasiProvider provider,
  ) async {
    final jumlah = _terpilih.length;
    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Foto Terpilih'),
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
    if (yakin != true || !context.mounted) return;
    provider.hapusBanyak(Set<String>.from(_terpilih));
    _keluarSeleksi();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$jumlah foto dihapus')),
    );
  }

  Widget _itemGaleri(
    BuildContext context,
    DokumentasiProvider provider,
    FotoDokumentasi foto,
  ) {
    return Dismissible(
      key: ValueKey(foto.id),
      direction:
          _modeSeleksi ? DismissDirection.none : DismissDirection.endToStart,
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
        terpilih: _terpilih.contains(foto.id),
        onTap: () => _modeSeleksi ? _alihSeleksi(foto) : _bukaDetail(context, foto),
        onLongPress: () =>
            _modeSeleksi ? _alihSeleksi(foto) : _tampilkanOpsi(context, provider, foto),
      ),
    );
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

  void _tampilkanOpsi(
    BuildContext context,
    DokumentasiProvider provider,
    FotoDokumentasi foto,
  ) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.visibility),
              title: const Text('Lihat Detail'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _bukaDetail(context, foto);
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Ubah Judul'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tampilkanDialogUbahJudul(context, provider, foto);
              },
            ),
            ListTile(
              leading: const Icon(Icons.checklist),
              title: const Text('Pilih Banyak'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _alihSeleksi(foto);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text('Hapus Foto'),
              onTap: () async {
                Navigator.of(sheetContext).pop();
                final yakin = await _konfirmasiHapus(context, foto);
                if (yakin) provider.hapusFoto(foto.id);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _tampilkanDialogUbahJudul(
    BuildContext context,
    DokumentasiProvider provider,
    FotoDokumentasi foto,
  ) async {
    final controller = TextEditingController(text: foto.judul);
    final judulBaru = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ubah Judul Foto'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Judul foto',
            hintText: 'Masukkan judul baru',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () {
              final nilai = controller.text.trim();
              if (nilai.isEmpty) return; // validasi: judul tidak boleh kosong
              Navigator.of(dialogContext).pop(nilai);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (judulBaru == null || judulBaru == foto.judul) return;
    if (!context.mounted) return;
    context.read<DokumentasiProvider>().ubahJudul(foto.id, judulBaru);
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
              leading: const Icon(Icons.photo_library),
              title: const Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tambahFoto(context, dariKamera: false);
              },
            ),
            ListTile(
              leading: const Icon(Icons.videocam),
              title: const Text('Kamera Langsung (Preview)'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _bukaKameraLangsung(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _bukaKameraLangsung(BuildContext context) async {
    final status = await mintaIzinKamera();
    if (!context.mounted) return;
    if (status == StatusIzin.ditolak) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Izin ditolak. Aktifkan izin untuk melanjutkan.'),
        ),
      );
      return;
    }
    if (status == StatusIzin.ditolakPermanen) {
      await _tampilkanDialogPengaturan(context);
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const KameraPreviewScreen()),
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
          content: Text('Izin ditolak. Aktifkan izin untuk melanjutkan.'),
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
}
