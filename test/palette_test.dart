import 'package:bubble_sort_game/game/constants.dart';
import 'package:bubble_sort_game/game/palette.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('there is a color for every color id the game can use', () {
    expect(palette.length, equals(kMaxColors));
  });
}
