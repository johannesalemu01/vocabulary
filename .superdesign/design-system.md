# WordDaily — Design System

Style source: "Minimalist Editorial" (Serene library style), adapted from a cinematic web hero to a native mobile app. User direction: **modern, elegant**.

## Product context

WordDaily is a mobile app (Flutter, iOS + Android, 390×844 reference viewport) that teaches **one English word per day**.

Jobs to be done:
- "Give me one beautiful, memorable word each morning in under a minute."
- "Let me hear how it's pronounced and see it used in a real sentence."
- "Quiz me so it actually sticks, and show my streak so I keep coming back."
- "Let me look back at past words and keep the ones I love."

Key screens (bottom tab bar: Today · Archive · Saved · Settings; Quiz opens full-screen):
1. **Today** — date, streak, the word as the hero, phonetic + play-audio button, part of speech, numbered definitions, an example sentence with the word emphasized, synonym chips, save-to-favorites, "Take today's quiz" CTA, small source attribution line.
2. **Quiz** — one question at a time, 4 options, exactly one correct; instant feedback (correct/incorrect + short explanation); segmented progress; final score screen. Question types: definition→word, word→definition, synonym match, fill-in-the-blank (sentence with a blank), listen-and-choose (play audio, pick spelling).
3. **Archive** — search field, past words grouped by month, each row: date, word, one-line definition, saved indicator.
4. **Saved (Favorites)** — same row style as Archive, with empty state.
5. **Settings** — daily reminder toggle + time, theme (System / Light / Dark), streak stats, offline cache info, About with attributions ("Powered by Wordnik" logo slot linking to wordnik.com, Merriam-Webster credit, Free Dictionary / Wiktionary CC BY-SA credit).

Every screen needs loading (skeleton), error (retry), and empty states. The app works offline with cached content — show a subtle "Offline · showing saved content" banner when relevant.

## Typography

- **Display: 'Instrument Serif'**, weight 400 only, regular + italic.
  - Word of the day hero: 72px, line-height 0.95, letter-spacing -2px.
  - Screen titles: 40px, line-height 1.0, letter-spacing -1px.
  - Quiz prompts / example sentences: 26–30px, line-height 1.2.
  - Italic Instrument Serif for emphasis inside sentences (the featured word) and for part-of-speech labels.
- **Body / UI: 'Inter'**, weights 400 / 500 / 600.
  - Body 17px/1.5, secondary 15px/1.45, captions 13px, micro labels 11px uppercase with 0.14em tracking (500 weight).
- Sentence case everywhere except micro labels. No other font families.

## Color

Monochrome editorial palette with one restrained accent. Deep navy ink instead of pure black text.

Light theme:
- Background: #FFFFFF
- Surface (cards, chips, inputs): #F5F6F8
- Surface raised: #FFFFFF with border #E6E8EC
- Hairline / divider: #E6E8EC
- Primary text (ink): #0F172A
- Muted text: hsl(215, 25%, 32%) ≈ #3D4A5C (meets 4.5:1)
- Subtle text (captions): #5B6576
- Primary action: #000000 background, #FFFFFF text (pill buttons)
- Accent (sparingly: active tab, progress, streak flame, links, the emphasized word): #2E4BD9 (refined ultramarine)
- Accent tint: #EEF1FD
- Success: #157A4B on #E8F5EE · Error: #B42318 on #FDEDEA (always paired with an icon, never color alone)

Dark theme:
- Background: #0B0F17
- Surface: #141A24 · raised border #222A36
- Primary text: #F1F3F7 · Muted: #A6B0C0 · Subtle: #8892A3
- Primary action: #FFFFFF background, #0B0F17 text
- Accent: #8FA2FF · Accent tint: #1A2140
- Success: #4ADE80-ish muted #5FD39A on #10261B · Error: #FF8A7A on #2A1412

## Spacing, shape, depth

- 4px base grid; screen side padding 24px; section gaps 28–32px.
- Radii: chips and buttons fully rounded (pill, 9999px); cards and option tiles 20px; inputs 16px; bottom sheets 28px top corners.
- Depth is mostly flat: hairline borders and surface tints. One soft shadow allowed for floating elements (tab bar, sheets): 0 8px 30px -12px rgba(15,23,42,0.18).
- No gradients washes, no glassmorphism blobs, no emoji, no left-border accent cards.

## Components

- **Pill button (primary)**: black (#000) bg, white Inter 16px/500, height 56px, full width on mobile, pressed state scale 0.98.
- **Pill button (secondary)**: transparent, 1px #E6E8EC border, ink text.
- **Icon button**: 44×44 circle, hairline border; filled-accent variant for play-audio.
- **Chip**: surface bg, 14px Inter, 8px×14px padding, pill.
- **Option tile (quiz)**: 64px tall, 20px radius, hairline border, letter badge A–D (28px rounded square) + label; selected-correct: success tint + check icon; selected-wrong: error tint + x icon; others fade to 50%.
- **Segmented progress**: N thin pills (6px tall), filled = ink (or accent), remaining = hairline color.
- **Tab bar**: 4 items (icon + 11px label), active = ink + accent dot indicator, inactive = subtle text; hairline top border; respects safe area.
- **List row (archive/saved)**: left date block (day number in Instrument Serif 28px over 11px weekday label), word in Instrument Serif 24px, one-line definition in 15px muted, trailing chevron or bookmark; hairline dividers.
- **Streak pill**: surface bg, flame icon in accent, "12" bold + "day streak".
- Icons: thin 1.75px stroke line icons (Lucide style), 20–22px.

## Motion

- Entrance: fade-rise (opacity 0→1, translateY 16px→0, 500ms ease-out), stagger 80ms for word → phonetic → definitions.
- Quiz feedback: option tile color transition 200ms; feedback sheet slides up 280ms.
- Buttons: press scale 0.98, 150ms. Respect reduced-motion.

## Constraints

- Mobile only, 390×844 reference; safe areas top/bottom; touch targets ≥44px.
- Text contrast ≥4.5:1 in both themes.
- Use ONLY these fonts, colors, radii and component styles. Do not introduce other fonts, colors, gradients or visual styles.
- Real content only: example word "ephemeral" (adjective, /ɪˈfɛmərəl/; 1. lasting a very short time; 2. lasting one day only; example: "Fame in the world of rock and pop is largely ephemeral."; synonyms: fleeting, transient, momentary, short-lived; antonyms: permanent, enduring).
