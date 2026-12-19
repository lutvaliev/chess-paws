import 'package:flutter/painting.dart';

/// Placeholder-art colors of the forest map and lesson screens
/// (docs/ux/map.md §4, docs/ux/lesson.md §3–§9). Final art replaces the
/// drawings, not these names.
abstract final class ForestPalette {
  static const meadow = Color(0xFFC9DC9C);
  static const meadowLight = Color(0xFFDFE9B4);
  static const meadowDeep = Color(0xFFB0CB85);
  static const contour = Color(0x73E7EBBA);
  static const sunlight = Color(0xBDFFF5C5);
  static const brookDeep = Color(0xFF83B4A5);
  static const brookLight = Color(0xFFADD2BB);
  static const brookBank = Color(0x59789D70);
  static const ripple = Color(0xC7D7E9CA);
  static const trunk = Color(0xFF8A5A35);
  static const leafDark = Color(0xFF5E9C4A);
  static const leafLight = Color(0xFF7DB55B);

  /// Text and outlines (forest green-black).
  static const ink = Color(0xFF243E30);

  /// Secondary text.
  static const inkSoft = Color(0xFF4B6250);

  /// Background of every screen except the map.
  static const cream = Color(0xFFFFFBF2);

  /// Quiet panels and small round-corner buttons.
  static const sage = Color(0xFFE7EDD6);

  /// Outline of cards on [cream].
  static const cardEdge = Color(0xFFD6DDBF);

  /// Progress and the chosen option.
  static const gold = Color(0xFFF7D88D);
  static const goldEdge = Color(0xFFBCA265);
  static const path = Color(0xFFF1D8A6);
  static const pathLight = Color(0xFFF9E9BC);
  static const pathDeep = Color(0xFFE8C48A);
  static const pathShade = Color(0x57AB8B55);
  static const pathScuff = Color(0xFFBD9B65);
  static const flowerPink = Color(0xFFFFB3C7);
  static const flowerYellow = Color(0xFFFFE066);
  static const flowerLilac = Color(0xFFCFC8FF);
  static const flowerCenter = Color(0xFFF2A33A);
  static const sign = Color(0xFFF3D9A4);
  static const stone = Color(0xFFF3EBCB);
  static const stoneOutline = Color(0xFF6B5A48);
  static const stoneEngraving = Color(0xFFC9B88E);
  static const sleepingStone = Color(0xFFB9C2A8);
  static const moss = Color(0xFF8DB46A);
  static const starFill = Color(0xFFFFE066);
  static const starOutline = Color(0xFFB07A1A);
  static const lockBody = Color(0xFFB07A4A);
  static const stumpTop = Color(0xFFC9A86A);
  static const playGreen = Color(0xFF31583F);
  static const bubble = Color(0xFFFFFDF5);
  static const neutralPaw = Color(0xFFC9A86A);

  /// Deleting data; nothing else is red.
  static const danger = Color(0xFF9B2F23);

  /// Bedtime screen.
  static const duskSky = Color(0xFF35506A);
  static const duskHill = Color(0xFF47684F);
}
