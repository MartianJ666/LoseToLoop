# Closing Track Demo

Development branch: `codex/closing-track-demo`.

This is a playable Windows prototype built from the standalone English project.
Open `scenes/jam_main.tscn`, or export with **Windows Closing Track Demo**.
The earlier English campaign is still available in `scenes/main.tscn`.

The new loop has two memories and three listening spots. Move over or click
Counter, Window and Door. Replay the reference, listen to the two local takes,
then keep a take or release it. Kept voices play together. Match both the
background and the rhythm to move to the second memory and the closing scene.
Nothing requires live rhythm tapping or music notation.

Undo, redo, readback, progressive help, visual sound clues, volume sliders,
reduced motion and pause/resume are included. Esc opens the pause menu. Ctrl+Z
and Ctrl+Y control undo/redo; 1–3 select listening spots. The primary way to
play is still the visible interface.

Demo progress uses `jam_closing_track_demo.json` and settings use
`jam_closing_track_settings.cfg`, inside the English edition's separate user
directory. No existing campaign save is replaced. The version metadata remains
1.0.2; this build is identified as a Demo, not a new official release.

## Contributions and limitations

- Codex: new Godot implementation, deterministic temporary sound synthesis,
  integration, automated input/layout checks and packaging.
- Opus 5.5 via the user-designated service: game/music consultation and the
  original temporary note tables, chord sequence and arrangement specification.
- Gemini 3.8 Flash via the user-designated service: English story, UI, clues
  and feedback text, including corrections after implementation review.
- This revision uses RinGin's delivered Theme1 piano accompaniment and melody,
  with optional completion strings and a continuous same-key ending. Only rhythm clues and rain remain temporary
  synthesized effects. Clues use 80 BPM and do not contain separate noise beds.
- Reference/solo listening silences background music and other clue layers;
  music returns gradually. Rain uses one shared player. Theme1 repeats every
  36 seconds while preserving the original melody's extra bar and release tail.
- Opus service recovered on 2026-11-04. Its document review and corrected final
  policy now drive the arrangement: piano stays, melody emerges with matching
  choices, and quiet strings enter upon completion. No ghost layers are added.
  Three-beat clues repeat every 4.5 seconds. Opus returned audio_access=false
  even for the attached capability test; this was not a listening review.
  Gemini reviewed the full copy and puzzle summary, with
  follow-up corrections checked against actual mechanics.
- The existing shop illustration and icon come from Lose To Loop. The exterior
  is a simple placeholder. Asset production history and jam reuse eligibility
  still need checking before any public competition submission.
- The official jam theme recording is not in the game or the preview audio.
- The application works offline. External model services were used during
  development; their credentials and request payloads are not shipped.

The source/data/input/export checks are automated. They are not a blind human
playtest or a final listening review. The preview demonstrates known solutions
and does not establish first-time completion length.
