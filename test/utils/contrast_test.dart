import 'dart:io';

import 'package:absorb/services/player_settings.dart';
import 'package:absorb/utils/cover_accent.dart' show inkForLuminance;
import 'package:absorb/utils/tonal_scheme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('read along guard clears 4.5 on every swatch and paper, dim layer too', () {
    const papers = [
      Color(0xFFFFFFFF), // light
      Color(0xFFF4ECD8), // sepia
      Color(0xFF333537), // gray
      Color(0xFF000000), // dark
    ];
    for (final argb in PlayerSettings.readAlongPalette) {
      for (final paper in papers) {
        final lit = readAlongColorOn(Color(argb), paper);
        final dim = Color.alphaBlend(lit.withValues(alpha: 0.8), paper);
        expect(contrastOf(lit, paper), greaterThanOrEqualTo(4.5),
            reason: 'swatch ${Color(argb)} lit on $paper');
        expect(contrastOf(dim, paper), greaterThanOrEqualTo(4.5),
            reason: 'swatch ${Color(argb)} dim on $paper');
      }
    }
  });

  test('onColor picks the higher contrast ink, mid-tones included', () {
    const colors = [
      Color(0xFFFFC400),
      Color(0xFFFF6D00),
      Color(0xFFFF1744),
      Color(0xFFFF4081),
      Color(0xFFD500F9),
      Color(0xFF2979FF),
      Color(0xFF00B8D4),
      Color(0xFF00C853),
      Color(0xFF969696),
      Color(0xFF808080),
      Color(0xFFFFFFFF),
      Color(0xFF000000),
      Color(0xFF7C6FBF),
    ];
    for (final bg in colors) {
      final ink = onColor(bg);
      final other = ink == Colors.white ? Colors.black : Colors.white;
      expect(contrastOf(ink, bg), greaterThanOrEqualTo(contrastOf(other, bg)),
          reason: 'on $bg');
    }
    // The old estimate put white on these at under 3:1.
    expect(onColor(const Color(0xFFFF6D00)), Colors.black);
    expect(onColor(const Color(0xFF969696)), Colors.black);
  });

  test('cover ink clears 4.5 at every backdrop brightness', () {
    for (var gamma = 0.0; gamma <= 1.0; gamma += 0.01) {
      final backdrop = Color.fromRGBO(
        (gamma * 255).round(),
        (gamma * 255).round(),
        (gamma * 255).round(),
        1,
      );
      final ink = inkForLuminance(gamma).ink;
      final shown = Color.alphaBlend(ink, backdrop);
      expect(contrastOf(shown, backdrop), greaterThanOrEqualTo(4.5),
          reason: 'backdrop gamma $gamma');
    }
  });

  test('no faint onSurface text or icon colors creep back', () {
    // Decorative uses that stay faint on purpose: large empty-state icons
    // beside real text, fills and tracks. Keyed by file and line text.
    const allowlist = {
      'lib/screens/absorbing_screen.dart|color: cs.onSurface.withValues(alpha: 0.15),',
      'lib/screens/admin_api_keys_screen.dart|Center(child: Icon(Icons.vpn_key_rounded, size: 48, color: cs.onSurface.withValues(alpha: 0.08))),',
      'lib/screens/admin_missing_items_screen.dart|Icon(Icons.check_circle_outline_rounded, size: 44, color: cs.onSurface.withValues(alpha: 0.12)),',
      'lib/screens/admin_podcasts_screen.dart|Icon(Icons.podcasts_rounded, size: 48, color: cs.onSurface.withValues(alpha: 0.1)),',
      'lib/screens/admin_podcasts_screen.dart|Icon(Icons.download_done_rounded, size: 40, color: cs.onSurface.withValues(alpha: 0.1)),',
      'lib/screens/admin_sessions_screen.dart|cs.onSurface.withValues(alpha: 0.08))),',
      'lib/screens/admin_users_screen.dart|Center(child: Icon(Icons.menu_book_rounded, size: 48, color: cs.onSurface.withValues(alpha: 0.08))),',
      'lib/screens/stats_screen.dart|size: 48, color: cs.onSurface.withValues(alpha: 0.15)),',
      'lib/widgets/action_pill.dart|color: item.tint?.withValues(alpha: 0.14) ?? cs.onSurface.withValues(alpha: 0.06),',
      'lib/widgets/card_buttons.dart|Icon(Icons.bookmark_outline_rounded, size: 48, color: cs.onSurface.withValues(alpha: 0.1)),',
      'lib/widgets/episode_list_sheet.dart|Icon(Icons.podcasts_rounded, size: 48, color: cs.onSurface.withValues(alpha: 0.15)),',
      'lib/widgets/notes_sheet.dart|color: cs.onSurface.withValues(alpha: 0.15)),',
      'lib/widgets/timeline.dart|color: cs.onSurface.withValues(alpha: 0.05),',
      'lib/screens/downloads_screen.dart|color: cs.onSurfaceVariant',
    };
    const textCues = ['TextStyle', 'copyWith(color', 'hintStyle', 'helperStyle', 'Text('];
    const iconCues = ['Icon(', 'AdaptiveSpinner'];
    const decorCues = [
      'BoxDecoration', 'fillColor', 'backgroundColor', 'BorderSide', 'Border.all',
      'decorationColor', 'Divider', 'alphaBlend', 'splashColor', 'highlightColor',
      'shadowColor', 'Gradient', 'gradient', 'decoration:', 'trackColor',
      'inactiveTrackColor', 'thumbColor', 'overlayColor', 'side:',
    ];
    int lastCue(String window, List<String> cues) {
      var best = -1;
      for (final cue in cues) {
        final at = window.lastIndexOf(cue);
        if (at > best) best = at;
      }
      return best;
    }

    final pattern = RegExp(r'\.(onSurfaceVariant|onSurface)\s*\.\s*withValues\(\s*alpha:\s*(0?\.\d+)');
    final failures = <String>[];
    for (final file in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      final text = file.readAsStringSync();
      for (final match in pattern.allMatches(text)) {
        final alpha = double.parse(match.group(2)!);
        if (alpha >= 0.65) continue;
        final window = text.substring(match.start > 300 ? match.start - 300 : 0, match.start);
        final textAt = lastCue(window, textCues);
        final iconAt = lastCue(window, iconCues);
        final decorAt = lastCue(window, decorCues);
        if (decorAt >= textAt && decorAt >= iconAt && decorAt >= 0) continue;
        if (textAt < 0 && iconAt < 0) continue;
        final lineStart = text.lastIndexOf('\n', match.start) + 1;
        final lineEnd = text.indexOf('\n', match.start);
        final line = text.substring(lineStart, lineEnd < 0 ? text.length : lineEnd).trim();
        if (allowlist.contains('${file.path}|$line')) continue;
        final lineNumber = text.substring(0, match.start).split('\n').length;
        failures.add('${file.path}:$lineNumber alpha $alpha: $line');
      }
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
  });
}
