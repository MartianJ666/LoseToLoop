# Interaction Sound Effects

These short, locally synthesized mono WAVs provide quiet tactile feedback for actions that previously had no dedicated sound.

The generator defines 64 action-specific WAVs. Of these, 63 are referenced by game interactions; `rope_pull.wav` is an unused first-pass sound, superseded by the more specific `rope_end_pull.wav` and `rope_loop_pull.wav`. Ten additional WAVs from the earlier generic set remain in this folder and are not referenced by the game. Similar but different actions have separate clips; the same physical action may use the same clip when it appears in another puzzle.

The generator is tools/generate_interaction_sfx.py. All files are deterministic mono PCM WAVs, designed to sit quietly under the scene audio.

The effects are deliberately brief and low in level. They are omitted during clue auditions, recorded material playback, heartbeat taps, timed engraving, and the layered overload performance so those sounds remain clear. Playback and source changes that already produce meaningful clue audio use that audio as feedback rather than layering a click over it. Continuous turntable-speed adjustment uses a throttled, quiet handling sound; changing discrete settings, offsets, or NPC choices uses a quiet one-shot.

The settings screen controls action and one-shot sound effects separately from scene music. Both paths use the current `level_sfx_volume` scale; a short, fast scene-music duck keeps action transients audible. Long recorded clue playback stays at its authored level, while short auditory cue effects follow the same effect slider as other one-shots.
