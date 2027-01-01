import 'package:flutter/material.dart';

/// Shared Material-style swatches used when creating/editing a business
/// and when changing accent from Appearance live preview.
///
/// (Cashbook port: same role as `CashbookColorPalette`.)
class BusinessColorPalette {
  BusinessColorPalette._();

  /// Columns of related shades (light → dark).
  static const List<List<String>> variants = [
    ['#C9BED6', '#8068A8', '#6B578C', '#4E3F68'],
    ['#90CAF9', '#2196F3', '#1976D2', '#0D47A1'],
    ['#80DEEA', '#00BCD4', '#0097A7', '#006064'],
    ['#80CBC4', '#009688', '#00796B', '#004D40'],
    ['#A5D6A7', '#4CAF50', '#388E3C', '#1B5E20'],
    ['#C5E1A5', '#8BC34A', '#689F38', '#33691E'],
    ['#E6EE9C', '#CDDC39', '#AFB42B', '#827717'],
    ['#FFF59D', '#FFEB3B', '#FBC02D', '#F57F17'],
    ['#FFE082', '#FFC107', '#FFA000', '#FF6F00'],
    ['#FFCC80', '#FF9800', '#F57C00', '#E65100'],
    ['#FFAB91', '#FF5722', '#E64A19', '#BF360C'],
    ['#EF9A9A', '#F44336', '#D32F2F', '#B71C1C'],
    ['#F48FB1', '#E91E63', '#C2185B', '#880E4F'],
    ['#CE93D8', '#9C27B0', '#7B1FA2', '#4A148C'],
    ['#B39DDB', '#673AB7', '#512DA8', '#311B92'],
    ['#9FA8DA', '#3F51B5', '#303F9F', '#1A237E'],
    ['#BCAAA4', '#795548', '#5D4037', '#3E2723'],
    ['#B0BEC5', '#607D8B', '#455A64', '#263238'],
    ['#EEEEEE', '#9E9E9E', '#616161', '#212121'],
  ];

  static Color parse(String hex) =>
      Color(int.parse(hex.replaceAll('#', '0xFF')));

  static String toHex(Color color) {
    final rgb = color.toARGB32() & 0xFFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  static bool sameHex(String a, String b) =>
      a.replaceAll('#', '').toUpperCase() ==
      b.replaceAll('#', '').toUpperCase();
}
