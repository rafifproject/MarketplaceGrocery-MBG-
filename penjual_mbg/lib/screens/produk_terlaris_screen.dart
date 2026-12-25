import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/mbg_background.dart';
import '../widgets/penjual_capsule_header.dart';

class ProdukTerlarisScreen extends StatefulWidget {
  final List<Map<String, dynamic>>? products;

  const ProdukTerlarisScreen({super.key, this.products});

  @override
  State<ProdukTerlarisScreen> createState() => _ProdukTerlarisScreenState();
}

class _ProdukTerlarisScreenState extends State<ProdukTerlarisScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _products = [];

  @override
  void initState() {
    super.initState();
    if (widget.products != null) {
      _products = widget.products!;
      _isLoading = false;
    } else {
      _loadTopProducts();
    }
  }

  Future<void> _loadTopProducts() async {
    if (mounted) setState(() => _isLoading = true);
    try {
      final data = await ApiService.getDashboard();
      if (!mounted) return;
      final raw = (data['top_products'] as List<dynamic>?) ?? [];
      final mapped = <Map<String, dynamic>>[];
      for (int i = 0; i < raw.length; i++) {
        final p = Map<String, dynamic>.from(raw[i] as Map);
        mapped.add({
          'rank': i + 1,
          'title': (p['name'] ?? 'Produk').toString(),
          'sold': (p['sold_count'] as num?)?.toInt() ?? 0,
          'image': _resolveImage(p['image']?.toString()),
          'badge': 'assets/images/badge_rank_${i + 1}.png',
        });
      }
      setState(() {
        _products = mapped;
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _resolveImage(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    if (raw.startsWith('data:image')) return raw;
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    if (raw.startsWith('assets/')) return raw;
    if (raw.startsWith('/storage/') || raw.startsWith('storage/')) {
      final host = ApiService.baseUrl.replaceFirst(RegExp(r'/api/?$'), '');
      return raw.startsWith('/') ? '$host$raw' : '$host/$raw';
    }
    return 'assets/images/$raw';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: MbgBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeaderPill(context),
              const SizedBox(height: 24),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 18),
                child: Text(
                  'Produk Terlaris Toko Anda',
                  style: TextStyle(
                    fontFamily: 'Baloo Tammudu 2',
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1B381B),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF1B4E1F),
                        ),
                      )
                    : _products.isEmpty
                        ? Center(
                            child: Text(
                              'Belum ada produk terjual.',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            color: const Color(0xFF1B4E1F),
                            onRefresh: _loadTopProducts,
                            child: ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(
                                parent: BouncingScrollPhysics(),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 18),
                              itemCount: _products.length,
                              itemBuilder: (context, index) {
                                return _buildProductCard(
                                  context,
                                  _products[index],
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

  Widget _buildHeaderPill(BuildContext context) {
    return PenjualCapsuleHeader(
      title: 'Produk Terlaris',
      onBack: () => Navigator.pop(context),
      gradient: PenjualCapsuleHeader.pesananMasukGradient,
      textColor: const Color(0xFF1B4E1F),
      arrowColor: const Color(0xFF1B4E1F),
      fontSize: 20.0,
      height: 52.0,
      iconSize: 24.0,
      margin: const EdgeInsets.fromLTRB(18, 12, 18, 0),
      boxShadow: const [
        BoxShadow(
          color: Color.fromRGBO(0, 0, 0, 0.20),
          offset: Offset(0, 4),
          blurRadius: 8.0,
        ),
      ],
    );
  }

  Widget _buildProductCard(BuildContext context, Map<String, dynamic> item) {
    final title = item['title'] as String? ?? '';
    final sold = item['sold'] ?? 0;
    final image = item['image'] as String? ?? '';
    final badge = item['badge'] as String? ?? 'assets/images/badge_rank_1.png';
    final rank = item['rank'] as int? ?? 1;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F5F5),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.15),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: _buildProductImage(image),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Baloo Tammudu 2',
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E1E1E),
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Total Terjual : $sold pcs',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF555555),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (rank <= 3)
            Image.asset(
              badge,
              width: 34,
              height: 42,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => _rankCircle(rank),
            )
          else
            _rankCircle(rank),
          const SizedBox(width: 4),
        ],
      ),
    );
  }

  Widget _buildProductImage(String raw) {
    final img = raw.trim();
    if (img.startsWith('data:image')) {
      final idx = img.indexOf('base64,');
      if (idx != -1) {
        try {
          return Image.memory(
            base64Decode(img.substring(idx + 7)),
            width: 68,
            height: 68,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _fallbackImage(),
          );
        } catch (_) {}
      }
    } else if (img.startsWith('http://') || img.startsWith('https://')) {
      return Image.network(
        img,
        width: 68,
        height: 68,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _fallbackImage(),
      );
    } else if (img.startsWith('assets/')) {
      return Image.asset(
        img,
        width: 68,
        height: 68,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _fallbackImage(),
      );
    }
    return _fallbackImage();
  }

  Widget _fallbackImage() {
    return Container(
      width: 68,
      height: 68,
      color: Colors.grey.shade200,
      child: const Icon(Icons.shopping_bag_outlined, color: Colors.grey),
    );
  }

  Widget _rankCircle(int rank) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.black, width: 2),
      ),
      alignment: Alignment.center,
      child: Text(
        '$rank',
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
    );
  }
}
