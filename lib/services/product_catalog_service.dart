import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/supabase_config.dart';
import '../models/dummy_models.dart';

/// Item produk tambahan yang dimuat dinamis dari `assets/products_catalog.json`
/// maupun tabel `products` di Supabase (sehingga mudah tambah produk tanpa ubah kode Dart).
class CatalogEntry {
  const CatalogEntry({
    required this.product,
    required this.usageTime, // 'AM', 'PM', atau 'AM_PM'
    required this.targetProfiles, // ['acne', 'oily', 'spots', 'dry', 'normal']
  });

  final Product product;
  final String usageTime;
  final List<String> targetProfiles;

  bool matchesProfile(String profile) =>
      targetProfiles.isEmpty || targetProfiles.contains(profile);

  bool get isMorning => usageTime == 'AM' || usageTime == 'AM_PM';
  bool get isNight => usageTime == 'PM' || usageTime == 'AM_PM';
}

class ProductCatalogService {
  ProductCatalogService._();

  static List<CatalogEntry> _extraEntries = [];
  static bool _loaded = false;

  static List<CatalogEntry> get extraEntries => List.unmodifiable(_extraEntries);

  /// Muat produk tambahan dari `assets/products_catalog.json` lalu gabungkan
  /// dengan tabel `products` di Supabase (jika tabel sudah diisi).
  static Future<void> loadCatalog() async {
    if (_loaded) return;
    _loaded = true;

    final loaded = <CatalogEntry>[];

    // 1. Muat dari file JSON lokal (super mudah diedit tanpa sentuh kode Dart)
    try {
      final raw = await rootBundle.loadString('assets/products_catalog.json');
      final list = jsonDecode(raw) as List<dynamic>;
      for (final item in list) {
        if (item is Map<String, dynamic>) {
          loaded.add(_fromMap(item));
        }
      }
    } catch (e) {
      debugPrint('[ProductCatalogService] Info JSON katalog: $e');
    }

    // 2. Muat dari Supabase tabel `products` (opsional, otomatis jika tersedia)
    try {
      final client = SupabaseConfig.client;
      if (client != null) {
        final rows = await client.from('products').select().limit(50);
        for (final row in rows) {
          loaded.add(_fromMap(Map<String, dynamic>.from(row)));
        }
      }
    } catch (e) {
      debugPrint('[ProductCatalogService] Tabel products Supabase belum aktif: $e');
    }

    _extraEntries = loaded;
  }

  static List<Product> extraForProfile(String profile, {required bool morning}) {
    return _extraEntries
        .where((e) =>
            e.matchesProfile(profile) && (morning ? e.isMorning : e.isNight))
        .map((e) => e.product)
        .toList();
  }

  static CatalogEntry _fromMap(Map<String, dynamic> map) {
    final category = (map['category'] as String? ?? 'Skincare').trim();
    final usageTime =
        (map['usage_time'] as String? ?? 'AM_PM').trim().toUpperCase();
    final rawProfiles = map['target_profiles'] ?? map['target_concerns'];
    final profiles = <String>[];
    if (rawProfiles is List) {
      for (final p in rawProfiles) {
        profiles.add(p.toString().toLowerCase().trim());
      }
    } else if (rawProfiles is String && rawProfiles.isNotEmpty) {
      profiles.addAll(
        rawProfiles.split(',').map((e) => e.toLowerCase().trim()),
      );
    }

    final tint = _parseHex(map['tint_hex'] as String?) ??
        const Color(0xFF6F8BF7);

    final product = Product(
      name: (map['name'] as String? ?? 'Produk Skincare').trim(),
      brand: (map['brand'] as String? ?? 'Carein').trim(),
      category: category,
      ingredient: (map['ingredient'] ?? map['active_ingredients'] ?? '-')
          .toString(),
      reason: (map['reason'] as String? ??
              'Direkomendasikan sesuai profil kondisi kulitmu.')
          .trim(),
      icon: _iconForCategory(category),
      tint: tint,
      price: (map['price'] ?? 'Rp 99.000').toString(),
      size: (map['size'] as String? ?? '50 ml').trim(),
      description: (map['description'] as String? ??
              'Produk perawatan kulit pilihan untuk rutinitas harian.')
          .trim(),
      howToUse: (map['how_to_use'] as String? ??
              'Aplikasikan secara merata pada wajah yang telah dibersihkan.')
          .trim(),
      shopUrl: (map['shop_url'] as String? ?? 'https://shopee.co.id').trim(),
      imageAsset: _normalizeImage(map['image_asset'] ?? map['image_url']),
    );

    return CatalogEntry(
      product: product,
      usageTime: usageTime,
      targetProfiles: profiles,
    );
  }

  static String? _normalizeImage(dynamic raw) {
    if (raw == null) return null;
    final s = raw.toString().trim();
    return s.isEmpty ? null : s;
  }

  static Color? _parseHex(String? hex) {
    if (hex == null || hex.isEmpty) return null;
    final clean = hex.replaceAll('#', '').trim();
    if (clean.length == 6) {
      final val = int.tryParse('FF$clean', radix: 16);
      if (val != null) return Color(val);
    }
    return null;
  }

  static IconData _iconForCategory(String category) {
    final c = category.toLowerCase();
    if (c.contains('cleanser') || c.contains('wash')) {
      return Icons.bubble_chart_rounded;
    }
    if (c.contains('sunscreen') || c.contains('spf')) {
      return Icons.wb_sunny_rounded;
    }
    if (c.contains('serum') || c.contains('essence')) {
      return Icons.science_outlined;
    }
    if (c.contains('moist') || c.contains('cream') || c.contains('gel')) {
      return Icons.water_drop_outlined;
    }
    return Icons.spa_outlined;
  }
}
