import 'package:flutter/material.dart';
import '../widgets/mbg_background.dart';
import 'pembeli_home_screen.dart';

class _TrackingStep {
  final String title;
  final String date;
  final bool isActive;

  const _TrackingStep({
    required this.title,
    required this.date,
    required this.isActive,
  });
}

/// Halaman Status Pengiriman (Tracking Pengiriman Real-Time)
class InformasiOrderScreen extends StatelessWidget {
  final OrderItemData? order;

  const InformasiOrderScreen({super.key, this.order});

  String _formatDateTime(String? raw) {
    if (raw == null || raw.isEmpty || raw == '-') return '-';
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
    return '${dt.day} ${months[dt.month - 1]} ${dt.year} $hh:$mm';
  }

  String _headlineText() {
    final status = order?.rawStatus ?? 'dikemas';
    final est = order?.deliveryTime ?? '20–30 min';
    switch (status) {
      case 'belum_bayar':
        return 'Menunggu Pembayaran';
      case 'belum_diproses':
        return 'Menunggu Konfirmasi Penjual';
      case 'dikemas':
        return 'Estimasi Tiba : $est';
      case 'dikirim':
        return 'Pesanan dalam perjalanan ($est)';
      case 'selesai':
        return 'Pesanan telah diterima';
      case 'dibatalkan':
        return 'Pesanan dibatalkan';
      default:
        return 'Estimasi Tiba : $est';
    }
  }

  List<_TrackingStep> _buildSteps() {
    final status = order?.rawStatus ?? 'belum_diproses';
    final created = _formatDateTime(order?.createdAt);
    final packed = _formatDateTime(order?.updatedAt ?? order?.paidAt ?? order?.createdAt);
    final shipped = _formatDateTime(order?.shippedAt ?? order?.updatedAt ?? order?.createdAt);
    final completed = _formatDateTime(order?.completedAt ?? order?.updatedAt ?? order?.createdAt);

    if (status == 'dibatalkan') {
      return [
        _TrackingStep(
          title: 'Pesanan dibatalkan',
          date: _formatDateTime(order?.updatedAt ?? order?.createdAt),
          isActive: true,
        ),
        _TrackingStep(
          title: 'Pesanan dibuat',
          date: created,
          isActive: false,
        ),
      ];
    }

    if (status == 'selesai') {
      return [
        _TrackingStep(
          title: 'Pesanan telah diterima pembeli',
          date: completed,
          isActive: true,
        ),
        _TrackingStep(
          title: 'Pesanan dalam proses pengantaran',
          date: shipped,
          isActive: false,
        ),
        _TrackingStep(
          title: 'Pesanan Telah diserahkan Ke kurir',
          date: shipped,
          isActive: false,
        ),
        _TrackingStep(
          title: 'Pengirim telah mengatur pengiriman. Menunggu pesanan diserahkan ke pihak jasa kirim.',
          date: packed,
          isActive: false,
        ),
        _TrackingStep(
          title: 'Pesanan dibuat',
          date: created,
          isActive: false,
        ),
      ];
    }

    if (status == 'dikirim') {
      return [
        _TrackingStep(
          title: 'Pesanan dalam proses pengantaran',
          date: shipped,
          isActive: true,
        ),
        _TrackingStep(
          title: 'Pesanan Telah diserahkan Ke kurir',
          date: shipped,
          isActive: false,
        ),
        _TrackingStep(
          title: 'Pengirim telah mengatur pengiriman. Menunggu pesanan diserahkan ke pihak jasa kirim.',
          date: packed,
          isActive: false,
        ),
        _TrackingStep(
          title: 'Pesanan dibuat',
          date: created,
          isActive: false,
        ),
      ];
    }

    if (status == 'dikemas') {
      return [
        _TrackingStep(
          title: 'Pengirim telah mengatur pengiriman. Menunggu pesanan diserahkan ke pihak jasa kirim.',
          date: packed,
          isActive: true,
        ),
        _TrackingStep(
          title: 'Pesanan dibuat',
          date: created,
          isActive: false,
        ),
      ];
    }

    // belum_bayar / belum_diproses: mulai dari Pesanan dibuat
    return [
      _TrackingStep(
        title: 'Pesanan dibuat',
        date: created,
        isActive: true,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final steps = _buildSteps();
    return Scaffold(
      backgroundColor: Colors.white,
      body: MbgBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              // Floating Green Header Pill
              _buildHeaderPill(context, 'Status Pengiriman'),
              const SizedBox(height: 24),

              // Estimasi Tiba & GrabExpress
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _headlineText(),
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1E2022),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      order?.orderCode != null ? 'GrabExpress • ${order!.orderCode}' : 'GrabExpress',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Divider(height: 1, color: Color(0xFFCBD5E1)),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Tracking Card (Timeline)
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [
                        BoxShadow(
                          color: Color.fromRGBO(0, 0, 0, 0.08),
                          blurRadius: 14,
                          offset: Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      children: List.generate(steps.length, (index) {
                        final step = steps[index];
                        final isLast = index == steps.length - 1;
                        return _buildTimelineStep(
                          isFirst: index == 0,
                          isLast: isLast,
                          isActive: step.isActive,
                          title: step.title,
                          date: step.date,
                          showConnectingLine: !isLast,
                        );
                      }),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Floating Green Header Pill
  Widget _buildHeaderPill(BuildContext context, String title) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      height: 56,
      decoration: BoxDecoration(
        color: const Color(0xFF96C496),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.18),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            behavior: HitTestBehavior.opaque,
            child: const Icon(
              Icons.undo_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontFamily: 'Baloo Tammudu 2',
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Timeline Step Component
  Widget _buildTimelineStep({
    bool isFirst = false,
    bool isLast = false,
    required bool isActive,
    required String title,
    required String date,
    required bool showConnectingLine,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Column with Dot and Vertical Connecting Line
        Column(
          children: [
            Container(
              width: isActive ? 14 : 10,
              height: isActive ? 14 : 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isActive ? const Color(0xFFE0AA54) : const Color(0xFFCBD5E1),
              ),
            ),
            if (showConnectingLine)
              Container(
                width: 1.5,
                height: 56,
                color: const Color(0xFFCBD5E1),
              ),
          ],
        ),
        const SizedBox(width: 16),

        // Text Info
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                  color: isActive ? const Color(0xFF1E2022) : const Color(0xFF475569),
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                date,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: Color(0xFF888888),
                ),
              ),
              if (showConnectingLine) const SizedBox(height: 10),
            ],
          ),
        ),
      ],
    );
  }
}
