import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:n42_chat/n42_chat.dart';
import 'package:n42_chat/src/domain/entities/user_profile_entity.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    N42Chat.hostControlsAppearance = false;
  });

  test('host-controlled appearance is not overridden by saved settings', () async {
    N42Chat.hostControlsAppearance = true;
    N42Chat.setThemeMode(ThemeMode.light);
    N42Chat.setFontSize(FontSize.medium);

    await N42Chat.applyAppearanceSettings(
      const AppearanceSettings(
        themeMode: ThemeMode.dark,
        fontSize: FontSize.large,
        bubbleStyle: BubbleStyle.modern,
      ),
    );

    expect(N42Chat.themeMode, ThemeMode.light);
    expect(N42Chat.fontSize, FontSize.large);
    final saved = await N42Chat.getSavedAppearanceSettings();
    expect(saved.bubbleStyle, BubbleStyle.modern);
    expect(saved.fontSize, FontSize.large);
  });

  test('standalone chat still applies saved themeMode', () async {
    N42Chat.hostControlsAppearance = false;
    N42Chat.setThemeMode(ThemeMode.light);

    await N42Chat.applyAppearanceSettings(
      const AppearanceSettings(themeMode: ThemeMode.dark),
    );

    expect(N42Chat.themeMode, ThemeMode.dark);
  });
}
