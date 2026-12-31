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

  test('no faint text or icon colors creep back', () {
    // Decorative uses that stay faint on purpose, each one checked: large
    // empty-state icons beside real text, fills, dividers and borders, and
    // a few constants measured readable on the dark sheets they sit on.
    // Keyed by file and line text.
    const allowlist = {
      'lib/widgets/book_detail_sheet.dart|color: cs.onSurface.withValues(alpha: 0.04),',
      'lib/widgets/companion_rating_section.dart|color: cs.onSurface.withValues(alpha: 0.04),',
      'lib/widgets/companion_rating_section.dart|child: Divider(height: 1, color: cs.onSurface.withValues(alpha: 0.08)),',
      'lib/screens/absorbing_screen.dart|color: cs.onSurface.withValues(alpha: 0.15),',
      'lib/screens/achievements_screen.dart|color: cs.onSurface.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(6)),',
      'lib/screens/admin_api_keys_screen.dart|Center(child: Icon(Icons.vpn_key_rounded, size: 48, color: cs.onSurface.withValues(alpha: 0.08))),',
      'lib/screens/admin_api_keys_screen.dart|filled: true, fillColor: cs.onSurface.withValues(alpha: 0.04),',
      'lib/screens/admin_missing_items_screen.dart|Icon(Icons.check_circle_outline_rounded, size: 44, color: cs.onSurface.withValues(alpha: 0.12)),',
      'lib/screens/admin_podcasts_screen.dart|Divider(height: 1, color: cs.onSurface.withValues(alpha: 0.1)),',
      'lib/screens/admin_podcasts_screen.dart|Icon(Icons.download_done_rounded, size: 40, color: cs.onSurface.withValues(alpha: 0.1)),',
      'lib/screens/admin_podcasts_screen.dart|Icon(Icons.podcasts_rounded, size: 48, color: cs.onSurface.withValues(alpha: 0.1)),',
      'lib/screens/admin_podcasts_screen.dart|decoration: BoxDecoration(color: cs.onSurface.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(10)),',
      'lib/screens/admin_podcasts_screen.dart|fillColor: cs.onSurface.withValues(alpha: 0.05),',
      'lib/screens/admin_sessions_screen.dart|cs.onSurface.withValues(alpha: 0.08))),',
      'lib/screens/admin_users_screen.dart|Center(child: Icon(Icons.menu_book_rounded, size: 48, color: cs.onSurface.withValues(alpha: 0.08))),',
      'lib/screens/admin_users_screen.dart|filled: true, fillColor: cs.onSurface.withValues(alpha: 0.04),',
      'lib/screens/reading_log_screen.dart|Divider(height: 12, color: cs.onSurface.withValues(alpha: 0.12)),',
      'lib/screens/reading_log_screen.dart|Expanded(child: Divider(color: cs.onSurface.withValues(alpha: 0.12))),',
      'lib/screens/settings_screen.dart|Divider(height: 1, indent: 20, endIndent: 20, color: cs.onSurface.withValues(alpha: 0.06)),',
      'lib/screens/stats_screen.dart|backgroundColor: cs.onSurface.withValues(alpha: 0.06),',
      'lib/screens/stats_screen.dart|size: 48, color: cs.onSurface.withValues(alpha: 0.15)),',
      'lib/widgets/action_pill.dart|color: item.tint?.withValues(alpha: 0.14) ?? cs.onSurface.withValues(alpha: 0.06),',
      // Car mode's label: fg is pure black or white on the theme surface,
      // and at 0.6 it still clears 4.5:1 on the lightest and darkest
      // surfaces either mode uses.
      'lib/screens/car_mode_screen.dart|Icon(Icons.directions_car_rounded, color: fg.withValues(alpha: 0.6), size: labelSize + 6),',
      'lib/screens/car_mode_screen.dart|Text(l.carModeTitle, style: TextStyle(color: fg.withValues(alpha: 0.6), fontSize: labelSize, fontWeight: FontWeight.w600)),',
      'lib/widgets/ebook_reader_view.dart|color: fg.withValues(alpha: 0.08),',
      'lib/widgets/card_buttons.dart|Expanded(child: Divider(color: cs.onSurface.withValues(alpha: 0.12))),',
      'lib/widgets/card_buttons.dart|Icon(Icons.bookmark_outline_rounded, size: 48, color: cs.onSurface.withValues(alpha: 0.1)),',
      'lib/widgets/chromecast_button.dart|size: 18, color: Colors.white54,',
      'lib/widgets/chromecast_button.dart|style: OutlinedButton.styleFrom(foregroundColor: Colors.white60, side: const BorderSide(color: Colors.white12),',
      'lib/widgets/comic_reader_view.dart|: const Center(child: AdaptiveSpinner(color: Colors.white54, strokeWidth: 2)),',
      'lib/widgets/comic_reader_view.dart|const Center(child: Icon(Icons.broken_image_outlined, color: Colors.white38, size: 48)),',
      'lib/widgets/edit_author_sheet.dart|fillColor: cs.onSurface.withValues(alpha: 0.06),',
      'lib/widgets/edit_metadata_sheet.dart|Divider(color: cs.onSurface.withValues(alpha: 0.08), height: 1),',
      'lib/widgets/edit_metadata_sheet.dart|color: cs.onSurface.withValues(alpha: 0.06),',
      'lib/widgets/edit_metadata_sheet.dart|fillColor: cs.onSurface.withValues(alpha: 0.06),',
      'lib/widgets/episode_list_sheet.dart|Icon(Icons.podcasts_rounded, size: 48, color: cs.onSurface.withValues(alpha: 0.15)),',
      'lib/widgets/full_cover_viewer.dart|const Icon(Icons.broken_image_rounded, size: 48, color: Colors.white54));',
      'lib/widgets/full_cover_viewer.dart|errorWidget: (_, __, ___) => const Icon(Icons.broken_image_rounded, size: 48, color: Colors.white54),',
      'lib/widgets/full_cover_viewer.dart|style: IconButton.styleFrom(backgroundColor: Colors.black45),',
      'lib/widgets/metadata_lookup_sheet.dart|Divider(color: cs.onSurface.withValues(alpha: 0.08), height: 1),',
      'lib/widgets/metadata_lookup_sheet.dart|color: cs.onSurface.withValues(alpha: 0.06),',
      'lib/widgets/metadata_lookup_sheet.dart|fillColor: cs.onSurface.withValues(alpha: 0.06),',
      'lib/widgets/notes_sheet.dart|color: cs.onSurface.withValues(alpha: 0.15)),',
      'lib/widgets/sleep_timer_sheet.dart|side: BorderSide(color: cs.onSurface.withValues(alpha: 0.12)),',
      'lib/widgets/timeline.dart|color: cs.onSurface.withValues(alpha: 0.05),',
    };
    const textCues = ['TextStyle', 'copyWith(color', 'hintStyle', 'helperStyle', 'Text('];
    const iconCues = ['Icon(', 'AdaptiveSpinner'];
    int lastCue(String window, List<String> cues) {
      var best = -1;
      for (final cue in cues) {
        final at = window.lastIndexOf(cue);
        if (at > best) best = at;
      }
      return best;
    }

    // Alpha below 0.65 in any of the spellings the codebase uses: the
    // onSurface alpha form, withOpacity, withAlpha (out of 255), the
    // translucent white/black constants, a fadedInk step-down, and a
    // reader panel's fg faded toward its panel.
    final patterns = <RegExp, double Function(Match)>{
      RegExp(r'\.(onSurfaceVariant|onSurface)\s*\.\s*withValues\(\s*alpha:\s*(0?\.\d+)'):
          (m) => double.parse(m.group(2)!),
      RegExp(r'\bfadedInk\(\s*[^,]+,\s*(0?\.\d+)'): (m) => double.parse(m.group(1)!),
      RegExp(r'\bfg\s*\.\s*withValues\(\s*alpha:\s*(0?\.\d+)'): (m) => double.parse(m.group(1)!),
      RegExp(r'\.withOpacity\(\s*(0?\.\d+)'): (m) => double.parse(m.group(1)!),
      RegExp(r'\.withAlpha\(\s*(\d+)'): (m) => int.parse(m.group(1)!) / 255,
      RegExp(r'Colors\.(?:white|black)(10|12|24|26|38|45|54|60|61|70)\b'): (m) =>
          const {'10': .10, '12': .12, '24': .24, '26': .26, '38': .38, '45': .45, '54': .54, '60': .60, '61': .61, '70': .70}[m.group(1)!]!,
    };
    final failures = <String>[];
    for (final file in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      final text = file.readAsStringSync();
      for (final entry in patterns.entries) {
        for (final match in entry.key.allMatches(text)) {
          if (entry.value(match) >= 0.65) continue;
          final window = text.substring(match.start > 300 ? match.start - 300 : 0, match.start);
          if (lastCue(window, textCues) < 0 && lastCue(window, iconCues) < 0) continue;
          final lineStart = text.lastIndexOf('\n', match.start) + 1;
          final lineEnd = text.indexOf('\n', match.start);
          final line = text.substring(lineStart, lineEnd < 0 ? text.length : lineEnd).trim();
          if (allowlist.contains('${file.path}|$line')) continue;
          final lineNumber = text.substring(0, match.start).split('\n').length;
          failures.add('${file.path}:$lineNumber: $line');
        }
      }
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
  });
}
