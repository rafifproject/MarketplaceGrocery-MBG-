import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import '../widgets/mbg_background.dart';
import '../widgets/penjual_capsule_header.dart';

class RiwayatPenarikanDanaScreen extends StatefulWidget {
  const RiwayatPenarikanDanaScreen({super.key});

  @override
  State<RiwayatPenarikanDanaScreen> createState() => _RiwayatPenarikanDanaScreenState();
}

class _RiwayatPenarikanDanaScreenState extends State<RiwayatPenarikanDanaScreen> {
  static const Color textDarkGreen = Color(0xFF1F4827);
  static const Color cardBg = Color(0xFFF4F1F1);
  static const Color successGreen = Color(0xFF8DB88D);
  static const Color failRed = Color(0xFFD98080);

  bool _isLoading = true;
  List<Map<String, dynamic>> _withdrawals = [];

  @override
  void initState() {
    super.initState();
    _loadWithdrawals();
  }

  Future<void> _loadWithdrawals() async {
    try {
      final wallet = await ApiService.getWallet();
      final raw = (wallet['withdrawals'] as List<dynamic>?) ?? [];
      if (!mounted) return;
      setState(() {
        _withdrawals = raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  String _formatRupiah(int amount) {
    final s = amount.abs().toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return '-Rp$buf,00';
  }

  String _formatTanggal(String? raw) {
    if (raw == null || raw.isEmpty) return '-';
    final dt = DateTime.tryParse(raw)?.toLocal();
    if (dt == null) return raw;
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}, $hh:$mm WIB';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MbgBackground(
        child: SafeArea(
          child: Column(
            children: [
              PenjualCapsuleHeader(
                title: 'Riwayat Penarikan Dana',
                onBack: () => Navigator.pop(context),
              ),

              const SizedBox(height: 16),

              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: Color(0xFF00AA5B)),
                      )
                    : _withdrawals.isEmpty
                        ? RefreshIndicator(
                            onRefresh: _loadWithdrawals,
                            child: ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: const [
                                SizedBox(height: 120),
                                Icon(Icons.receipt_long_outlined, size: 52, color: Color(0xFF94A3B8)),
                                SizedBox(height: 12),
                                Center(
                                  child: Text(
                                    'Belum ada riwayat penarikan dana.',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _loadWithdrawals,
                            child: ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(
                                parent: BouncingScrollPhysics(),
                              ),
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                              itemCount: _withdrawals.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 14),
                              itemBuilder: (context, index) {
                                final w = _withdrawals[index];
                                final bank = (w['bank_account'] as Map<String, dynamic>?) ?? <String, dynamic>{};
                                final bankName = (bank['bank_name'] ?? 'Rekening').toString();
                                final amount = (w['amount'] as num?)?.toInt() ?? 0;
                                final status = (w['status'] ?? 'pending').toString();
                                final isSuccess = status != 'rejected';
                                final statusLabel = switch (status) {
                                  'approved' => 'Berhasil',
                                  'rejected' => 'Gagal',
                                  _ => 'Diproses',
                                };
                                return _buildRiwayatCard(
                                  tujuan: 'Tarik ke $bankName',
                                  nominal: _formatRupiah(amount),
                                  tanggal: _formatTanggal(w['created_at']?.toString()),
                                  isSuccess: isSuccess,
                                  statusLabel: statusLabel,
                                );
                              },
                            ),
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRiwayatCard({
    required String tujuan,
    required String nominal,
    required String tanggal,
    required bool isSuccess,
    required String statusLabel,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.07),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Info row
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tujuan,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1A1A1A),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tanggal,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF7A7A7A),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  nominal,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1A1A1A),
                  ),
                ),
              ],
            ),
          ),

          // Status badge bar
          Container(
            width: double.infinity,
            height: 32,
            decoration: BoxDecoration(
              color: isSuccess ? successGreen : failRed,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(16),
              ),
            ),
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              statusLabel,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

