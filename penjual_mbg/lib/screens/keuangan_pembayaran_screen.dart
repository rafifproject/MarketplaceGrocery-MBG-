import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/mbg_background.dart';
import '../widgets/penjual_capsule_header.dart';
import 'detail_rekening_screen.dart';
import 'pin_transaksi_screen.dart';
import 'riwayat_penarikan_dana_screen.dart';
import 'metode_pembayaran_toko_screen.dart';

class KeuanganPembayaranScreen extends StatefulWidget {
  const KeuanganPembayaranScreen({super.key});

  @override
  State<KeuanganPembayaranScreen> createState() =>
      _KeuanganPembayaranScreenState();
}

class _KeuanganPembayaranScreenState extends State<KeuanganPembayaranScreen> {
  // Brand colors matching Figma exactly
  static const Color brandGreen = Color(0xFF9FC89F);
  static const Color textDarkGreen = Color(0xFF1F4827);
  static const Color buttonBgColor = Color(0xFFF1EDED);
  static const Color labelTextColor = Color(0xFF4A4A4A);

  // Accounts state matching Figma screens
  String _danaNamaBank = 'DANA';
  String _danaJenisLayanan = 'E-wallet';
  String _danaNomorAkun = '0834xxxxxxxxx';
  String _danaNamaPemilik = 'Rusdi Wara Wiri';

  String _bsiNamaBank = 'Bank Syariah Indonesia (BSI)';
  String _bsiJenisLayanan = 'E-wallet';
  String _bsiNomorAkun = '734*********';
  String _bsiNamaPemilik = 'Rusdi Wara Wiri';

  bool _danaDeleted = false;
  bool _bsiDeleted = false;
  bool _isLoadingAccounts = true;
  List<Map<String, dynamic>> _bankAccounts = [];

  @override
  void initState() {
    super.initState();
    _loadBankAccounts();
  }

  Future<void> _loadBankAccounts() async {
    try {
      final wallet = await ApiService.getWallet();
      final raw = (wallet['bank_accounts'] as List<dynamic>?) ?? [];
      if (!mounted) return;
      setState(() {
        _bankAccounts = raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _isLoadingAccounts = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingAccounts = false);
    }
  }

  Future<void> _navigateToDetail(AccountType type) async {
    final isDana = type == AccountType.dana;
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => DetailRekeningScreen(
          accountType: type,
          initialNamaBank: isDana ? _danaNamaBank : _bsiNamaBank,
          initialJenisLayanan: isDana ? _danaJenisLayanan : _bsiJenisLayanan,
          initialNomorAkun: isDana ? _danaNomorAkun : _bsiNomorAkun,
          initialNamaPemilik: isDana ? _danaNamaPemilik : _bsiNamaPemilik,
        ),
      ),
    );

    if (result != null && mounted) {
      if (result['deleted'] == true) {
        setState(() {
          if (isDana) {
            _danaDeleted = true;
          } else {
            _bsiDeleted = true;
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${isDana ? 'DANA' : 'BSI'} berhasil dihapus'),
            backgroundColor: const Color(0xFF00AA5B),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        setState(() {
          if (isDana) {
            _danaNamaBank = result['namaBank'] ?? _danaNamaBank;
            _danaJenisLayanan = result['jenisLayanan'] ?? _danaJenisLayanan;
            _danaNomorAkun = result['nomorAkun'] ?? _danaNomorAkun;
            _danaNamaPemilik = result['namaPemilik'] ?? _danaNamaPemilik;
          } else {
            _bsiNamaBank = result['namaBank'] ?? _bsiNamaBank;
            _bsiJenisLayanan = result['jenisLayanan'] ?? _bsiJenisLayanan;
            _bsiNomorAkun = result['nomorAkun'] ?? _bsiNomorAkun;
            _bsiNamaPemilik = result['namaPemilik'] ?? _bsiNamaPemilik;
          }
        });
      }
    }
  }


  void _showTambahRekeningSheet() {
    String selectedType = 'Bank BSI';
    final nomorCtrl = TextEditingController();
    final namaCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final isValid = nomorCtrl.text.trim().isNotEmpty &&
                namaCtrl.text.trim().isNotEmpty;

            return SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  18,
                  20,
                  MediaQuery.of(ctx).viewInsets.bottom + 20,
                ),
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
                      'Tambah Rekening / E-Wallet',
                      style: TextStyle(
                        fontFamily: 'Baloo Tammudu 2',
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: textDarkGreen,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Pilih Bank / E-Wallet',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: labelTextColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 50,
                      decoration: BoxDecoration(
                        color: buttonBgColor,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      alignment: Alignment.centerLeft,
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedType,
                          isExpanded: true,
                          items: const [
                            DropdownMenuItem(value: 'Bank BSI', child: Text('Bank BSI (Syariah)')),
                            DropdownMenuItem(value: 'Bank BCA', child: Text('Bank Central Asia (BCA)')),
                            DropdownMenuItem(value: 'Bank BRI', child: Text('Bank Rakyat Indonesia (BRI)')),
                            DropdownMenuItem(value: 'Bank Mandiri', child: Text('Bank Mandiri')),
                            DropdownMenuItem(value: 'DANA', child: Text('DANA E-Wallet')),
                            DropdownMenuItem(value: 'GoPay', child: Text('GoPay')),
                            DropdownMenuItem(value: 'OVO', child: Text('OVO')),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              setSheetState(() {
                                selectedType = val;
                              });
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Nomor Rekening / HP',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: labelTextColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 50,
                      decoration: BoxDecoration(
                        color: buttonBgColor,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      alignment: Alignment.centerLeft,
                      child: TextField(
                        controller: nomorCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setSheetState(() {}),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          hintText: 'Masukkan nomor rekening',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Nama Pemilik Rekening',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: labelTextColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 50,
                      decoration: BoxDecoration(
                        color: buttonBgColor,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      alignment: Alignment.centerLeft,
                      child: TextField(
                        controller: namaCtrl,
                        onChanged: (_) => setSheetState(() {}),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          hintText: 'Sesuai buku tabungan / akun',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    GestureDetector(
                      onTap: isValid
                          ? () async {
                              final nomor = nomorCtrl.text.trim();
                              final nama = namaCtrl.text.trim();
                              Navigator.pop(ctx);
                              try {
                                await ApiService.storeBankAccount(
                                  bankName: selectedType,
                                  accountNumber: nomor,
                                  accountHolder: nama,
                                  isPrimary: _bankAccounts.isEmpty,
                                );
                                await _loadBankAccounts();
                                if (!mounted) return;
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '$selectedType berhasil ditambahkan!',
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    backgroundColor: const Color(0xFF00AA5B),
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                );
                              } catch (e) {
                                if (!mounted) return;
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Gagal menyimpan rekening: ${e.toString().replaceFirst('Exception: ', '')}',
                                    ),
                                    backgroundColor: Colors.redAccent,
                                  ),
                                );
                              }
                            }
                          : null,
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        width: double.infinity,
                        height: 54,
                        decoration: BoxDecoration(
                          color: isValid ? brandGreen : buttonBgColor,
                          borderRadius: BorderRadius.circular(27),
                          boxShadow: [
                            BoxShadow(
                              color: isValid
                                  ? const Color.fromRGBO(0, 0, 0, 0.20)
                                  : const Color.fromRGBO(0, 0, 0, 0.08),
                              offset: const Offset(0, 3),
                              blurRadius: 6.0,
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Simpan Rekening',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: isValid ? textDarkGreen : Colors.grey.shade500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showPINSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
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
                const SizedBox(height: 18),
                const Text(
                  'PIN Transaksi & Keamanan',
                  style: TextStyle(
                    fontFamily: 'Baloo Tammudu 2',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: textDarkGreen,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.lock_outline, color: textDarkGreen),
                  title: const Text('Status PIN Transaksi', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Aktif (Diperlukan saat penarikan saldo)'),
                  trailing: const Icon(Icons.check_circle, color: Color(0xFF00AA5B)),
                  contentPadding: EdgeInsets.zero,
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.password, color: textDarkGreen),
                  title: const Text('Ubah PIN Transaksi', style: TextStyle(fontWeight: FontWeight.w600)),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  contentPadding: EdgeInsets.zero,
                  onTap: () {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Menu Ubah PIN Transaksi dibuka'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showRiwayatPenarikanSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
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
                const SizedBox(height: 18),
                const Text(
                  'Riwayat Penarikan Dana',
                  style: TextStyle(
                    fontFamily: 'Baloo Tammudu 2',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: textDarkGreen,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.arrow_downward, color: Color(0xFF00AA5B)),
                  title: const Text('Penarikan ke Bank BSI', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('28 Okt 2026, 14:30 WIB'),
                  trailing: const Text(
                    'Rp1.250.000\nBerhasil',
                    textAlign: TextAlign.right,
                    style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF00AA5B)),
                  ),
                  contentPadding: EdgeInsets.zero,
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.arrow_downward, color: Color(0xFF00AA5B)),
                  title: const Text('Penarikan ke DANA', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('20 Okt 2026, 10:15 WIB'),
                  trailing: const Text(
                    'Rp500.000\nBerhasil',
                    textAlign: TextAlign.right,
                    style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF00AA5B)),
                  ),
                  contentPadding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showMetodePembayaranSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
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
                const SizedBox(height: 18),
                const Text(
                  'Metode Pembayaran Toko',
                  style: TextStyle(
                    fontFamily: 'Baloo Tammudu 2',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: textDarkGreen,
                  ),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  value: true,
                  onChanged: (_) {},
                  title: const Text('QRIS Statis & Dinamis', style: TextStyle(fontWeight: FontWeight.w600)),
                  activeTrackColor: const Color(0xFF00AA5B),
                  contentPadding: EdgeInsets.zero,
                ),
                SwitchListTile(
                  value: true,
                  onChanged: (_) {},
                  title: const Text('Transfer Bank (Virtual Account)', style: TextStyle(fontWeight: FontWeight.w600)),
                  activeTrackColor: const Color(0xFF00AA5B),
                  contentPadding: EdgeInsets.zero,
                ),
                SwitchListTile(
                  value: true,
                  onChanged: (_) {},
                  title: const Text('E-Wallet (DANA, GoPay, OVO)', style: TextStyle(fontWeight: FontWeight.w600)),
                  activeTrackColor: const Color(0xFF00AA5B),
                  contentPadding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MbgBackground(
        child: SafeArea(
          child: Column(
            children: [
              // 1. Header Capsule ("Keuangan dan Pembayaran" with Back Button)
              PenjualCapsuleHeader(
                title: 'Keuangan dan Pembayaran',
                onBack: () => Navigator.pop(context),
              ),

              // 2. Content (Scrollable)
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 6),

                      // SECTION 1: Rekening / E-wallet Terdaftar
                      _buildSectionLabel('Rekening / E-wallet Terdaftar'),
                      const SizedBox(height: 8),

                      // Interactive Saved Account Cards Asset with Tappable Detail buttons
                      _buildSavedAccountCardStack(),
                      const SizedBox(height: 16),

                      // Tombol "Tambah" (Green Capsule Button)
                      _buildTambahButton(),
                      const SizedBox(height: 28),

                      // SECTION 2: Manajemen Saldo & Keamanan
                      _buildSectionLabel('Manajemen Saldo & Keamanan'),
                      const SizedBox(height: 12),

                      // MENU PILL 1: PIN Transaksi & Keamanan
                      _buildMenuPill(
                        title: 'PIN Transaksi & Keamanan',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const PinTransaksiScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 11),

                      // MENU PILL 2: Riwayat Penarikan Dana
                      _buildMenuPill(
                        title: 'Riwayat Penarikan Dana',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RiwayatPenarikanDanaScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 11),

                      // MENU PILL 3: Metode Pembayaran Toko
                      _buildMenuPill(
                        title: 'Metode Pembayaran Toko',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const MetodePembayaranTokoScreen(),
                          ),
                        ),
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

  /// Section Label Header
  Widget _buildSectionLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        color: labelTextColor,
        letterSpacing: -0.1,
      ),
    );
  }

  /// Saved Account Cards Stack from real database records
  Widget _buildSavedAccountCardStack() {
    if (_isLoadingAccounts) {
      return const SizedBox(
        height: 120,
        child: Center(
          child: CircularProgressIndicator(color: Color(0xFF00AA5B)),
        ),
      );
    }

    if (_bankAccounts.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
        decoration: BoxDecoration(
          color: const Color(0xFFF4F1F1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: const Column(
          children: [
            Icon(Icons.account_balance_wallet_outlined, size: 36, color: Color(0xFF94A3B8)),
            SizedBox(height: 8),
            Text(
              'Belum ada rekening / e-wallet terdaftar',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: List.generate(_bankAccounts.length, (index) {
        final acc = _bankAccounts[index];
        final bankName = (acc['bank_name'] ?? 'Rekening').toString();
        final number = (acc['account_number'] ?? '-').toString();
        final holder = (acc['account_holder'] ?? '-').toString();
        final isEwallet = bankName.toUpperCase().contains('DANA') ||
            bankName.toUpperCase().contains('OVO') ||
            bankName.toUpperCase().contains('GOPAY');

        final masked = number.length > 4
            ? '${number.substring(0, 4)} **** ${number.substring(number.length - 4)}'
            : number;

        final gradientColors = isEwallet
            ? const [Color(0xFF108EE9), Color(0xFF0066CC)]
            : const [Color(0xFF9AD0B0), Color(0xFFF6D377)];
        final textColor = isEwallet ? Colors.white : const Color(0xFF1F4827);

        return Container(
          margin: EdgeInsets.only(bottom: index == _bankAccounts.length - 1 ? 0 : 12),
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradientColors,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: Color.fromRGBO(0, 0, 0, 0.14),
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    bankName,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                    ),
                  ),
                  GestureDetector(
                    onTap: () async {
                      final accountId = (acc['id'] as num?)?.toInt();
                      final result = await Navigator.push<Map<String, dynamic>>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DetailRekeningScreen(
                            accountType: isEwallet ? AccountType.dana : AccountType.bsi,
                            initialNamaBank: bankName,
                            initialJenisLayanan: isEwallet ? 'E-wallet' : 'Bank',
                            initialNomorAkun: number,
                            initialNamaPemilik: holder,
                          ),
                        ),
                      );
                      if (result == null || !mounted || accountId == null) return;
                      try {
                        if (result['deleted'] == true) {
                          await ApiService.deleteBankAccount(accountId);
                          await _loadBankAccounts();
                          if (!mounted) return;
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(
                              content: Text('$bankName berhasil dihapus!'),
                              backgroundColor: const Color(0xFF00AA5B),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        } else {
                          await ApiService.updateBankAccount(
                            id: accountId,
                            bankName: result['namaBank']?.toString(),
                            accountNumber: result['nomorAkun']?.toString(),
                            accountHolder: result['namaPemilik']?.toString(),
                          );
                          await _loadBankAccounts();
                          if (!mounted) return;
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(
                              content: Text('Rekening berhasil diperbarui!'),
                              backgroundColor: Color(0xFF00AA5B),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      } catch (e) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text('Gagal memproses rekening: ${e.toString().replaceFirst('Exception: ', '')}'),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Text(
                        'Detail',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1F4827),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                masked,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                holder,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: textColor.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  /// Tombol Tambah (Capsule Green Button with 100% Dead-Center Text)
  Widget _buildTambahButton() {
    return GestureDetector(
      onTap: _showTambahRekeningSheet,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          color: brandGreen,
          borderRadius: BorderRadius.circular(28),
          boxShadow: const [
            BoxShadow(
              color: Color.fromRGBO(0, 0, 0, 0.20),
              offset: Offset(0, 4),
              blurRadius: 6.0,
            ),
          ],
        ),
        alignment: Alignment.center,
        child: const Text(
          'Tambah',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: textDarkGreen,
            letterSpacing: -0.2,
          ),
        ),
      ),
    );
  }

  /// Single Menu Pill Card (100% Dead-Center Vertically)
  Widget _buildMenuPill({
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
            fontSize: 16.0,
            fontWeight: FontWeight.w700,
            color: textDarkGreen,
            letterSpacing: -0.2,
          ),
        ),
      ),
    );
  }
}
