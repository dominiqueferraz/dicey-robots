# Dicey Robots

This Flutter game uses Dart package `dicey_robots` and bundle ID `group.kleinfour.games.diceyrobots` on both iOS and Android. It adapts the supplied Dice Mech Duel prototype for mobile screens. The project was generated from `../tools/flutter-template`.

## Campaign design

The [game design](docs/game-design.md) covers the world, mecha, combat and campaign progression. [Chapter 1 — Awakening](docs/awakening.md) follows the first expedition from the opening scene through the boss and its aftermath. The home screen shows **New Game** on first launch. **Continue** returns to the saved scene or battle. Starting over requires confirmation and replaces the campaign and its unlocks. Choose **Home** in the chapter or battle menu to leave without losing progress. **Settings** controls the first battle’s tutorial tips and whether the enemy forecast starts expanded. Follow the blackbird to Shutter 03 and open the hangar. Tap a name to rotate that robot to the front. **Wake** reveals its last record before the first fight. Open the gear menu for **Classic duel** in the opening or hangar. It has its own save. The hangar menu also holds unit records, storage and replay options.

Long-press a robot in the hangar or tap the parts card to inspect its [starting loadout](docs/awakening.md#selection). Long-press your robot during a fight to open its profile. Tap or swipe between **Loadout** for powers and equipment and **Combos** for dice patterns and effects. Choose Magpie for an extra tuning step, Anvil for up to four points of carried block or Spark for two extra damage on a loaded pair and the ability to fire overlapping combos together. During the Needle fight, optional gold bubbles point to the suggested die, weapon or control. Toggle tips in the gear menu. After defeating Needle, open **Swap combos** to change one of your five equipped routines. Tap a slot and choose a replacement. The [combo library](docs/awakening.md#combo-library) records unlocks across the campaign and saves each robot’s choices separately. Tap **Scrap** after a win to bank materials and uncover a wreck record. Needle yields 1 scrap, Clasp or Siphon yields 2 and the Collector yields 3. The assembly gantry also gives you one free part per route victory. Open **Workshop** in the hangar, at route selection or during refit to reread records, fit any stored part for free or spend 4 scrap to build a part from a defeated route enemy. One part fits at a time. Needle always uses standard gear.

**Return to hangar** saves your checkpoint. Switch units, change gear and resume. Leaving an unfinished fight resets it to preparation. Choose **Home** instead to preserve the exact turn. Docking on a win banks the wreck and keeps any pending part choice.

Tap **Power** to activate Entrench, pick a die for Spare Parts, or choose a face and target for Synchronize. **Undo** cancels the effect. Moving dice keeps it active. Tuning or rerolling cancels it. Attack spends the once-per-fight charge. Retry a loss with the same seed, or refit at the gantry before retrying the Collector. After clearing the chapter, choose a route directly from the hangar or use **Replay Needle** in its menu. Chapter 2 is a teaser.

The campaign uses the same articulated renderer and combat board as the duel. The opening and ending are tap-through scenes. [Campaign tests](test/campaign_test.dart) cover the six routes, combat rules, compact layouts and a complete playthrough. Run the full arena and navigation suite on one device at a time with `bin/flutter test integration_test/verify_arena.dart -d <android-emulator-id>` or add `--flavor 'Dicey Robots'` for iOS.

## Playing a duel

Pilot Magpie (60 HP) against Anvil (100 HP). Each bubble shows a move symbol, damage after defenses beside a burst and block or guard beside a shield. Screen readers announce the move and any active effects. Small orange numbers beside health show the damage each robot will take. Combo damage is included in the total.

Tap Anvil’s bubble to expand it with the original attack strength and next move. The small dice below your hand show the five upcoming replacements. This forecast stays open across turns until you collapse it. The gear opens the guide, turn number and restart option.

Tap a die and a weapon, or drag it into place. Tap a loaded die to return it. Select a die to reveal the minus and plus controls for tuning. You have two pips per turn. Moving back toward the original value refunds the cost.

Reroll up to twice per turn without attacking. Loaded dice stay put. Select a die and tap Hold to protect it in the tray, or Release to roll it again. Loading a held die removes the manual hold. Each free die gets an independent roll from 1 to 6, which may repeat its current value. This resets its tuning cost. Holds expire after the last roll or at the end of the turn. The replacement queue only advances when you spend dice.

Each weapon has two sockets. Its icon and name stay visible when both sockets are full. Fist damage loses the enemy’s guard once. The cannon accepts 4–6 and ignores guard. Shield dice absorb incoming hits. You act first, so a knockout prevents retaliation. Tap the arena to speed up playback.

Each combo keeps its pattern name and example dice visible, even during tuning and after use. White dice match loaded faces and gray dice suggest what to add. Any faces that fit the pattern count. Only loaded dice contribute. Classic duel, Magpie and Anvil highlight one combo per turn. Tap another matching combo to switch. In the campaign, Spark’s Resonance lets the same dice trigger all matching combos together. Gold combos fire on Attack. The top of each bubble shows damage and block. Spark’s active combo symbols follow the order of the five slots below. Each slot shows its own bonus. Tap a gold combo to skip it this turn. Tap it again before attacking to restore it. On a later turn, match the dice again to use it. Tap an unavailable combo to see the requirements. A dimmed combo is spent. Each can fire once. Unused dice retain their tuned values next turn. The queue replaces spent dice in original hand order.

## Prototype analysis and port

The key decision is whether to spend a high die now or keep it for a later pattern. Five visible replacements and two visible enemy moves make that choice predictable. Anvil cycles through Punch, Cannon, Brace and Slam. After each cycle, damaging moves gain three attack points. The original enemy and single duel are retained. The two optional rerolls per turn make combos easier to assemble. The prototype’s bot results are simulations, with no measured human win rate.

- [Fight rules](lib/fight.dart) implement the seeded twelve-die bag, move schedule, finishers, damage preview and local save format. The turn commits before animation so closing the app during playback resumes after that turn.
- [Flutter board](lib/main.dart) handles input, layout, health, the damage preview and local preferences. Browser saves are separate. This build is silent.
- [Arena](lib/arena.dart) embeds a [Flame game](lib/arena/arena_game.dart) that draws the articulated robots and chapter scenes on a Flutter canvas. [Combat playback](lib/arena/battle.dart) snapshots the turn before it commits and reports intermediate health for display.
- [Rule tests](test/fight_test.dart) include the TypeScript seed 42 sequence across two bags. [Widget tests](test/widget_test.dart) exercise compact phones, larger phones and tablets. [Device test](integration_test/duel_test.dart) exercises the Flame arena and verifies cannon playback and combo selection.

The launcher icon and Reservoir title artwork show Magpie with a blackbird. The home screen and opening use hand-drawn vector lettering. Two four-panel illustrations supply the scenery for the offline renderer. It draws the articulated mecha, effects and story events over the appropriate panel. Five ivory pips are inset in the side of its angular head. Barlow and Big Shoulders are distributed under the [Barlow license](fonts/barlow-OFL.txt) and [Big Shoulders license](fonts/bigshoulders-OFL.txt).

## Develop and test

Use Flutter 3.50.x, Python 3.8+, and Git on macOS. iOS builds require Xcode and Android builds require the Android SDK. Run these commands from the project root.

```sh
bin/flutter doctor
bin/flutter pub get
bin/flutter analyze
bin/test
bin/flutter devices
bin/flutter test integration_test/duel_test.dart --flavor 'Dicey Robots' -d <ios-simulator-id>
```

The launcher finds Flutter on PATH or in `FLUTTER_ROOT`. Use it for Flutter commands and plugin generation. It prepares a shared Flutter tool so Xcode uses the named app target for plugin registration and prepares framework headers before signing.

```sh
# iOS
bin/flutter run --flavor 'Dicey Robots' -d <ios-device-id>

# Android
bin/flutter run -d <android-device-id>
bin/storage apk
```

Phones stay in portrait. iPad, iPhone Duo and Android tablets (at least 600 dp smallest width) support landscape. Rotate during a fight to put the controls beside the arena. Configure an Android release keystore before distributing a release APK or app bundle.

## Local storage

Include one screenshot of each completed app feature or visible fix in the final response. Show the running app and keep the image accessible after worktree cleanup. Leave bulk capture flags off. Save other visualisations only when explicitly requested or strictly necessary.

If a check needs temporary files, run `bin/storage capture -- COMMAND`. It runs in a fresh working directory with `CAPTURE_DIR` and `TMPDIR` pointing there. Use absolute paths for tools outside that directory. Inspect the results within the command. The directory is removed on success or failure. Files on devices and writes to other locations are outside its scope.

For a feature screenshot, choose a new subdirectory under the task’s writable output directory outside the checkout. Use `bin/storage capture --keep NAME DESTINATION -- COMMAND`. The command must create the named file in the temporary directory. Only explicitly named PNG, JPG and WebP files are copied to a new destination outside the checkout. Keep originals and baselines separate.

Use `bin/storage apk` for ARM64 or add `--target android-x64` for x86-64. It keeps the installable `build/app/outputs/flutter-apk/app-debug.apk`. After a verified build in Git, it removes idle generated debug native libraries and an identical Gradle APK when safe. Use `--keep-intermediates` for incremental debugging. Use normal Flutter commands for releases and multi-architecture checks.

The Gradle wrapper uses the binary distribution. Matching Flutter launcher and SDK versions share one compiled tool across worktrees under `~/Library/Caches/GameArtifacts/flutter-tool`. If the shared cache is read-only, the launcher reuses a matching snapshot or builds in `.dart_tool/flutter-tool`. Xcode archive intermediates are temporary. The verified archive and build history survive cleanup.

Preview checkout-specific caches and Xcode intermediates with `bin/storage clean`. Inspect the list and run `bin/storage clean --apply` only while idle. Cleanup uses Git and `lsof`. Storage commands warn below 75 GiB free.

## iOS archives

Before building, `bin/archive` runs `bin/check-archive` to check the Flutter test suite and local README links. Run it separately to diagnose failures without creating an archive or counting a test build. Extend `bin/check-archive` when adding release checks. Use `bin/archive --skip-checks` to bypass these checks for one build. Archive verification still runs.

Set your Apple developer team in `ios/Flutter/Signing.local.xcconfig` for signed device builds. Git ignores this file.

```xcconfig
DEVELOPMENT_TEAM = YOUR_TEAM_ID
```

Run `bin/archive --no-codesign` to build and verify a local unsigned archive. Run `bin/archive` for a development-signed archive, or `bin/archive --open` to open the verified result in Xcode Organizer. Archives are saved under `~/Developer/GameArtifacts/group.kleinfour.games.diceyrobots/archives/`. The script checks the scheme, product, bundle ID, version, and build number. For signed archives it also checks the embedded provisioning profile exists and verifies the code signature.

The next build number starts above the highest saved or verified build, counting each still-pending test run that observed compilation. Linked Git worktrees share history in the primary checkout's `build/ios/archive-history.jsonl`. Before Git initialization the history lives in the project itself. Unsigned previews leave the version and compilation count available for the next signed archive.

The initial version in `pubspec.yaml` is `0.1.0+1`. A fresh project starts at build 1, and each recorded test compilation advances the next archive number. Use `--patch`, `--minor`, or `--major` for a version bump. Minor and major bumps prompt for confirmation. A verified signed archive normally saves its version and build number to `pubspec.yaml`. For explicit overrides, use `--version` or `--build-number` and add `--save-version` to save the override.
