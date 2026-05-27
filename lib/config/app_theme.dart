import 'package:flutter/material.dart';

// ══════════════════════════════════════════════════════════════
// WAIEB CAR — Unified Design Tokens
// Same colors, spacing, and style as React web app
// ══════════════════════════════════════════════════════════════

class WaiebColors {
  // Primary palette — matches React exactly
  static const Color navy = Color(0xFF1B3A6B); // #1B3A6B — main navy
  static const Color navyLight = Color(0xFF2A4F8F); // lighter navy
  static const Color navyDark = Color(0xFF152D52); // darker navy

  static const Color amber = Color(0xFFE8A020); // #E8A020 — accent amber
  static const Color amberBg = Color(0xFFFEF3DC); // amber background

  static const Color green = Color(0xFF16A34A); // #16A34A — success
  static const Color greenBg = Color(0xFFDCFCE7); // green background

  static const Color red = Color(0xFFDC2626); // #DC2626 — error/danger
  static const Color redBg = Color(0xFFFEE2E2); // red background

  static const Color purple = Color(0xFF7C3AED); // #7C3AED — VIP/special
  static const Color purpleBg = Color(0xFFF3EEFF);

  // Backgrounds
  static const Color bg = Color(0xFFF5F7FA); // page background
  static const Color white = Color(0xFFFFFFFF);
  static const Color cardBg = Color(0xFFFFFFFF);

  // Text
  static const Color textDark = Color(0xFF1A2535);
  static const Color textMid = Color(0xFF64748B);
  static const Color textLight = Color(0xFF94A3B8);

  // Borders
  static const Color border = Color(0xFFDDE3ED);
  static const Color borderLight = Color(0xFFF0F2F5);
}

class WaiebTheme {
  // ── Card decoration — matches React .card style
  static BoxDecoration card({Color? borderColor, double radius = 14}) =>
      BoxDecoration(
        color: WaiebColors.cardBg,
        borderRadius: BorderRadius.circular(radius),
        border:
            Border.all(color: borderColor ?? WaiebColors.border, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      );

  // ── Status badge — same as React statut badges
  static BoxDecoration badge(Color color) => BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      );

  // ── Primary button style
  static ButtonStyle primaryButton({double radius = 12}) =>
      ElevatedButton.styleFrom(
        backgroundColor: WaiebColors.navy,
        foregroundColor: Colors.white,
        elevation: 0,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
        padding: const EdgeInsets.symmetric(vertical: 14),
      );

  // ── Outlined button style
  static ButtonStyle outlinedButton({double radius = 12}) =>
      OutlinedButton.styleFrom(
        foregroundColor: WaiebColors.navy,
        side: const BorderSide(color: WaiebColors.navy, width: 1.5),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
        padding: const EdgeInsets.symmetric(vertical: 14),
      );

  // ── Input decoration
  static InputDecoration inputDecoration({
    required String hint,
    IconData? prefixIcon,
    Widget? suffix,
  }) =>
      InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: WaiebColors.textLight, fontSize: 14),
        prefixIcon: prefixIcon != null
            ? Icon(prefixIcon, color: WaiebColors.textMid, size: 20)
            : null,
        suffixIcon: suffix,
        filled: true,
        fillColor: const Color(0xFFF5F7FA),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: WaiebColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: WaiebColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: WaiebColors.navy, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      );

  // ── App header / AppBar style
  static AppBar appBar(
          {required String title,
          List<Widget>? actions,
          bool showBack = true}) =>
      AppBar(
        backgroundColor: WaiebColors.navy,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(title,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold)),
        actions: actions,
        automaticallyImplyLeading: showBack,
      );

  // ── Status chip color
  static Color statutColor(String statut) {
    switch (statut.toLowerCase()) {
      case 'disponible':
        return WaiebColors.green;
      case 'loué':
      case 'loue':
        return WaiebColors.navy;
      case 'maintenance':
        return WaiebColors.amber;
      case 'hors service':
        return WaiebColors.red;
      case 'confirmée':
      case 'confirmee':
        return WaiebColors.green;
      case 'en_attente':
        return WaiebColors.amber;
      case 'annulée':
      case 'annulee':
        return WaiebColors.red;
      case 'terminée':
      case 'terminee':
        return WaiebColors.textMid;
      default:
        return WaiebColors.textMid;
    }
  }

  static Color statutBgColor(String statut) {
    switch (statut.toLowerCase()) {
      case 'disponible':
        return WaiebColors.greenBg;
      case 'loué':
      case 'loue':
        return const Color(0xFFDBEAFE);
      case 'maintenance':
        return WaiebColors.amberBg;
      case 'hors service':
        return WaiebColors.redBg;
      case 'confirmée':
      case 'confirmee':
        return WaiebColors.greenBg;
      case 'en_attente':
        return WaiebColors.amberBg;
      case 'annulée':
      case 'annulee':
        return WaiebColors.redBg;
      default:
        return const Color(0xFFF1F5F9);
    }
  }

  static String statutLabel(String statut) {
    switch (statut.toLowerCase()) {
      case 'disponible':
        return 'Disponible';
      case 'loué':
      case 'loue':
        return 'Loué';
      case 'maintenance':
        return 'Maintenance';
      case 'en_attente':
        return 'En attente';
      case 'confirmée':
      case 'confirmee':
        return 'Confirmée';
      case 'annulée':
      case 'annulee':
        return 'Annulée';
      case 'terminée':
      case 'terminee':
        return 'Terminée';
      default:
        return statut;
    }
  }

  // ── Full MaterialApp theme — matches React design system
  static ThemeData get lightTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        primaryColor: WaiebColors.navy,
        scaffoldBackgroundColor: WaiebColors.bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: WaiebColors.navy,
          brightness: Brightness.light,
          primary: WaiebColors.navy,
          secondary: WaiebColors.amber,
          error: WaiebColors.red,
          surface: WaiebColors.white,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: WaiebColors.navy,
          foregroundColor: Colors.white,
          elevation: 0,
          titleTextStyle: TextStyle(
              color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: WaiebColors.border, width: 1.5),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: WaiebColors.navy,
            foregroundColor: Colors.white,
            elevation: 0,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
            textStyle:
                const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: WaiebColors.navy,
            side: const BorderSide(color: WaiebColors.navy, width: 1.5),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFF5F7FA),
          hintStyle:
              const TextStyle(color: WaiebColors.textLight, fontSize: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: WaiebColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: WaiebColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: WaiebColors.navy, width: 1.5),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Colors.white,
          selectedItemColor: WaiebColors.navy,
          unselectedItemColor: WaiebColors.textLight,
          type: BottomNavigationBarType.fixed,
          selectedLabelStyle:
              TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
          unselectedLabelStyle: TextStyle(fontSize: 10),
          elevation: 8,
        ),
        chipTheme: ChipThemeData(
          backgroundColor: const Color(0xFFF1F5F9),
          selectedColor: WaiebColors.navy,
          labelStyle: const TextStyle(fontSize: 12, color: WaiebColors.textMid),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          side: BorderSide.none,
        ),
        dividerTheme: const DividerThemeData(
          color: WaiebColors.borderLight,
          thickness: 1,
        ),
        textTheme: const TextTheme(
          headlineLarge: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: WaiebColors.textDark),
          headlineMedium: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: WaiebColors.textDark),
          titleLarge: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: WaiebColors.textDark),
          titleMedium: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: WaiebColors.textDark),
          bodyLarge: TextStyle(fontSize: 14, color: WaiebColors.textDark),
          bodyMedium: TextStyle(fontSize: 13, color: WaiebColors.textMid),
          bodySmall: TextStyle(fontSize: 11, color: WaiebColors.textLight),
        ),
      );

  static ThemeData get darkTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        primaryColor: WaiebColors.navy,
        scaffoldBackgroundColor: const Color(0xFF0F1923),
        colorScheme: ColorScheme.fromSeed(
          seedColor: WaiebColors.navy,
          brightness: Brightness.dark,
          primary: WaiebColors.navy,
          secondary: WaiebColors.amber,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1A2535),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF1E2A3A),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFF2A3A4A), width: 1.5),
          ),
        ),
      );
}

// ── Reusable widgets that match React components exactly

/// StatutChip — matches React status badge style
class StatutChip extends StatelessWidget {
  final String statut;
  const StatutChip(this.statut, {super.key});

  @override
  Widget build(BuildContext context) {
    final color = WaiebTheme.statutColor(statut);
    final bg = WaiebTheme.statutBgColor(statut);
    final label = WaiebTheme.statutLabel(statut);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(label,
            style: TextStyle(
                color: color, fontSize: 11, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

/// WaiebCard — matches React .card
class WaiebCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? borderColor;
  final VoidCallback? onTap;

  const WaiebCard({
    super.key,
    required this.child,
    this.padding,
    this.borderColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: padding ?? const EdgeInsets.all(16),
        decoration: WaiebTheme.card(borderColor: borderColor),
        child: child,
      ),
    );
  }
}

/// StatCard — matches React stat card (number + label + icon)
class StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color bgColor;

  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return WaiebCard(
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
              color: bgColor, borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value,
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: color,
                  height: 1)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(
                  fontSize: 11,
                  color: WaiebColors.textMid,
                  fontWeight: FontWeight.w500)),
        ])),
      ]),
    );
  }
}

/// WaiebHeader — navy top bar matching React sidebar header feel
class WaiebHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget>? actions;
  final bool showBack;

  const WaiebHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions,
    this.showBack = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: WaiebColors.navy,
      padding: EdgeInsets.fromLTRB(
          16, MediaQuery.of(context).padding.top + 14, 16, 14),
      child: Row(children: [
        if (showBack) ...[
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: const Icon(Icons.arrow_back_ios_new,
                color: Colors.white, size: 18),
          ),
          const SizedBox(width: 12),
        ],
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child:
              const Icon(Icons.directions_car, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.bold)),
          if (subtitle != null)
            Text(subtitle!,
                style: const TextStyle(color: Colors.white60, fontSize: 11)),
        ])),
        if (actions != null) ...actions!,
      ]),
    );
  }
}
