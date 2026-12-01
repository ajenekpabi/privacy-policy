import 'package:flutter/painting.dart';

/// Liquid colors, indexed by color id (0 .. kMaxColors-1).
const List<Color> palette = [
  Color(0xFFE53935), // red
  Color(0xFFFB8C00), // orange
  Color(0xFFFDD835), // yellow
  Color(0xFF9CCC65), // lime
  Color(0xFF2E9B4F), // green
  Color(0xFF00ACC1), // teal
  Color(0xFF42A5F5), // sky
  Color(0xFF3949AB), // indigo
  Color(0xFF8E24AA), // purple
  Color(0xFFF06292), // pink
  Color(0xFF8D6E63), // brown
];

/// Spoken names for each color (for screen readers like TalkBack).
const List<String> kColorNames = [
  'red',
  'orange',
  'yellow',
  'lime',
  'green',
  'teal',
  'sky blue',
  'indigo',
  'purple',
  'pink',
  'brown',
];
