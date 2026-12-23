import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import '../widgets/mbg_background.dart';
import '../widgets/penjual_capsule_header.dart';
import 'informasi_toko_screen.dart';
import 'informasi_pemilik_akun_screen.dart';
import 'keuangan_pembayaran_screen.dart';
import 'bantuan_pengaturan_screen.dart';

class PenjualProfileScreen extends StatefulWidget {
  final VoidCallback onLogout;

  const PenjualProfileScreen({
    super.key,
    required this.onLogout,
  });

  @override
  State<PenjualProfileScreen> createState() => _PenjualProfileScreenState();
}

class _PenjualProfileScreenState extends State<PenjualProfileScreen> {
  // Brand colors
  static const Color textDarkGreen = Color(0xFF1F4827);
  static const Color buttonBgColor = Color(0xFFF1EDED);

  // Store & Owner Information state
  String _namaToko = '';
  String _deskripsiToko = '';
  String _noTeleponToko = '';
  String _alamatToko = '';
  String _statusToko = '';

  String _namaPemilik = '';
  String _noTelepon = '';
  String _email = '';
  String _password = '';

  String _currentLanguage = 'Bahasa Indonesia';

  String? _storeAvatar;
  bool _isUploadingAvatar = false;

  @override
  void initState() {
    super.initState();
    _loadProfileAndStore();
  }

  Future<void> _loadProfileAndStore() async {
    try {
      final me = await ApiService.getMe();
      final user = me['user'] as Map<String, dynamic>?;
      final store = user?['store'] as Map<String, dynamic>?;
      final dbAvatar = (store?['avatar'] ?? user?['avatar'] ?? '').toString();
      final avatar = dbAvatar.isNotEmpty
          ? dbAvatar
          : ApiService.resolveStoreAvatar(store?['name']?.toString());
      if (mounted) {
        setState(() {
          _storeAvatar = avatar;
          _namaToko = (store?['name'] ?? '').toString();
          _deskripsiToko = (store?['description'] ?? '').toString();
          _noTeleponToko = (store?['phone'] ?? '').toString();
          _alamatToko = (store?['address'] ?? '').toString();
          _statusToko = (store?['is_open'] == false) ? 'Tutup' : 'Buka';

          _namaPemilik = (user?['name'] ?? '').toString();
          _noTelepon = (user?['phone'] ?? '').toString();
          _email = (user?['email'] ?? '').toString();
        });
      }
    } catch (_) {}
  }

  final ImagePicker _picker = ImagePicker();

  Future<void> _pickAvatar() async {
    if (_isUploadingAvatar) return;
    try {
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 320,
        maxHeight: 320,
        imageQuality: 75,
      );
      if (picked != null) {
        setState(() => _isUploadingAvatar = true);
        final bytes = await picked.readAsBytes();
        final dataUri = 'data:image/jpeg;base64,${base64Encode(bytes)}';
        await ApiService.updateProfile(avatar: dataUri);
        if (!mounted) return;
        setState(() {
          _storeAvatar = dataUri;
          _isUploadingAvatar = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Foto profil berhasil disimpan ke database!'),
            backgroundColor: Color(0xFF00AA5B),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUploadingAvatar = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengubah foto: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Widget _buildStoreAvatarWidget() {
    if (_isUploadingAvatar) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF00AA5B)),
      );
    }
    final av = _storeAvatar;
    if (av != null && av.startsWith('data:image')) {
      final idx = av.indexOf('base64,');
      if (idx != -1) {
        try {
          return Image.memory(base64Decode(av.substring(idx + 7)), fit: BoxFit.cover);
        } catch (_) {}
      }
    }
    if (av != null && (av.startsWith('http://') || av.startsWith('https://'))) {
      return Image.network(
        av,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _defaultStoreAvatarIcon(),
      );
    }
    if (av != null && av.isNotEmpty) {
      return Image.asset(
        av,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _defaultStoreAvatarIcon(),
      );
    }
    return _defaultStoreAvatarIcon();
  }

  Widget _defaultStoreAvatarIcon() {
    return Container(
      color: const Color(0xFFE5E7EB),
      child: const Icon(
        Icons.storefront,
        size: 46,
        color: Color(0xFF9CA3AF),
      ),
    );
  }

  Future<void> _showInformasiUtamaToko() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => InformasiTokoScreen(
          initialNama: _namaToko,
          initialDeskripsi: _deskripsiToko,
          initialTelepon: _noTeleponToko,
          initialAlamat: _alamatToko,
          initialStatus: _statusToko,
        ),
      ),
    );

    if (result != null && mounted) {
      final nextNama = (result['nama'] as String?)?.trim() ?? _namaToko;
      final nextDeskripsi = (result['deskripsi'] as String?)?.trim() ?? _deskripsiToko;
      final nextTelepon = (result['telepon'] as String?)?.trim() ?? _noTeleponToko;
      final nextAlamat = (result['alamat'] as String?)?.trim() ?? _alamatToko;
      final nextStatus = (result['status'] as String?)?.trim() ?? _statusToko;

      setState(() {
        if (nextNama.isNotEmpty) _namaToko = nextNama;
        if (nextDeskripsi.isNotEmpty) _deskripsiToko = nextDeskripsi;
        if (nextTelepon.isNotEmpty) _noTeleponToko = nextTelepon;
        if (nextAlamat.isNotEmpty) _alamatToko = nextAlamat;
        if (nextStatus.isNotEmpty) _statusToko = nextStatus;
      });

      try {
        await ApiService.updateStore(
          name: _namaToko.isNotEmpty ? _namaToko : null,
          description: _deskripsiToko,
          phone: _noTeleponToko,
          address: _alamatToko,
          isOpen: _statusToko != 'Tutup',
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.redAccent,
            content: Text('Gagal menyimpan ke server: ${e.toString().replaceFirst('Exception: ', '')}'),
          ),
        );
      }
    }
  }

  Future<void> _showInformasiPemilikAkun() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => InformasiPemilikAkunScreen(
          initialNama: _namaPemilik,
          initialTelepon: _noTelepon,
          initialEmail: _email,
          initialPassword: _password,
        ),
      ),
    );

    if (result != null && mounted) {
      final nextNama = (result['nama'] as String?)?.trim() ?? _namaPemilik;
      final nextTelepon = (result['telepon'] as String?)?.trim() ?? _noTelepon;
      final nextEmail = (result['email'] as String?)?.trim() ?? _email;
      final nextPassword = (result['password'] as String?) ?? _password;

      setState(() {
        if (nextNama.isNotEmpty) _namaPemilik = nextNama;
        if (nextTelepon.isNotEmpty) _noTelepon = nextTelepon;
        if (nextEmail.isNotEmpty) _email = nextEmail;
        if (nextPassword.isNotEmpty) _password = nextPassword;
      });

      try {
        await ApiService.updateProfile(
          name: _namaPemilik.isNotEmpty ? _namaPemilik : null,
          phone: _noTelepon,
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.redAccent,
            content: Text('Gagal menyimpan ke server: ${e.toString().replaceFirst('Exception: ', '')}'),
          ),
        );
      }
    }
  }

  void _showKeuanganPembayaran() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const KeuanganPembayaranScreen(),
      ),
    );
  }

  void _showBantuanPengaturan() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const BantuanPengaturanScreen(),
      ),
    );
  }

  void _showBahasaSelection() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Pilih Bahasa / Language',
                  style: TextStyle(
                    fontFamily: 'Baloo Tammudu 2',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: textDarkGreen,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  title: const Text('Bahasa Indonesia'),
                  trailing: _currentLanguage == 'Bahasa Indonesia'
                      ? const Icon(Icons.check_circle, color: Color(0xFF00AA5B))
                      : null,
                  onTap: () {
                    setState(() => _currentLanguage = 'Bahasa Indonesia');
                    Navigator.pop(ctx);
                    _showSuccessToast('Bahasa diubah ke Bahasa Indonesia');
                  },
                ),
                ListTile(
                  title: const Text('English (US)'),
                  trailing: _currentLanguage == 'English (US)'
                      ? const Icon(Icons.check_circle, color: Color(0xFF00AA5B))
                      : null,
                  onTap: () {
                    setState(() => _currentLanguage = 'English (US)');
                    Navigator.pop(ctx);
                    _showSuccessToast('Language changed to English');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Konfirmasi Keluar',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: const Text('Apakah Anda yakin ingin keluar dari akun toko?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pop(context);
                widget.onLogout();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );
  }

  void _showSuccessToast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF00AA5B),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MbgBackground(
        child: SafeArea(
          child: Column(
            children: [
              // 1. Top Capsule Header: "Profil"
              PenjualCapsuleHeader(
                title: 'Profil',
                onBack: () => Navigator.pop(context),
              ),

              // 2. Profile Content (Scrollable)
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      const SizedBox(height: 14),

                      // Circular Avatar with Green Border & Edit Badge
                      Center(
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            // Circular Avatar
                            GestureDetector(
                              onTap: _pickAvatar,
                              child: Container(
                                width: 116,
                                height: 116,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFF00AA5B),
                                    width: 3.0,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color.fromRGBO(0, 0, 0, 0.18),
                                      offset: Offset(0, 4),
                                      blurRadius: 8.0,
                                    ),
                                  ],
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: _buildStoreAvatarWidget(),
                              ),
                            ),

                            // Small Edit Icon Badge (Bottom-Right of Avatar)
                            Positioned(
                              right: 2,
                              bottom: 4,
                              child: GestureDetector(
                                onTap: _pickAvatar,
                                behavior: HitTestBehavior.opaque,
                                child: Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(7),
                                    border: Border.all(
                                      color: const Color(0xFF00AA5B),
                                      width: 1.5,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color.fromRGBO(0, 0, 0, 0.20),
                                        offset: Offset(0, 2),
                                        blurRadius: 4.0,
                                      ),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child: const Icon(
                                    Icons.edit_outlined,
                                    size: 16,
                                    color: Color(0xFF00AA5B),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 26),

                      // MENU PILL 1: Informasi Utama Toko
                      _buildProfileMenuPill(
                        title: 'Informasi Utama Toko',
                        onTap: _showInformasiUtamaToko,
                      ),
                      const SizedBox(height: 11),

                      // MENU PILL 2: Informasi Pemilik Akun
                      _buildProfileMenuPill(
                        title: 'Informasi Pemilik Akun',
                        onTap: _showInformasiPemilikAkun,
                      ),
                      const SizedBox(height: 11),

                      // MENU PILL 3: Keuangan & Pembayaran
                      _buildProfileMenuPill(
                        title: 'Keuangan & Pembayaran',
                        onTap: _showKeuanganPembayaran,
                      ),
                      const SizedBox(height: 11),

                      // MENU PILL 4: Bantuan & Pengaturan Lainnya
                      _buildProfileMenuPill(
                        title: 'Bantuan & Pengaturan Lainnya',
                        onTap: _showBantuanPengaturan,
                      ),
                      const SizedBox(height: 11),

                      // MENU PILL 5: Bahasa/Language
                      _buildProfileMenuPill(
                        title: 'Bahasa/Language',
                        onTap: _showBahasaSelection,
                      ),
                      const SizedBox(height: 11),

                      // MENU PILL 6: Log Out
                      _buildProfileMenuPill(
                        title: 'Log Out',
                        onTap: _confirmLogout,
                      ),
                      const SizedBox(height: 36),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Single Profile Capsule Menu Pill matching Figma exactly
  Widget _buildProfileMenuPill({
    required String title,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          color: buttonBgColor,
          borderRadius: BorderRadius.circular(28),
          boxShadow: const [
            BoxShadow(
              color: Color.fromRGBO(0, 0, 0, 0.09),
              offset: Offset(0, 4),
              blurRadius: 8.0,
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            color: textDarkGreen,
            letterSpacing: -0.2,
          ),
        ),
      ),
    );
  }
}
