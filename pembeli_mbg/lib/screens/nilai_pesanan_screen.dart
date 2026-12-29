import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import '../services/order_service.dart';
import '../widgets/mbg_background.dart';

class NilaiPesananScreen extends StatefulWidget {
  final int? orderId;
  final int? productId;
  final String? productName;
  final String? productPrice;
  final String? productImage;
  final Map<String, dynamic>? existingReview;
  final bool isFromConfirmReceived;

  const NilaiPesananScreen({
    super.key,
    this.orderId,
    this.productId,
    this.productName,
    this.productPrice,
    this.productImage,
    this.existingReview,
    this.isFromConfirmReceived = false,
  });

  @override
  State<NilaiPesananScreen> createState() => _NilaiPesananScreenState();
}

class _NilaiPesananScreenState extends State<NilaiPesananScreen> {
  int _selectedRating = 0;
  final TextEditingController _reviewController = TextEditingController();
  bool _isSubmitted = false;
  bool _isSubmitting = false;
  String? _reviewImageBase64;
  String _reviewerHandle = '@pembeli';
  String? _reviewerAvatar;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final existing = widget.existingReview;
    if (existing != null) {
      _isSubmitted = true;
      _selectedRating = (existing['rating'] as num?)?.toInt() ?? 5;
      _reviewController.text = (existing['comment'] ?? '').toString();
      final img = existing['image']?.toString();
      if (img != null && img.isNotEmpty) {
        _reviewImageBase64 = img;
      }
    }
    _reviewController.addListener(() {
      if (mounted) setState(() {});
    });
    _loadBuyerProfile();
  }

  Future<void> _loadBuyerProfile() async {
    try {
      final me = await ApiService.getMe();
      final user = me['user'] as Map<String, dynamic>?;
      if (!mounted || user == null) return;
      final uname = (user['username'] ?? user['name'] ?? 'pembeli').toString().trim();
      setState(() {
        _reviewerHandle = uname.startsWith('@') ? uname : '@$uname';
        _reviewerAvatar = user['avatar']?.toString();
      });
    } catch (_) {}
  }

  Future<void> _pickReviewPhoto() async {
    if (_isSubmitted) return;
    try {
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 720,
        maxHeight: 720,
        imageQuality: 70,
      );
      if (picked != null && mounted) {
        final bytes = await picked.readAsBytes();
        setState(() {
          _reviewImageBase64 = 'data:image/jpeg;base64,${base64Encode(bytes)}';
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  bool get _isFormFilled => _selectedRating > 0 || _reviewController.text.trim().isNotEmpty;

  void _handleStarTap(int index) {
    if (_isSubmitted) return;
    setState(() {
      _selectedRating = index;
    });
  }

  Future<void> _handleKirimPenilaian() async {
    if (_isSubmitted) {
      Navigator.pop(context, true);
      return;
    }

    if (!_isFormFilled || _isSubmitting) return;

    final finalRating = _selectedRating == 0 ? 5 : _selectedRating;
    final comment = _reviewController.text.trim();
    setState(() => _isSubmitting = true);

    try {
      if (widget.orderId != null && widget.productId != null) {
        await ApiService.submitOrderReview(
          orderId: widget.orderId!,
          productId: widget.productId!,
          rating: finalRating,
          comment: comment,
          image: _reviewImageBase64,
        );
      } else {
        await ApiService.submitReview(
          productName: widget.productName ?? 'Produk',
          rating: finalRating,
          comment: comment,
          image: _reviewImageBase64,
        );
      }
      await OrderService.instance.syncFromApi();
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _isSubmitted = true;
        if (_selectedRating == 0) {
          _selectedRating = 5;
        }
      });
      _showSuccessBubble();
      if (widget.isFromConfirmReceived) {
        Future.delayed(const Duration(milliseconds: 1400), () {
          if (mounted) {
            Navigator.pop(context, true);
          }
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.redAccent,
          content: Text('Gagal mengirim ulasan: ${e.toString().replaceFirst('Exception: ', '')}'),
        ),
      );
    }
  }

  /// Menampilkan bubble ceklis floating di layar sesuai screenshot pengguna
  void _showSuccessBubble() {
    final overlay = Overlay.of(context);
    late OverlayEntry entry;

    entry = OverlayEntry(
      builder: (context) => Stack(
        children: [
          // Dim backdrop
          Positioned.fill(
            child: Container(
              color: Colors.black.withValues(alpha: 0.18),
            ),
          ),
          Center(
            child: Material(
              color: Colors.transparent,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.82, end: 1.0),
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutBack,
                builder: (context, scale, child) => Transform.scale(
                  scale: scale,
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 52),
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 26),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDEDED),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: const [
                        BoxShadow(
                          color: Color.fromRGBO(0, 0, 0, 0.16),
                          blurRadius: 22,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(
                          Icons.check_rounded,
                          color: Color(0xFF00C058),
                          size: 56,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'Penilaian Anda Sudah diunggah',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF1E2022),
                            fontSize: 15.0,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    overlay.insert(entry);

    Future.delayed(const Duration(milliseconds: 1800), () {
      entry.remove();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: MbgBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const SizedBox(height: 12),
              // Floating Header Pill (Nilai Pesanan / Penilaian Saya)
              _buildHeaderPill(
                context,
                _isSubmitted ? 'Penilaian Saya' : 'Nilai Pesanan',
              ),
              const SizedBox(height: 20),

              // Scrollable Review Content
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  children: [
                    _buildMainCard(),
                  ],
                ),
              ),

              // Bottom Button "Kirim Penilaian"
              _buildBottomButton(),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  /// Floating Header Pill Sesuai Figma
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

  /// Main Card (Input State atau Submitted State)
  Widget _buildMainCard() {
    return Container(
      padding: const EdgeInsets.all(20),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Profil Pembeli jika sudah dikirim / mode Lihat Penilaian
          if (_isSubmitted) ...[
            Row(
              children: [
                ClipOval(
                  child: SizedBox(
                    width: 36,
                    height: 36,
                    child: _buildDynamicImage(_reviewerAvatar, fallbackIcon: Icons.person),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  _reviewerHandle,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E2022),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
          ],

          // Baris Produk Real-Time + Harga + Bintang
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Gambar Produk dalam kontainer hijau muda
              Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: const Color(0xFFD4E7D0),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: _buildDynamicImage(
                    widget.productImage,
                    fallbackIcon: Icons.shopping_bag_outlined,
                  ),
                ),
              ),
              const SizedBox(width: 14),

              // Detail Info Produk
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (widget.productName ?? 'Produk').replaceAll('\n', ' '),
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1E2022),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.productPrice ?? 'Rp0',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFC47D2B),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // 5 Bintang Interaktif (Bisa diisi full warna kuning)
                    Row(
                      children: List.generate(5, (index) {
                        final starIndex = index + 1;
                        final isFilled = starIndex <= _selectedRating;

                        return GestureDetector(
                          onTap: () => _handleStarTap(starIndex),
                          behavior: HitTestBehavior.opaque,
                          child: Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: Icon(
                              isFilled ? Icons.star : Icons.star_border_rounded,
                              color: const Color(0xFFFFB800),
                              size: 22,
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          const Divider(height: 1, color: Color(0xFFCBD5E1)),
          const SizedBox(height: 14),

          // Jika BELUM dikirim: Tampilkan Tombol Kamera + Box Tulis Ulasan
          if (!_isSubmitted) ...[
            // Tombol Upload Foto Kamera (Kontainer hijau muda)
            GestureDetector(
              onTap: _pickReviewPhoto,
              behavior: HitTestBehavior.opaque,
              child: Container(
                width: double.infinity,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFD7E8D7),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: const [
                    BoxShadow(
                      color: Color.fromRGBO(0, 0, 0, 0.04),
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.camera_alt,
                        color: Color(0xFF5A7E5A),
                        size: 24,
                      ),
                      if (_reviewImageBase64 != null) ...[
                        const SizedBox(width: 8),
                        const Text(
                          '1 Foto Dipilih',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF4A6E4A),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Label "Tulis ulasan minimal 10 karakter"
            const Text(
              'Tulis ulasan minimal 10 karakter',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 8),

            // Box Input Ulasan Abu-Abu Sesuai Figma
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFDCDCDC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: _reviewController,
                maxLines: 8,
                minLines: 6,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF1E2022),
                  height: 1.4,
                ),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                  hintText:
                      'Kualitas :\nKetahanan :\n\nBantu Pengguna lain membuat pilihan yang lebih baik dengan membagikan penilaianmu!',
                  hintStyle: TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF666666),
                    height: 1.45,
                  ),
                ),
              ),
            ),
          ] else ...[
            if (_reviewImageBase64 != null && _reviewImageBase64!.isNotEmpty) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  height: 150,
                  width: double.infinity,
                  child: _buildDynamicImage(_reviewImageBase64, fallbackIcon: Icons.image_outlined),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF4F6F5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _reviewController.text.trim().isNotEmpty
                    ? _reviewController.text.trim()
                    : 'Pembeli memberikan rating $_selectedRating bintang.',
                style: const TextStyle(
                  fontSize: 13.5,
                  color: Color(0xFF1E2022),
                  height: 1.45,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDynamicImage(String? rawImage, {required IconData fallbackIcon}) {
    final img = (rawImage ?? '').trim();
    Widget fallback() => Container(
          color: const Color(0xFFE8F5E9),
          alignment: Alignment.center,
          child: Icon(fallbackIcon, color: const Color(0xFF01A852), size: 32),
        );

    if (img.startsWith('data:image')) {
      final idx = img.indexOf('base64,');
      if (idx != -1) {
        try {
          return Image.memory(
            base64Decode(img.substring(idx + 7)),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => fallback(),
          );
        } catch (_) {}
      }
    } else if (img.startsWith('http://') || img.startsWith('https://')) {
      return Image.network(
        img,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback(),
      );
    } else if (img.startsWith('assets/')) {
      return Image.asset(
        img,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback(),
      );
    }
    return fallback();
  }

  /// Tombol Bawah "Kirim Penilaian" / "Batalkan Penilaian & Lanjut Penilaian" / "Kembali"
  Widget _buildBottomButton() {
    final isGreen = _isSubmitted || _isFormFilled;

    if (widget.isFromConfirmReceived && !_isSubmitted) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 48,
                child: OutlinedButton(
                  onPressed: _isSubmitting ? null : () => Navigator.pop(context, false),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFF94A3B8), width: 1.4),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Batalkan Penilaian',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF475569),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: (isGreen && !_isSubmitting) ? _handleKirimPenilaian : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isGreen ? const Color(0xFF86BA86) : const Color(0xFFA3A3A3),
                    disabledBackgroundColor: const Color(0xFFA3A3A3),
                    foregroundColor: const Color(0xFF1E2022),
                    elevation: 3,
                    shadowColor: Colors.black26,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    _isSubmitting ? 'Mengirim...' : 'Lanjut Penilaian',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E2022),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: SizedBox(
        width: double.infinity,
        height: 48,
        child: ElevatedButton(
          onPressed: (isGreen && !_isSubmitting) ? _handleKirimPenilaian : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: isGreen ? const Color(0xFF86BA86) : const Color(0xFFA3A3A3),
            disabledBackgroundColor: const Color(0xFFA3A3A3),
            foregroundColor: const Color(0xFF1E2022),
            elevation: 3,
            shadowColor: Colors.black26,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: Text(
            _isSubmitting ? 'Mengirim...' : (_isSubmitted ? 'Kembali' : 'Kirim Penilaian'),
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1E2022),
            ),
          ),
        ),
      ),
    );
  }
}
