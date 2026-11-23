import 'package:flutter/material.dart';
import 'jovx_colors.dart';

/// IBM Plex weights 100–700 are bundled in pubspec.yaml for offline rendering.
/// Plex Sans supplies extended Latin glyphs used by Kurdish and English.
abstract final class JovxTypography {
  static const family = 'IBMPlexSansArabic';
  static const fallbacks = <String>['IBMPlexSans'];

  static const display = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallbacks,
    color: JovxColors.ink,
    fontSize: 38,
    height: 1.18,
    fontWeight: FontWeight.w700,
  );
  static const numericDisplay = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallbacks,
    color: JovxColors.ink,
    fontSize: 42,
    height: 1.10,
    fontWeight: FontWeight.w700,
    fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
  );
  static const displayNumber = numericDisplay;
  static const pageTitle = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallbacks,
    color: JovxColors.ink,
    fontSize: 30,
    height: 1.25,
    fontWeight: FontWeight.w700,
  );
  static const sectionTitle = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallbacks,
    color: JovxColors.ink,
    fontSize: 22,
    height: 1.32,
    fontWeight: FontWeight.w700,
  );
  static const cardTitle = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallbacks,
    color: JovxColors.ink,
    fontSize: 17.5,
    height: 1.45,
    fontWeight: FontWeight.w600,
  );
  static const h1 = pageTitle;
  static const h2 = sectionTitle;
  static const h3 = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallbacks,
    color: JovxColors.ink,
    fontSize: 19,
    height: 1.40,
    fontWeight: FontWeight.w600,
  );
  static const title = cardTitle;
  static const body = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallbacks,
    color: JovxColors.ink,
    fontSize: 15.5,
    height: 1.55,
    fontWeight: FontWeight.w400,
  );
  static const bodyStrong = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallbacks,
    color: JovxColors.ink,
    fontSize: 15.5,
    height: 1.55,
    fontWeight: FontWeight.w600,
  );
  static const label = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallbacks,
    color: JovxColors.charcoal,
    fontSize: 13.5,
    height: 1.45,
    fontWeight: FontWeight.w500,
  );
  static const caption = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallbacks,
    color: JovxColors.gray,
    fontSize: 12,
    height: 1.50,
    fontWeight: FontWeight.w400,
  );
  static const bodySmall = caption;
  static const metric = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallbacks,
    color: JovxColors.ink,
    fontSize: 20,
    height: 1.25,
    fontWeight: FontWeight.w700,
    fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
  );
  static const buttonLabel = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallbacks,
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );
}
