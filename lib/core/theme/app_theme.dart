import 'package:flutter/material.dart';
import 'package:sararia_portfolio/core/theme/app_colors.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';

abstract final class AppTheme {
  static OutlineInputBorder _fieldBorder(Color color, {double width = 1}) =>
      OutlineInputBorder(
        // Tanpa jarak tambahan bawaan, supaya isi field sejajar labelnya.
        gapPadding: 0,
        borderRadius: const BorderRadius.all(Radius.circular(8)),
        borderSide: BorderSide(color: color, width: width),
      );

  static const _compactShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(8)),
  );

  static ThemeData light() => _theme(Brightness.light);

  static ThemeData dark() => _theme(Brightness.dark);

  /// Skema warna eksplisit ala Stockbit, bukan turunan seed M3: seed
  /// memberi semburat hijau ke semua surface, sedangkan Stockbit memakai
  /// hitam/putih netral dengan aksen hijau saja.
  static ColorScheme _colorScheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final accent = isDark ? AppColors.accent : AppColors.accentLight;
    final base = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: brightness,
    );

    return isDark
        ? base.copyWith(
            primary: accent,
            onPrimary: Colors.white,
            primaryContainer: const Color(0xFF0E2A1F),
            onPrimaryContainer: const Color(0xFF2FD08F),
            secondary: accent,
            onSecondary: Colors.white,
            secondaryContainer: const Color(0xFF0E2A1F),
            onSecondaryContainer: const Color(0xFF2FD08F),
            surface: const Color(0xFF121212),
            onSurface: const Color(0xFFEDEDED),
            onSurfaceVariant: const Color(0xFF8F8F8F),
            surfaceContainerLowest: const Color(0xFF0D0D0D),
            surfaceContainerLow: const Color(0xFF1A1A1A),
            surfaceContainer: const Color(0xFF1E1E1E),
            surfaceContainerHigh: const Color(0xFF242424),
            surfaceContainerHighest: const Color(0xFF2C2C2C),
            outline: const Color(0xFF3D3D3D),
            outlineVariant: const Color(0xFF2A2A2A),
            error: const Color(0xFFF0524A),
            inverseSurface: const Color(0xFFEDEDED),
            onInverseSurface: const Color(0xFF121212),
            surfaceTint: Colors.transparent,
          )
        : base.copyWith(
            primary: accent,
            onPrimary: Colors.white,
            primaryContainer: const Color(0xFFE3F6EC),
            onPrimaryContainer: const Color(0xFF007A4A),
            secondary: accent,
            onSecondary: Colors.white,
            secondaryContainer: const Color(0xFFE3F6EC),
            onSecondaryContainer: const Color(0xFF007A4A),
            surface: Colors.white,
            onSurface: const Color(0xFF1A1A1A),
            onSurfaceVariant: const Color(0xFF7A7A7A),
            surfaceContainerLowest: Colors.white,
            surfaceContainerLow: const Color(0xFFF5F5F5),
            surfaceContainer: const Color(0xFFF2F2F2),
            surfaceContainerHigh: const Color(0xFFEDEDED),
            surfaceContainerHighest: const Color(0xFFE6E6E6),
            outline: const Color(0xFFCFCFCF),
            outlineVariant: const Color(0xFFE6E6E6),
            error: const Color(0xFFD92D20),
            inverseSurface: const Color(0xFF1A1A1A),
            onInverseSurface: Colors.white,
            surfaceTint: Colors.transparent,
          );
  }

  static ThemeData _theme(Brightness brightness) {
    final colorScheme = _colorScheme(brightness);

    final base = ThemeData(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      fontFamily: 'Inter',
      visualDensity: VisualDensity.compact,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        centerTitle: true,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        toolbarHeight: 52,
        // Ikon aksi Stockbit kecil dan abu.
        actionsIconTheme: IconThemeData(
          size: 20,
          color: colorScheme.onSurfaceVariant,
        ),
        // Judul Stockbit kecil dan tebal ("Performance"), bukan title
        // large M3.
        titleTextStyle: TextStyle(
          fontFamily: 'Inter',
          fontSize: 15,
          height: 20 / 15,
          fontWeight: FontWeight.w600,
          color: colorScheme.onSurface,
        ),
      ),
      // Tab teks dengan garis bawah hijau, setebal PeriodTabs dan tab jenis
      // transaksi.
      tabBarTheme: TabBarThemeData(
        labelColor: colorScheme.primary,
        unselectedLabelColor: colorScheme.onSurfaceVariant,
        indicatorColor: colorScheme.primary,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: UnderlineTabIndicator(
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
        dividerColor: colorScheme.outlineVariant,
        dividerHeight: 1,
        labelStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: 0,
        ),
        unselectedLabelStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 13,
          fontWeight: FontWeight.w500,
          letterSpacing: 0,
        ),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: 2,
        // Stadium, bukan Circle: tombol ber-label (extended) jadi kapsul,
        // tombol ikon saja tetap bulat.
        shape: const StadiumBorder(),
      ),
      // Bar bawah Stockbit (dipakai AppBottomNav): tinggi 56 di bawah garis,
      // tab aktif hanya beda warna dan tebal label.
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colorScheme.surface,
        height: 56,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected)
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: 'Inter',
            fontSize: 11,
            // Rapat, supaya label menempel di bawah ikon seperti Stockbit.
            height: 12 / 11,
            letterSpacing: 0,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w400,
            color: states.contains(WidgetState.selected)
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: colorScheme.surface,
        indicatorColor: Colors.transparent,
        selectedIconTheme: IconThemeData(color: colorScheme.primary),
        selectedLabelTextStyle: _compactTextTheme(
          base: null,
        ).labelSmall?.copyWith(color: colorScheme.primary),
      ),
      // Kartu Stockbit: bergaris tipis abu, latar sama dengan halaman. Garis
      // wadah (kartu, field, kotak legenda) memakai outlineVariant; outline
      // hanya untuk yang bisa ditekan (tombol, chip).
      cardTheme: CardThemeData(
        elevation: 0,
        color: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: _compactShape.copyWith(
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colorScheme.primary,
        linearTrackColor: colorScheme.surfaceContainerHighest,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.white
              : colorScheme.onSurfaceVariant,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? colorScheme.primary
              : colorScheme.surfaceContainerHighest,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colorScheme.inverseSurface,
        contentTextStyle: TextStyle(color: colorScheme.onInverseSurface),
        shape: _compactShape,
      ),
      // Chip filter Stockbit: pil bergaris tanpa centang dan tanpa isi;
      // terpilih = garis + teks hijau tebal. Mengikuti density compact
      // global, jadi tingginya 28 dp (area sentuh 40 dp).
      chipTheme: ChipThemeData(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        labelPadding: EdgeInsets.zero,
        shape: StadiumBorder(side: BorderSide(color: colorScheme.outline)),
        side: WidgetStateBorderSide.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.selected)
                ? colorScheme.primary
                : colorScheme.outline,
          ),
        ),
        color: const WidgetStatePropertyAll(Colors.transparent),
        labelStyle: TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          height: 16 / 12,
          fontWeight: FontWeight.w500,
          color: colorScheme.onSurfaceVariant,
        ),
        secondaryLabelStyle: TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          height: 16 / 12,
          fontWeight: FontWeight.w600,
          color: colorScheme.primary,
        ),
        showCheckmark: false,
      ),
      // Field Stockbit berlatar abu gelap tanpa garis (kolom pencarian,
      // form order); fokus ditandai garis hijau.
      // Seperti form Stockbit: label statis di atas field (LabeledField),
      // kotak outline tipis sewarna latar yang jadi hijau saat fokus.
      inputDecorationTheme: InputDecorationTheme(
        filled: false,
        floatingLabelBehavior: FloatingLabelBehavior.never,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.fieldInset,
          vertical: 14,
        ),
        suffixIconConstraints: const BoxConstraints(
          minWidth: kMinInteractiveDimension,
          minHeight: kMinInteractiveDimension,
        ),
        suffixIconColor: colorScheme.onSurfaceVariant,
        hintStyle: TextStyle(color: colorScheme.onSurfaceVariant),
        helperStyle: TextStyle(color: colorScheme.onSurfaceVariant),
        helperMaxLines: 2,
        errorMaxLines: 2,
        border: _fieldBorder(colorScheme.outlineVariant),
        enabledBorder: _fieldBorder(colorScheme.outlineVariant),
        disabledBorder: _fieldBorder(
          colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
        focusedBorder: _fieldBorder(colorScheme.primary, width: 1.5),
        errorBorder: _fieldBorder(colorScheme.error),
        focusedErrorBorder: _fieldBorder(colorScheme.error, width: 1.5),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: _compactShape,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surfaceContainer,
        showDragHandle: true,
        dragHandleColor: colorScheme.outline,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
        ),
      ),
      dividerTheme: DividerThemeData(
        space: 1,
        thickness: 0,
        color: colorScheme.outlineVariant,
      ),
      // Tombol memakai density standar supaya area sentuhnya tetap 48 dp
      // (density compact memotongnya jadi 40); tampilan tetap rapat lewat
      // minimumSize dan padding.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          visualDensity: VisualDensity.standard,
          shape: _compactShape,
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          minimumSize: const Size(48, 36),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          textStyle: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          visualDensity: VisualDensity.standard,
          shape: _compactShape,
          side: BorderSide(color: colorScheme.outline),
          foregroundColor: colorScheme.onSurface,
          minimumSize: const Size(48, 36),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          visualDensity: VisualDensity.standard,
          shape: _compactShape,
          minimumSize: const Size(48, 32),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(visualDensity: VisualDensity.standard),
      ),
    );

    final textTheme = _tabularFigures(_compactTextTheme(base: base.textTheme));
    return base.copyWith(
      textTheme: textTheme,
      listTileTheme: ListTileThemeData(
        minTileHeight: kMinInteractiveDimension,
        minVerticalPadding: 8,
        titleTextStyle: textTheme.bodyLarge,
        subtitleTextStyle: textTheme.bodySmall?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  /// Skala teks diukur dari Stockbit (hero 22, judul bagian 13, tabel 12).
  /// Hierarki tipografi dipangkas ala Stockbit: kode/nominal harus terbaca
  /// cepat tanpa memakan tinggi baris—lihat token size di app_theme.dart
  /// bila perlu menambah level baru.
  ///
  /// Peran tiap level, sama di semua halaman: headlineMedium angka utama,
  /// titleMedium nama di kepala halaman dan judul sheet, titleSmall judul
  /// bagian dan nama di baris daftar, bodyLarge isian dan baris menu,
  /// bodyMedium isi, bodySmall keterangan.
  static TextTheme _compactTextTheme({required TextTheme? base}) {
    final theme = base ?? Typography.material2021().black;
    // Stockbit: huruf rapat (tanpa letter spacing M3 0,25–0,5), ukuran
    // kecil, dan tebal secukupnya — angka tebal hanya di hero.
    TextStyle? tight(
      TextStyle? style,
      double size,
      double height, [
      FontWeight? weight,
    ]) => style?.copyWith(
      fontSize: size,
      height: height / size,
      fontWeight: weight,
      letterSpacing: 0,
    );

    return theme.copyWith(
      headlineMedium: tight(theme.headlineMedium, 22, 28, FontWeight.w700),
      headlineSmall: tight(theme.headlineSmall, 20, 26, FontWeight.w700),
      titleLarge: tight(theme.titleLarge, 16, 22, FontWeight.w600),
      titleMedium: tight(theme.titleMedium, 14, 20, FontWeight.w600),
      titleSmall: tight(theme.titleSmall, 13, 18, FontWeight.w600),
      bodyLarge: tight(theme.bodyLarge, 14, 20, FontWeight.w400),
      bodyMedium: tight(theme.bodyMedium, 12, 18, FontWeight.w400),
      bodySmall: tight(theme.bodySmall, 12, 16, FontWeight.w400),
      labelLarge: tight(theme.labelLarge, 13, 18, FontWeight.w500),
      labelMedium: tight(theme.labelMedium, 12, 16, FontWeight.w500),
      labelSmall: tight(theme.labelSmall, 11, 14, FontWeight.w500),
    );
  }

  /// Angka rupiah muncul di hampir setiap layar, sering dalam kolom yang
  /// sejajar. Tanpa tabular figures lebar tiap digit berbeda sehingga kolom
  /// nominal terlihat bergoyang saat nilainya berubah.
  static TextTheme _tabularFigures(TextTheme theme) {
    const features = [FontFeature.tabularFigures()];
    TextStyle? tabular(TextStyle? style) =>
        style?.copyWith(fontFeatures: features);

    return TextTheme(
      displayLarge: tabular(theme.displayLarge),
      displayMedium: tabular(theme.displayMedium),
      displaySmall: tabular(theme.displaySmall),
      headlineLarge: tabular(theme.headlineLarge),
      headlineMedium: tabular(theme.headlineMedium),
      headlineSmall: tabular(theme.headlineSmall),
      titleLarge: tabular(theme.titleLarge),
      titleMedium: tabular(theme.titleMedium),
      titleSmall: tabular(theme.titleSmall),
      bodyLarge: tabular(theme.bodyLarge),
      bodyMedium: tabular(theme.bodyMedium),
      bodySmall: tabular(theme.bodySmall),
      labelLarge: tabular(theme.labelLarge),
      labelMedium: tabular(theme.labelMedium),
      labelSmall: tabular(theme.labelSmall),
    );
  }
}
