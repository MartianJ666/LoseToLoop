# Lose To Loop — English Edition

Version 1.0.2. This is a standalone English-only copy of the existing game.

Open `project.godot` in Godot 4.7.2. The project contains its own scripts,
scenes, translations, artwork, music, sound effects and licences. It does not
load resources from the bilingual project.

The application name is **Lose To Loop**. Menus, narration, clues, tutorials,
tooltips, the opening wordmark and the credits use English. The edition ignores
the operating system language and does not offer a language selector.

Windows saves are stored separately in
`%APPDATA%/Godot/app_userdata/Lose To Loop English/`.
The original bilingual edition keeps its existing saves and settings.

This copy preserves the existing story, puzzles, music and version number.
It is the English baseline for further work; it is not the proposed new jam
scenario and has not been submitted anywhere.

## Windows build

The supplied executable is self-contained. Extract the Windows ZIP, then run
`LoseToLoop-English.exe`. Keep the included licences with redistributed copies.

The Windows export preset uses the local custom Godot template in
`E:/LoseToLoop/.tools/export/templates/`. When moving the project to another
computer, install the matching Godot 4.7.2 export templates and update those
two template paths, or clear them to use Godot's installed templates.

The Android preset has an English application label and retains the original
package identifier and signing configuration. No Android package is included
in this Windows delivery.

## Verification

The edition-specific tests are `tests/test_english_edition.gd` and
`tests/test_english_startup.gd`. Run tests with a separate APPDATA directory.
The page audit renders prepared states; it does not represent a manual replay
of the entire game.
