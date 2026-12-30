# HORSE Poker (Unreal Engine, for the browser, Mac and Android)

A sample **HORSE poker** game built with **Unreal Engine**, for the **browser**, **Mac** and **Android**. [Play it in your browser](https://horse.stephens.page/unreal/), or see its Bevy and Unity versions at [horse.stephens.page](https://horse.stephens.page/). The UI is written entirely in C++ with Slate — no Blueprint assets — so the whole game is plain text in `Source/`.

## The game

Heads-up HORSE poker against a simple AI, with chips and fixed-limit betting. Each hand rotates through the five variants:

| | Variant | Deal | Goal |
|---|---------|------|------|
| **H** | Texas Hold'em | 2 hole + 5 community | best high hand |
| **O** | Omaha (Hi) | 4 hole + 5 community, use **exactly** 2 + 3 | best high hand |
| **R** | Razz | 7-card stud | best **A-5 low** (straights/flushes ignored, Ace low) |
| **S** | Seven-card Stud | 7 cards | best high hand |
| **E** | Stud Hi-Lo (8 or better) | 7 cards | pot **split** between best high and best qualifying low (8-or-better) |

- Antes each hand, then fixed-limit betting on every street (pre-flop/flop/turn/river for the board games; 3rd→7th street for the stud games). Small bet early, big bet on later streets, capped raises.
- Tap or click **Fold / Check / Call / Bet / Raise**. The opponent acts by a hand-strength heuristic per variant (high strength, low strength, or the better of the two for Hi-Lo).
- Opponent's hole cards stay hidden until showdown; in the stud games their up-cards are visible as they're dealt.
- Hi-Lo hands split the pot; Razz awards the low; the rest award the high. Win all the opponent's chips (or lose yours) to end the game.

### Audio

Looping background music plus sound effects (card deal, chip/bet, check, fold, win, lose), all procedurally synthesized. They are the same sounds as the [Bevy version](https://github.com/JacobStephens2/bevy-horse-poker), whose `src/audio.rs` and `src/music.rs` generate them; `SourceAudio/` holds the WAVs. They are imported into `/Game/Audio` (the music flagged looping) via `import_audio.py`; the music plays through an `AudioComponent` (held referenced so the looping sound isn't orphaned) and SFX fire via `PlaySound2D`, one after another when a turn makes several.

## Hand evaluation

`Source/CardGame/PokerEval.h` is a dependency-free C++ evaluator (so it can be unit-tested outside the engine):

- Best 5-of-N **high** hand (royal/straight flush down to high card, with correct kicker tie-breaks and the A-2-3-4-5 wheel).
- **Omaha** high using exactly two hole cards + three board cards.
- **A-5 lowball** for Razz and the low half of Stud Hi-Lo, with the **eight-or-better** qualifier.

## Layout

| Path | Purpose |
|------|---------|
| `Source/CardGame/PokerEval.h` | Pure-C++ poker hand evaluation (high / Omaha / A-5 low / 8-or-better) |
| `Source/CardGame/SHorseGameWidget.*` | The Slate UI, HORSE rotation, betting state machine, AI, showdown/pot split |
| `Source/CardGame/CardGamePlayerController.*` | Adds the widget to the viewport, sets touch/UI input |
| `Source/CardGame/CardGameGameModeBase.*` | Default game mode wiring |
| `Config/`, `Platforms/` | Project and packaging settings; the browser version's are in `Platforms/Wasm/` |
| `Build/Mac/Resources/` | Mac icon and sandbox entitlements |
| `build_mac.sh` | Builds, signs and packs the Mac version |
| `build_web.sh` | Builds the browser version |
| `Build/Wasm/make_page.py` | Adds the site's top bar and sound switch to Unreal's web page |
| `Content/Maps/Main.umap` | Minimal startup level |

## Building the browser version

Requires UE 5.9 with its web module (Epic Games Launcher: Unreal Engine 5.9 > Manage modules and plugins) and Emscripten 6.0.10.

```bash
WASM_EMSDK_ROOT=/path/to/emsdk ./build_web.sh
```

Output: `Archive/Wasm`, a folder of plain files. The game runs on several threads, so the web server has to send the headers in `Archive/Wasm/_headers`, answer requests for part of a file, and not compress files itself. `Archive/Wasm` holds each texture twice, for computers and for phones, and the page fetches the kind the player's device can use.

To try it locally, run `sh Archive/play-cardgame.sh`.

## Building the Mac app

Requires UE 5.9 (Epic Games Launcher install) and Xcode with its Metal toolchain.

```bash
./build_mac.sh
```

Output: `Archive/HORSE-Poker-Unreal-v2.1-mac.dmg`, for Apple silicon and macOS 14 or later. The script's header explains signing and notarizing.

## Building the Android APK

> The project now uses UE 5.9 build settings and turns engine plugins off by default. The published v2.0 APK was built with UE 5.7 before that change, and an Android build has not been made since.

Requires UE with the Android platform component, plus an Android SDK/NDK (NDK r27 `27.2.12479018`, build-tools 35.0.1, platform-34) and JDK 17. Export `ANDROID_HOME`, `ANDROID_NDK_ROOT`, `NDKROOT`, `NDK_ROOT`, `JAVA_HOME`, then:

```bash
UE="/path/to/UE_5.9"
PROJ="$PWD/CardGame.uproject"

# Compile the editor module (first time, so the editor sees the C++ classes)
"$UE/Engine/Build/BatchFiles/Mac/Build.sh" CardGameEditor Mac Development -project="$PROJ" -waitmutex

# Build + cook + package a self-contained APK (data inside the APK, no OBB)
"$UE/Engine/Build/BatchFiles/RunUAT.command" BuildCookRun \
  -project="$PROJ" -platform=Android -cookflavor=ASTC -clientconfig=Development \
  -build -cook -stage -package -pak \
  -archive -archivedirectory="$PWD/Archive" -nodebuginfo -nocompileeditor
```

Output: `Archive/Android_ASTC/CardGame-arm64.apk`. Install with:

```bash
adb install -r Archive/Android_ASTC/CardGame-arm64.apk
```

The evaluator can be sanity-checked on its own:

```bash
clang++ -std=c++17 test_poker.cpp -o test_poker && ./test_poker
```

> `bPackageDataInsideApk=True` (in `Config/DefaultEngine.ini`) bundles game data into the APK so a sideloaded build runs without an OBB file or Google Play Store key.

## Credits

Unreal® is a trademark or registered trademark of Epic Games, Inc. in the United States of America and elsewhere. Unreal® Engine, Copyright 1998 – 2026, Epic Games, Inc. All rights reserved.
