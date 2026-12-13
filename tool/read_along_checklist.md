# Read along scenario pass

How to run: install a homelab build on the emulator (see the
android-emulator-testbed skill), sign in with the test account, and open a
book that has both an ebook and an audiobook from its "Read along" button.
Take a screenshot at each step and keep the flutter logcat tag alongside.

Coordinates below are for the 1080x2400 emulator. `input swipe X Y X Y MS`
with equal endpoints is a long press of MS milliseconds.

## Gestures

- [ ] Long press a word (about 1200 ms): the word is selected and the
  selection toolbar shows. The top and bottom bars do not move, and the page
  does not turn. Release near the left edge and near the right edge too.
- [ ] Long press and drag a selection handle, then release: no tap action,
  no page turn, bars unchanged.
- [ ] Tap the selection's highlight action while playing: audio keeps
  playing, the highlight appears, read along keeps following.
- [ ] Same while paused.
- [ ] Add a note to the selection while playing: audio keeps playing.
- [ ] Tap an existing highlight: its menu opens, audio keeps playing.
- [ ] Center tap: bars toggle once. The page stays where it was.
- [ ] Rapid center taps (three in a second): bars end in a steady state.
- [ ] Left edge tap turns back a page and read along stops following.
  "Back to narration" returns to the spoken page.
- [ ] Right edge tap turns forward a page and read along stops following.
- [ ] Swipe forward and back while playing: page turns, read along stops
  following, "Back to narration" returns.
- [ ] With page turns set to tap only, a swipe does not turn the page and
  does not stop following. With turns set to swipe only, an edge tap does
  not turn or stop following.

## Jumps

- [ ] Contents jump while playing: lands on the chosen chapter, bars return
  to their previous state, read along follows from there or offers
  "Back to narration".
- [ ] Search result jump while playing: same checks.
- [ ] Bookmark and annotation jumps from the notes list: same checks.
- [ ] Jump, then immediately toggle the bars: page stays on the jump target.

## Playback

- [ ] Play and pause from the reader controls while following.
- [ ] Play and pause from the media notification.
- [ ] Pause, browse two pages, resume: read along returns to the narration.
- [ ] Sleep timer pauses: page and bars stay put.

## Looks and layout

- [ ] Classic look, word mode: words light in time, pages turn at sentence
  ends that cross the page.
- [ ] Classic look, sentence mode: whole sentences light.
- [ ] Disappearing Ink: the page is written in, turns happen in place.
- [ ] Other looks (any remaining read along styles): same checks.
- [ ] Scroll mode: the page scrolls with the voice, a touch stops the
  follow, "Back to narration" returns.
- [ ] Change the margin while playing: text stays on the spoken sentence.
- [ ] Change the font size while playing: same check.
- [ ] Rotate the phone while playing: page keeps the spoken sentence.
- [ ] Background the app and return: playback and follow resume.
- [ ] Cross a chapter boundary while playing: heading and first sentence
  light, no page ping-pong.

## Opening paths

- [ ] "Read along" button on the book card opens the reader already
  following, with audio playing.
- [ ] Plain "Read" opens without audio; starting read along from inside
  the reader follows without a pause or a jump back.

Record for each step: pass, or the steps, expected and actual, with the
screenshot paths.
