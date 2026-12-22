import 'package:flutter/material.dart';

import '../models/dummy_models.dart';
import '../theme/app_theme.dart';
import 'product_catalog_service.dart';

/// Service pintar untuk mengkurasi rekomendasi produk skincare
/// yang dipersonalisasi secara spesifik berdasarkan KONDISI UTAMA KULIT
/// (Berminyak, Jerawat, Kering/Dehidrasi, Kusam/Flek, atau Normal/Prima).
class RecommendationService {
  RecommendationService._();

  /// Mendeteksi kategori profil kulit yang paling dominan dari hasil analisis
  static String resolveDominantProfile(AnalysisResult result) {
    double getMetric(String name) {
      try {
        final query = name.toLowerCase();
        final m = result.metrics.firstWhere(
          (m) {
            final l = m.label.toLowerCase();
            return l == query || l.contains(query);
          },
        );
        return m.value * 100;
      } catch (_) {
        return 0.0;
      }
    }

    final score = result.score;
    final acne = getMetric('acne');
    final oiliness = getMetric('oil');
    final dullness = getMetric('dull');
    final spots = getMetric('spot') > 0 ? getMetric('spot') : getMetric('flek');
    final redness =
        getMetric('red') > 0 ? getMetric('red') : getMetric('kemerahan');
    final dryness = getMetric('dry') > 0
        ? getMetric('dry')
        : (result.skinType.toLowerCase().contains('dry') ? 55.0 : 0.0);

    // Kumpulkan skor tiap kategori
    final Map<String, double> problemScores = {
      'acne': acne + (redness * 0.35),
      'oily': oiliness +
          (result.skinType.toLowerCase().contains('oil') ? 25.0 : 0.0),
      'dry': dryness +
          (result.skinType.toLowerCase().contains('dry') ? 30.0 : 0.0),
      'spots': spots + (dullness * 0.5),
    };

    String highestCategory = 'normal';
    double maxScore = 0.0;

    problemScores.forEach((key, val) {
      if (val > maxScore) {
        maxScore = val;
        highestCategory = key;
      }
    });

    if (score >= 80 && maxScore < 30) {
      return 'normal';
    }
    return highestCategory;
  }

  /// Menghasilkan rutinitas skincare (Pagi & Malam) yang langsung disesuaikan
  /// dengan parameter kondisi wajah dominan pengguna, atau profil pilihan manual [overrideProfile].
  static RoutineRecommendation getPersonalizedRoutine(
    AnalysisResult result, {
    String? overrideProfile,
  }) {
    double getMetric(String name) {
      try {
        final query = name.toLowerCase();
        final m = result.metrics.firstWhere(
          (m) {
            final l = m.label.toLowerCase();
            return l == query || l.contains(query);
          },
        );
        return m.value * 100;
      } catch (_) {
        return 0.0;
      }
    }

    final score = result.score;
    final acne = getMetric('acne');
    final oiliness = getMetric('oil');
    final dullness = getMetric('dull');
    final spots = getMetric('spot') > 0 ? getMetric('spot') : getMetric('flek');
    final redness =
        getMetric('red') > 0 ? getMetric('red') : getMetric('kemerahan');
    final dryness = getMetric('dry') > 0
        ? getMetric('dry')
        : (result.skinType.toLowerCase().contains('dry') ? 55.0 : 0.0);
    final texture = getMetric('texture');
    final skinType = result.skinType;

    // Tentukan profil dominan (otomatis AI atau pilihan user)
    final dominantProfile =
        overrideProfile ?? resolveDominantProfile(result);

    String primaryFocus;
    String focusDescription;
    String tierTitle;
    String tierBadge;
    Color tierColor;
    String tierExplanation;
    List<Product> morningProducts;
    List<Product> nightProducts;

    // ═════════════════════════════════════════════════════════════════════════
    // PROFIL 1: KULIT BERMINYAK (Oily Skin / Sebum T-Zone & Pori-Pori)
    // ═════════════════════════════════════════════════════════════════════════
    if (dominantProfile == 'oily') {
      tierTitle = 'Perawatan Khusus Kulit Berminyak (Sebum Control)';
      tierBadge = 'Profil: Kulit Berminyak • Skor $score/100';
      tierColor = AppColors.warning;
      tierExplanation =
          'Hasil analisis mendeteksi kadar minyak aktif (${oiliness.toInt()}%) pada wajah. '
          'Fokus perawatan adalah membersihkan minyak di pori tanpa memicu rasa kesat berlebih, '
          'menggunakan pelembap ringan berbahan dasar air (oil-free), serta sunscreen watery matte yang tidak memicu kilap.';

      primaryFocus = 'Kontrol Minyak Berlebih (Sebum) & Pembersihan Pori';
      focusDescription =
          'Fokus: Meregulasi kelebihan minyak (${oiliness.toInt()}%), membersihkan kotoran pori (${texture.toInt()}%), dan menjaga wajah bebas kilap seharian.';

      morningProducts = [
        Product(
          name: 'Oily Skin Cleanser',
          brand: 'Cetaphil',
          category: 'Cleanser',
          ingredient: 'Niacinamide, Panthenol, Glycerin',
          description:
              'Pembersih wajah berbusa lembut yang terbukti klinis efektif mengangkat sebum dan kotoran pori tanpa mengeringkan area pipi.',
          reason:
              'Membersihkan minyak berlebih di pagi hari pada kulit berminyak (skor $score) agar wajah bebas kilap seharian.',
          icon: Icons.bubble_chart_rounded,
          tint: AppColors.blue,
          price: 'Rp 145.000',
          size: '125 ml',
          howToUse:
              'Pijat lembut ke kulit yang basah selama 30 detik lalu bilas hingga bersih dengan air sejuk.',
          shopUrl: 'https://s.shopee.co.id/2Vt7eVOMZr',
          imageAsset: 'assets/products/cetaphil_gentle_cleanser.png',
        ),
        Product(
          name: 'Oil-Free Ultra-Moisturizing Lotion',
          brand: 'COSRX',
          category: 'Moisturizer',
          ingredient: 'Betula Platyphylla Japonica Juice (Birch Sap) 70%',
          description:
              'Lotion pelembap bebas minyak (oil-free) dengan 70% getah pohon birch yang menyerap cepat tanpa rasa lengket di kulit berminyak.',
          reason:
              'Menghidrasi kulit tanpa menambah produksi sebum, menjaga kelembapan sehat seharian.',
          icon: Icons.water_drop_rounded,
          tint: AppColors.purple,
          price: 'Rp 210.000',
          size: '100 ml',
          howToUse:
              'Oleskan merata ke seluruh wajah setelah cuci muka sebagai pelembap pagi dan siang hari.',
          shopUrl: 'https://s.shopee.co.id/60Rza8sXxi',
          imageAsset: 'assets/products/cosrx_moisturizer.png',
        ),
        Product(
          name: 'UV Aqua Rich Watery Essence SPF 50+',
          brand: 'Biore',
          category: 'Sunscreen',
          ingredient: 'Hyaluronic Acid, Royal Jelly Extract',
          description:
              'Tabir surya tekstur watery essence yang sangat ringan, tidak lengket, dan memberikan hasil akhir matte segar tanpa white cast.',
          reason:
              'Melindungi kulit berminyak dari paparan UV tanpa menyumbat pori-pori atau memicu komedo baru.',
          icon: Icons.wb_sunny_rounded,
          tint: AppColors.warning,
          price: 'Rp 115.000',
          size: '50 g',
          howToUse:
              'Oleskan merata pada wajah dan leher 15 menit sebelum keluar ruangan.',
          shopUrl: 'https://s.shopee.co.id/2qVy39VuUo',
          imageAsset: 'assets/products/biore_uv_aqua_rich.png',
        ),
      ];

      nightProducts = [
        Product(
          name: 'Salicylic Acid 2% Masque Cleanser',
          brand: 'The Ordinary',
          category: 'Cleanser',
          ingredient: 'Salicylic Acid 2%, Charcoal, Amazonian Clays',
          description:
              'Pembersih eksfoliasi mingguan dengan Charcoal dan Salicylic Acid untuk membersihkan pori tersumbat dan menghaluskan tekstur kulit.',
          reason:
              'BHA 2% melarutkan penumpukan sebum dan sel kulit mati di dalam pori agar tidak berkembang menjadi komedo.',
          icon: Icons.cleaning_services_rounded,
          tint: AppColors.blue,
          price: 'Rp 195.000',
          size: '100 ml',
          howToUse:
              'Gunakan 2-3 kali seminggu pada wajah bersih dan kering, diamkan 10 menit lalu bilas bersih.',
          shopUrl: 'https://s.shopee.co.id/BUCdWKVjg',
          imageAsset: 'assets/products/ordinary_cleanser.png',
        ),
        Product(
          name: 'Niacinamide 10% + Zinc 1% Oil Control Serum',
          brand: 'The Ordinary',
          category: 'Serum',
          ingredient: 'Niacinamide 10%, Zinc PCA 1%',
          description:
              'Serum pengontrol sebum terpopuler untuk meregulasi produksi minyak dan merapatkan tampilan pori-pori besar.',
          reason:
              'Kombinasi Niacinamide dan Zinc PCA menstabilkan kelenjar minyak malam hari untuk skor kulit $score.',
          icon: Icons.science_rounded,
          tint: AppColors.purple,
          price: 'Rp 145.000',
          size: '30 ml',
          howToUse:
              'Teteskan 2-3 tetes ke area T-zone dan pipi sebelum pelembap malam.',
          shopUrl: 'https://s.shopee.co.id/6L4pytwVi8',
          imageAsset: 'assets/products/ordinary_serum.png',
        ),
        Product(
          name: '5X Ceramide Barrier Repair Moisture Gel',
          brand: 'Skintific',
          category: 'Moisturizer',
          ingredient: '5X Ceramide, Hyaluronic Acid, Centella Asiatica',
          description:
              'Gel pelembap malam bertekstur seringan air yang cepat meresap dan mengunci kelembapan tanpa membebani kelenjar minyak.',
          reason:
              'Menjaga pelindung skin barrier tetap sehat agar kulit tidak memproduksi minyak kompensasi.',
          icon: Icons.nightlight_rounded,
          tint: AppColors.success,
          price: 'Rp 139.000',
          size: '30 g',
          howToUse:
              'Oleskan tipis merata ke seluruh wajah dan leher sebagai penutup malam hari.',
          shopUrl: 'https://s.shopee.co.id/9KiRYTEbjL',
          imageAsset: 'assets/products/skintific_moisturizer.png',
        ),
      ];
    }
    // ═════════════════════════════════════════════════════════════════════════
    // PROFIL 2: KULIT BERJERAWAT (Acne-Prone / Jerawat Aktif & Inflamasi)
    // ═════════════════════════════════════════════════════════════════════════
    else if (dominantProfile == 'acne') {
      tierTitle = 'Perawatan Khusus Jerawat & Inflamasi (Acne Care)';
      tierBadge = 'Profil: Kulit Berjerawat • Skor $score/100';
      tierColor = AppColors.danger;
      tierExplanation =
          'Hasil analisis mendeteksi inflamasi jerawat (${acne.toInt()}%) dan kemerahan (${redness.toInt()}%). '
          'Fokus utama adalah meredakan radang menggunakan bahan penenang (Heartleaf & Centella), '
          'membersihkan pori dengan BHA ramah jerawat, dan melindungi kulit dengan sunscreen non-comedogenic.';

      primaryFocus = 'Penenang Jerawat Aktif & Pemulihan Barrier';
      focusDescription =
          'Fokus: Meredakan inflamasi jerawat (${acne.toInt()}%), menenangkan kemerahan (${redness.toInt()}%), dan memperkuat skin barrier tanpa iritasi.';

      morningProducts = [
        Product(
          name: 'Blemish Control Cleanser',
          brand: 'CeraVe',
          category: 'Cleanser',
          ingredient:
              'Salicylic Acid 2%, Niacinamide, Hectorite Clay, Ceramides',
          description:
              'Pembersih gel berbusa lembut yang diformulasikan khusus untuk merawat jerawat aktif tanpa mengikis lapisan pelindung kulit alami.',
          reason:
              'Dipilih khusus untuk jerawat aktif (${acne.toInt()}%) guna membersihkan sebum pori di pagi hari tanpa iritasi.',
          icon: Icons.bubble_chart_rounded,
          tint: AppColors.blue,
          price: 'Rp 195.000',
          size: '236 ml',
          howToUse:
              'Basahi wajah, usapkan pembersih secara melingkar selama 30-45 detik, lalu bilas dengan air suam-suam kuku.',
          shopUrl: 'https://s.shopee.co.id/gQTEFWScZ',
          imageAsset: 'assets/products/cerave_cleanser.png',
        ),
        Product(
          name: 'Heartleaf 77% Soothing Toner',
          brand: 'Anua',
          category: 'Toner',
          ingredient:
              'Houttuynia Cordata Extract (Heartleaf) 77%, Centella Asiatica',
          description:
              'Toner penenang nomor 1 untuk meredakan kemerahan, inflamasi jerawat meradang, dan menyejukkan kulit yang sedang iritasi sensitif.',
          reason:
              'Kandungan Heartleaf 77% efektif menurunkan panas dan peradangan jerawat merah pada skor kulit $score.',
          icon: Icons.spa_rounded,
          tint: AppColors.success,
          price: 'Rp 210.000',
          size: '250 ml',
          howToUse:
              'Tuang pada telapak tangan, tepuk perlahan ke area wajah yang berjerawat dan kemerahan.',
          shopUrl: 'https://s.shopee.co.id/80E4CRuXXS',
          imageAsset: 'assets/products/anua_heartleaf_toner.png',
        ),
        Product(
          name: 'Triple Care Sunscreen SPF 40 PA+++',
          brand: 'Facetology',
          category: 'Sunscreen',
          ingredient:
              'Centella Asiatica, Mugwort, Tranexamic Acid, Niacinamide',
          description:
              'Tabir surya hybrid ringan yang diformulasikan ramah kulit berjerawat dan sensitif tanpa memicu komedo baru atau rasa lengket.',
          reason:
              'Formula non-comedogenic melindungi jerawat dari penggelapan noda bekas akibat paparan sinar UV matahari.',
          icon: Icons.wb_sunny_rounded,
          tint: AppColors.warning,
          price: 'Rp 89.000',
          size: '40 ml',
          howToUse:
              'Gunakan sebanyak 2 ruas jari secara merata di wajah setelah toner meresap.',
          shopUrl: 'https://s.shopee.co.id/20wr3wD9k2',
          imageAsset: 'assets/products/facetology_sunscreen.png',
        ),
      ];

      nightProducts = [
        Product(
          name: 'Low pH Gentle Jelly Cleanser',
          brand: 'Somethinc',
          category: 'Cleanser',
          ingredient: 'Japanese Mugwort, Tea Tree, Centella, Peppermint',
          description:
              'Pembersih wajah vegan bertekstur jelly dengan pH seimbang 5.5 yang membersihkan residu polusi malam tanpa merusak barrier.',
          reason:
              'Pembersih malam yang sangat lembut untuk mencegah iritasi gesekan pada jerawat yang sedang meradang.',
          icon: Icons.cleaning_services_rounded,
          tint: AppColors.blue,
          price: 'Rp 99.000',
          size: '100 ml',
          howToUse:
              'Basahi wajah, pijat jelly pembersih dengan gerakan melingkar lembut, lalu bilas hingga bersih.',
          shopUrl: 'https://s.shopee.co.id/7V3o95dEvr',
          imageAsset: 'assets/products/somethinc_cleanser.png',
        ),
        Product(
          name: 'Niacinamide 10% + Zinc 1% Oil Control Serum',
          brand: 'The Ordinary',
          category: 'Serum',
          ingredient: 'Niacinamide 10%, Zinc PCA 1%',
          description:
              'Serum aktif untuk menenangkan jerawat, memudarkan bekas kemerahan, dan meregulasi aktivitas bakteri penyebab jerawat.',
          reason:
              'Zinc PCA secara aktif menekan perkembangbiakan bakteri jerawat semalaman pada skor $score.',
          icon: Icons.science_rounded,
          tint: AppColors.purple,
          price: 'Rp 145.000',
          size: '30 ml',
          howToUse:
              'Teteskan 2 tetes ke area berjerawat dan ratakan dengan jari yang bersih.',
          shopUrl: 'https://s.shopee.co.id/6L4pytwVi8',
          imageAsset: 'assets/products/ordinary_serum.png',
        ),
        Product(
          name: '5X Ceramide Barrier Repair Moisture Gel',
          brand: 'Skintific',
          category: 'Moisturizer',
          ingredient: '5X Ceramide, Hyaluronic Acid, Centella Asiatica',
          description:
              'Gel pelembap malam dengan 5 jenis ceramide yang mereparasi lapisan pelindung kulit rusak dan mengunci kelembapan.',
          reason:
              'Mempercepat pemulihan jaringan kulit berjerawat saat tidur dan mencegah bekas jerawat bopeng.',
          icon: Icons.nightlight_rounded,
          tint: AppColors.success,
          price: 'Rp 139.000',
          size: '30 g',
          howToUse:
              'Oleskan tipis merata ke seluruh wajah dan leher sebagai langkah penutup rutinitas malam hari.',
          shopUrl: 'https://s.shopee.co.id/9KiRYTEbjL',
          imageAsset: 'assets/products/skintific_moisturizer.png',
        ),
      ];
    }
    // ═════════════════════════════════════════════════════════════════════════
    // PROFIL 3: KULIT KERING & DEHIDRASI (Dry / Flaky / Dehydrated Skin)
    // ═════════════════════════════════════════════════════════════════════════
    else if (dominantProfile == 'dry') {
      tierTitle = 'Perawatan Khusus Kulit Kering (Deep Hydration)';
      tierBadge = 'Profil: Kulit Kering • Skor $score/100';
      tierColor = AppColors.blue;
      tierExplanation =
          'Hasil analisis mendeteksi kadar dehidrasi kulit (${dryness.toInt()}%) yang membutuhkan pasokan air intensif. '
          'Hindari pembersih yang menghasilkan busa kesat, gunakan toner bertekstur kental pekat, '
          'dan kunci hidrasi semalaman dengan pelembap kaya Ceramide oklusif.';

      primaryFocus = 'Hidrasi Mendalam & Pemulihan Skin Barrier';
      focusDescription =
          'Fokus: Mengembalikan cadangan air lapisan kulit (${dryness.toInt()}%), mengatasi kulit bersisik, dan mengunci kelembapan hingga 72 jam.';

      morningProducts = [
        Product(
          name: 'Gokujyun Ultimate Moisturizing Face Wash',
          brand: 'Hada Labo',
          category: 'Cleanser',
          ingredient: '3 Jenis Hyaluronic Acid, Bebas Pewangi & Alkohol',
          description:
              'Pembersih wajah dengan pH seimbang dan busa lembut yang membersihkan tanpa sedikitpun rasa kesat atau kulit tertarik.',
          reason:
              'Menjaga kelembapan murni kulit kering sejak langkah pertama di pagi hari tanpa mengikis sebum esensial.',
          icon: Icons.water_drop_outlined,
          tint: AppColors.blue,
          price: 'Rp 55.000',
          size: '100 g',
          howToUse:
              'Busakan di telapak tangan, pijat lembut ke wajah lalu bilas dengan air bersuhu ruangan.',
          shopUrl: 'https://s.shopee.co.id/70LX0qfujU',
          imageAsset: 'assets/products/hada_labo_cleanser.png',
        ),
        Product(
          name: 'Essence Toner Deep Hydration',
          brand: 'Pyunkang Yul',
          category: 'Toner',
          ingredient:
              'Astragalus Membranaceus Root Extract 91.3%, Isoflavonoids',
          description:
              'Toner bertekstur kental tanpa air biasa yang menyerap cepat untuk mengisi kelembapan mendalam pada kulit kering kusam.',
          reason:
              'Memberikan hidrasi instan dan meredakan rasa perih pada kulit dehidrasi dengan skor $score.',
          icon: Icons.opacity_rounded,
          tint: AppColors.purple,
          price: 'Rp 145.000',
          size: '200 ml',
          howToUse:
              'Tuang 3 tetes ke telapak tangan, tepuk-tepuk perlahan ke seluruh wajah hingga meresap sempurna.',
          shopUrl: 'https://s.shopee.co.id/5VWjEFvKjg',
          imageAsset: 'assets/products/pyunkang_yul_essence.png',
        ),
        Product(
          name: 'UV Moisture Milk SPF 50+ PA++++',
          brand: 'Skin Aqua',
          category: 'Sunscreen',
          ingredient: 'Hyaluronic Acid, Hydrolyzed Collagen, Vitamin B5',
          description:
              'Tabir surya harian bertekstur susu yang sangat melembapkan, menahan dehidrasi seharian di bawah sinar matahari.',
          reason:
              'Perlindungan UV dengan ekstra pelembap ganda untuk mencegah kulit kering semakin mengelupas.',
          icon: Icons.wb_sunny_rounded,
          tint: AppColors.warning,
          price: 'Rp 70.000',
          size: '40 g',
          howToUse:
              'Gunakan sebanyak 2 ruas jari sebagai penutup rutinitas pagi sebelum terpapar sinar matahari.',
          shopUrl: 'https://s.shopee.co.id/9pei9EzZ7c',
          imageAsset: 'assets/products/skin_aqua_sunscreen.png',
        ),
      ];

      nightProducts = [
        Product(
          name: 'Hydrating Facial Cleanser',
          brand: 'CeraVe',
          category: 'Cleanser',
          ingredient: 'Ceramides 1, 3, 6-II, Hyaluronic Acid',
          description:
              'Pembersih non-foaming berbentuk lotion yang membersihkan secara lembut tanpa mengikis kelembapan alami kulit kering.',
          reason:
              'Pembersih malam berbentuk lotion yang menjaga barrier kulit kering semalaman.',
          icon: Icons.cleaning_services_rounded,
          tint: AppColors.blue,
          price: 'Rp 180.000',
          size: '236 ml',
          howToUse:
              'Usapkan pada wajah basah, pijat perlahan lalu bilas dengan air bersuhu sejuk.',
          shopUrl: 'https://s.shopee.co.id/gQTEFWScZ',
          imageAsset: 'assets/products/cerave_cleanser.png',
        ),
        Product(
          name: '5X Ceramide Barrier Repair Moisture Gel',
          brand: 'Skintific',
          category: 'Moisturizer',
          ingredient: '5X Ceramide, Hyaluronic Acid, Centella Asiatica',
          description:
              'Gel pelembap hidrasi mendalam untuk memperbaiki skin barrier kering dan menenangkan rasa gatal kulit bersisik.',
          reason:
              'Mengisi cadangan ceramide kulit agar lapisan epidermis kembali kenyal dan tidak pecah-pecah.',
          icon: Icons.spa_rounded,
          tint: AppColors.purple,
          price: 'Rp 139.000',
          size: '30 g',
          howToUse:
              'Oleskan merata ke seluruh wajah setelah toner menyerap sempurna.',
          shopUrl: 'https://s.shopee.co.id/9KiRYTEbjL',
          imageAsset: 'assets/products/skintific_moisturizer.png',
        ),
        Product(
          name: 'Ceramide Ato Concentrate Cream',
          brand: 'Illiyoon',
          category: 'Night Cream',
          ingredient: 'Ceramide Skin Complex™, Panax Ginseng Root Extract',
          description:
              'Krim pelembap intensif dengan kapsul ceramide mikro yang memperkuat pelindung kulit kering dan menahan hidrasi 72 jam.',
          reason:
              'Krim pelindung utama untuk memulihkan skin barrier rusak dan menghentikan pengelupasan kulit semalaman.',
          icon: Icons.nightlight_rounded,
          tint: AppColors.success,
          price: 'Rp 195.000',
          size: '150 ml',
          howToUse:
              'Aplikasikan secukupnya sebagai penutup rutinitas malam. Pijat lembut hingga kapsul ceramide meresap.',
          shopUrl: 'https://s.shopee.co.id/5VWjEIjXDb',
          imageAsset: 'assets/products/illiyoon_ceramide_cream.png',
        ),
      ];
    }
    // ═════════════════════════════════════════════════════════════════════════
    // PROFIL 4: KULIT KUSAM & FLEK HITAM (Dullness / Dark Spots / Bekas Jerawat)
    // ═════════════════════════════════════════════════════════════════════════
    else if (dominantProfile == 'spots') {
      tierTitle = 'Perawatan Khusus Noda & Kulit Kusam (Dark Spot Care)';
      tierBadge = 'Profil: Noda & Flek Hitam • Skor $score/100';
      tierColor = AppColors.purple;
      tierExplanation =
          'Hasil analisis mendeteksi bintik hiperpigmentasi (${spots.toInt()}%) dan kompleksi kusam (${dullness.toInt()}%). '
          'Kombinasi bahan aktif SymWhite 377 dan Niacinamide bekerja ganda memudarkan noda gelap serta meratakan warna kompleksi wajah.';

      primaryFocus = 'Pencerah Noda & Perataan Warna Kulit';
      focusDescription =
          'Fokus: Menyamarkan bintik hitam hiperpigmentasi (${spots.toInt()}%), mencerahkan kulit kusam, dan meratakan kompleksi wajah.';

      morningProducts = [
        Product(
          name: 'Low pH Gentle Jelly Cleanser',
          brand: 'Somethinc',
          category: 'Cleanser',
          ingredient: 'Japanese Mugwort, Tea Tree, Centella, Peppermint',
          description:
              'Pembersih lembut dengan pH 5.5 yang membersihkan kotoran harian tanpa membuat kulit terasa kering atau terkelupas.',
          reason:
              'Menyiapkan kulit agar siap menyerap serum pencerah secara maksimal di pagi hari.',
          icon: Icons.bubble_chart_rounded,
          tint: AppColors.blue,
          price: 'Rp 99.000',
          size: '100 ml',
          howToUse:
              'Busakan di tangan, pijat lembut ke wajah selama 30 detik lalu bilas hingga bersih.',
          shopUrl: 'https://s.shopee.co.id/7V3o95dEvr',
          imageAsset: 'assets/products/somethinc_cleanser.png',
        ),
        Product(
          name: 'SymWhite 377 Dark Spot Serum',
          brand: 'Skintific',
          category: 'Serum',
          ingredient: 'SymWhite 377, Niacinamide, Tranexamic Acid',
          description:
              'Serum pencerah targeted konsentrasi tinggi untuk memudarkan flek hitam, bekas jerawat PIE/PIH, dan warna kulit tidak merata.',
          reason:
              'SymWhite 377 secara klinis 22x lebih kuat dari kojic acid dalam menghambat enzim melanin penyebab bintik hitam pada skor $score.',
          icon: Icons.science_rounded,
          tint: AppColors.purple,
          price: 'Rp 149.000',
          size: '20 ml',
          howToUse:
              'Teteskan 2-3 tetes ke seluruh wajah terutama pada area noda hitam, ratakan perlahan.',
          shopUrl: 'https://s.shopee.co.id/20wr3lUtgR',
          imageAsset: 'assets/products/skintific_symwhite_serum.png',
        ),
        Product(
          name: 'Solar Smart UV Protector SPF 45',
          brand: 'Carasun',
          category: 'Sunscreen',
          ingredient: 'Rice Extract, CityStem™, Non-comedogenic',
          description:
              'Tabir surya seringan awan yang melindungi kulit dari paparan sinar UV dan mencegah flek hitam bertambah gelap.',
          reason:
              'Melindungi kulit dari pembentukan melanin baru akibat paparan sinar matahari.',
          icon: Icons.wb_sunny_rounded,
          tint: AppColors.warning,
          price: 'Rp 69.000',
          size: '30 ml',
          howToUse:
              'Gunakan sebanyak 2 ruas jari sebagai penutup rutinitas pagi sebelum beraktivitas di luar ruangan.',
          shopUrl: 'https://s.shopee.co.id/9Uyd5EwP2B',
          imageAsset: 'assets/products/carasun_sunscreen.png',
        ),
      ];

      nightProducts = [
        Product(
          name: 'Gokujyun Ultimate Moisturizing Face Wash',
          brand: 'Hada Labo',
          category: 'Cleanser',
          ingredient: 'Hyaluronic Acid murni tanpa zat pewangi dan pewarna',
          description:
              'Pembersih wajah malam untuk mengangkat kotoran debu harian dengan lembut tanpa mengikis kelembapan kulit.',
          reason:
              'Menjaga hidrasi kulit agar regenerasi sel dan pencerahan noda malam hari berlangsung optimal.',
          icon: Icons.cleaning_services_rounded,
          tint: AppColors.blue,
          price: 'Rp 55.000',
          size: '100 g',
          howToUse:
              'Busakan di tangan dengan air, usapkan ke wajah melingkar lalu bilas bersih.',
          shopUrl: 'https://s.shopee.co.id/BUCdWKVjg',
          imageAsset: 'assets/products/hada_labo_cleanser.png',
        ),
        Product(
          name: 'Niacinamide 10% + Zinc 1% Oil Control Serum',
          brand: 'The Ordinary',
          category: 'Serum',
          ingredient: 'Niacinamide 10%, Zinc PCA 1%',
          description:
              'Serum pencerah dan penyeimbang kompleksi wajah untuk meratakan warna kulit tidak merata saat malam hari.',
          reason:
              'Niacinamide 10% mempercepat pudarnya bekas noda kehitaman pasca inflamasi.',
          icon: Icons.science_rounded,
          tint: AppColors.purple,
          price: 'Rp 145.000',
          size: '30 ml',
          howToUse:
              'Teteskan 2-3 tetes ke wajah sebelum mengoleskan krim pelembap malam.',
          shopUrl: 'https://s.shopee.co.id/6L4pytwVi8',
          imageAsset: 'assets/products/ordinary_serum.png',
        ),
        Product(
          name: '5X Ceramide Barrier Repair Moisture Gel',
          brand: 'Skintific',
          category: 'Moisturizer',
          ingredient: '5X Ceramide, Hyaluronic Acid, Centella Asiatica',
          description:
              'Gel pelembap malam untuk mengunci kelembapan dan mempercepat regenerasi sel kulit yang merata saat tidur.',
          reason:
              'Memastikan bahan aktif pencerah terserap maksimal dan menjaga keutuhan skin barrier.',
          icon: Icons.nightlight_rounded,
          tint: AppColors.success,
          price: 'Rp 139.000',
          size: '30 g',
          howToUse:
              'Oleskan merata ke seluruh wajah dan leher sebagai langkah penutup malam hari.',
          shopUrl: 'https://s.shopee.co.id/9KiRYTEbjL',
          imageAsset: 'assets/products/skintific_moisturizer.png',
        ),
      ];
    }
    // ═════════════════════════════════════════════════════════════════════════
    // PROFIL 5: KULIT NORMAL / TERAWAT PRIMA (Minimalist Glow Maintenance)
    // ═════════════════════════════════════════════════════════════════════════
    else {
      tierTitle = 'Rutinitas Minimalis & Glow Maintenance (Glow Mode)';
      tierBadge = 'Profil: Kulit Prima & Sehat • Skor $score/100';
      tierColor = AppColors.success;
      tierExplanation =
          'Selamat! Kondisi kulit Anda dalam kondisi sangat prima dan terawat ($score/100). '
          'Pada kulit yang sudah sehat, prinsip terbaik adalah "Less is More"—'
          'cukup 4 produk esensial berkualitas tinggi untuk mempertahankan skin barrier dan hidrasi alami, '
          'tanpa membebani kulit dengan terlalu banyak bahan aktif keras.';

      primaryFocus = 'Pemeliharaan Skin Barrier & Kilau Alami (Glass Skin)';
      focusDescription =
          'Fokus: Mempertahankan kelembapan optimal, antioksidan harian, dan perlindungan UV spektrum luas agar kulit tetap awet muda dan berseri.';

      morningProducts = [
        Product(
          name: 'Gokujyun Ultimate Moisturizing Face Wash',
          brand: 'Hada Labo',
          category: 'Cleanser',
          ingredient: '3 Jenis Hyaluronic Acid, Bebas Pewangi & Alkohol',
          description:
              'Pembersih wajah berbusa halus dengan pH seimbang yang membersihkan residu malam hari tanpa menghilangkan minyak alami esensial kulit.',
          reason:
              'Menjaga kelembapan murni kulit prima ($score/100) sejak langkah pertama di pagi hari tanpa rasa kesat.',
          icon: Icons.bubble_chart_rounded,
          tint: AppColors.blue,
          price: 'Rp 55.000',
          size: '100 g',
          howToUse:
              'Busakan secukupnya di telapak tangan, pijat perlahan ke seluruh wajah selama 30 detik lalu bilas hingga bersih.',
          shopUrl: 'https://s.shopee.co.id/70LX0qfujU',
          imageAsset: 'assets/products/hada_labo_cleanser.png',
        ),
        Product(
          name: 'UV Moisture Milk SPF 50+ PA++++',
          brand: 'Skin Aqua',
          category: 'Sunscreen',
          ingredient: 'Hyaluronic Acid, Hydrolyzed Collagen, Vitamin B5',
          description:
              'Tabir surya harian tekstur susu ringan berspektrum luas yang menjaga hidrasi kulit prima dari penuaan dini sinar UVA/UVB.',
          reason:
              'Perlindungan UV nomor 1 untuk menjaga elastisitas kulit sehat agar tidak timbul bintik matahari atau garis halus.',
          icon: Icons.wb_sunny_rounded,
          tint: AppColors.warning,
          price: 'Rp 70.000',
          size: '40 g',
          howToUse:
              'Gunakan sebanyak 2 ruas jari sebagai langkah terakhir di pagi hari 15 menit sebelum terpapar sinar matahari.',
          shopUrl: 'https://s.shopee.co.id/9pei9EzZ7c',
          imageAsset: 'assets/products/skin_aqua_sunscreen.png',
        ),
      ];

      nightProducts = [
        Product(
          name: 'Advanced Snail 96 Mucin Power Essence',
          brand: 'COSRX',
          category: 'Essence',
          ingredient: 'Snail Secretion Filtrate 96%, Sodium Hyaluronate',
          description:
              'Esens hidrasi ringan dengan 96% filtrat lendir siput yang memelihara kekenyalan, memperbaiki elastisitas, dan memberikan kilau dewy alami.',
          reason:
              'Memberikan nutrisi intensif untuk menjaga kilau glass skin kulit sehat tanpa membebani pori-pori.',
          icon: Icons.auto_awesome,
          tint: AppColors.purple,
          price: 'Rp 190.000',
          size: '100 ml',
          howToUse:
              'Tuangkan 1-2 pump ke telapak tangan, tepuk-tepuk lembut ke seluruh area wajah hingga meresap sempurna.',
          shopUrl: 'https://s.shopee.co.id/6L5qDf7yPR',
          imageAsset: 'assets/products/cosrx_snail_essence.png',
        ),
        Product(
          name: '5X Ceramide Barrier Repair Moisture Gel',
          brand: 'Skintific',
          category: 'Moisturizer',
          ingredient: '5X Ceramide, Hyaluronic Acid, Centella Asiatica',
          description:
              'Gel pelembap malam dengan formula 5 jenis ceramide untuk mengunci kelembapan dan memperkuat pertahanan alami kulit sepanjang malam.',
          reason:
              'Menjaga integritas skin barrier yang sudah sehat agar tetap kuat, lembap, dan segar saat bangun tidur.',
          icon: Icons.nightlight_rounded,
          tint: AppColors.success,
          price: 'Rp 139.000',
          size: '30 g',
          howToUse:
              'Oleskan merata pada wajah dan leher sebagai langkah penutup rutinitas malam hari.',
          shopUrl: 'https://s.shopee.co.id/9KiRYTEbjL',
          imageAsset: 'assets/products/skintific_moisturizer.png',
        ),
      ];
    }

    final extraMorning = ProductCatalogService.extraForProfile(
      dominantProfile,
      morning: true,
    );
    final extraNight = ProductCatalogService.extraForProfile(
      dominantProfile,
      morning: false,
    );

    final mergedMorning = <Product>[...morningProducts];
    for (final p in extraMorning) {
      if (!mergedMorning.any((e) => e.name.toLowerCase() == p.name.toLowerCase())) {
        mergedMorning.add(p);
      }
    }

    final mergedNight = <Product>[...nightProducts];
    for (final p in extraNight) {
      if (!mergedNight.any((e) => e.name.toLowerCase() == p.name.toLowerCase())) {
        mergedNight.add(p);
      }
    }

    return RoutineRecommendation(
      skinType: skinType,
      score: score,
      primaryFocus: primaryFocus,
      focusDescription: focusDescription,
      morningProducts: mergedMorning,
      nightProducts: mergedNight,
      tierTitle: tierTitle,
      tierBadge: tierBadge,
      tierColor: tierColor,
      tierExplanation: tierExplanation,
      dominantProfile: dominantProfile,
    );
  }
}

/// Model hasil rekomendasi yang memuat metadata tiering dan daftar produk
class RoutineRecommendation {
  const RoutineRecommendation({
    required this.skinType,
    required this.score,
    required this.primaryFocus,
    required this.focusDescription,
    required this.morningProducts,
    required this.nightProducts,
    required this.tierTitle,
    required this.tierBadge,
    required this.tierColor,
    required this.tierExplanation,
    required this.dominantProfile,
  });

  final String skinType;
  final int score;
  final String primaryFocus;
  final String focusDescription;
  final List<Product> morningProducts;
  final List<Product> nightProducts;
  final String tierTitle;
  final String tierBadge;
  final Color tierColor;
  final String tierExplanation;
  final String dominantProfile;
}
