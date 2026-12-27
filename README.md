# Droub DZ v0.1.1 | دروب

## دروب DZ • كأس السد

زيد اكتشف جسر تيلسديت ومزرعة الرياح في البويرة. اضغط **M** واختار **كأس السد**. روح لنقطة الانطلاق، نقص السرعة لأقل من 5 كم/س واضغط **E**. كمّل السباقات الأربعة وخذ 3500 نقطة إضافية مرة واحدة.

## Lake Cup

- Four new starts bring Bouira to 12 events. Follow the bronze roads to Dam Rush, Westbound TT, Wind Farm and Bouira Tour. Finish all four for an extra 3,500 CR. The original championship remains separate.
- Events 04 and 10 remember your fastest recorded run without recovery. Replay against a translucent car and see checkpoint time differences. Disable the car in the pause menu.
- Press P to freeze the scene. Drag to orbit, scroll to zoom, use the arrows to move, Space to pause rotation and P to resume driving.
- Original save location and unlocks retained. Back up your save before switching versions. The routes are fictional. There is no live store.

Windows x86-64 with OpenGL 3.3. The executable is unsigned. Automated Godot tests cover gameplay logic. Native Windows play, frame rates and visual quality still need verification.

**من الحومة للقمّة** · Bouira driving prototype · Godot 4.7.2 · offline

## البداية
حمّل وافتح Droub-DZ.exe مباشرة على Windows 64-bit. اختار الغرافيك وأكّد. شعل الموتور بـ **I**. تقدر تختار سيارة بـ **G** ولا تخرج مباشرة بـ **W**. اتبع الخط الأخضر 1.2 كم. فوت النفق، نقص السرعة ووقف تحت لافتة الورشة واضغط **E**. إذا ظهرتلك نتيجة ولا إشعار، اضغط **E** باش تغلقو.

## Quick start
Download and run the single unsigned Droub-DZ.exe on a Windows x86-64 PC with OpenGL 3.3 support. Data, fonts and notices are embedded in the EXE. The first launch defaults to the lightest preset. You can switch quality on the first screen. No installer, account, store or internet is needed. On Linux use the project source in Godot. Native Windows validation of this version is pending.

Confirm a graphics preset. Press **I** to start. At home use **G** to choose any starter or drive straight ahead with **W**. Follow the mint GPS line through the underpass. Brake before the Atelier 10 gantry at 1,200 m, stop within 13 m, press **E**, then wait for GO. Use the minimap to anticipate turns. At 108 km/h allow at least 41 m to brake on dry asphalt, 62 m in the wet, plus reaction distance. Use **R** if you miss a gate.

| Input | Function |
| --- | --- |
| W / S · A / D | Throttle / brake then reverse · steering |
| I · Space · Shift | Ignition · handbrake · free-drive boost |
| Q / F | Down / up in manual mode |
| L · B · V · H | Lamps · flash / hold high beams · wiper speed · horn |
| C · P | Cycle chase, hood, bumper, cockpit · orbit photo view |
| M · E | GPS map / nearest waypoint · acknowledge or enter below 5 km/h |
| G · Esc | Garage when stopped at home · pause, controls, language, graphics, abort |
| R · T | Recover · restart current event or retry at its finish |
| Gamepad | Left stick, triggers, B brake-slide, X ignition, A interact, Y camera, Start pause, Back map |

**Progression.** M selects destinations. Drive to the site to start. Home lets you wait an hour, choose weather, preview cars, change paint and plate, or buy combined tuning stages with earned credits. All twelve events pay by position. A first completion of the original eight gives a 5,000 CR bonus. The drift circuit needs 20 points from slides. The sunrise event starts at 05:00, with 180 seconds after GO. Cross the common gate, choose a branch, cross its gates and rejoin at the reservoir approach. The guidance line defaults to the forest until the tunnel gate is crossed.

**Secrets.** Stop near Café 10 after 19:00, tap B twice within 1.3 seconds, then drive to the new marker. The blue door near the water tower along the gravel track reveals the classic. Finish three different events after discovery. Find the three gold viewpoints for the van. Use M → Viewpoints to target the next one.

**Saves.** Data lives under Godot's per-user `app_userdata/Droub DZ` directory, e.g. `%APPDATA%/Godot/app_userdata/Droub DZ` on Windows. A free-drive autosave runs every ten simulated seconds of play and on close. Races save on completion. The previous save is retained as a backup. The separate display configuration supports `Droub-DZ.exe -- --safe`. This temporarily uses the lowest preset. Esc changes language and controls. Some labels and fixed key hints remain English or show defaults.

## Edit and build
1. Install Godot **4.7.2 Standard** and its matching official export templates for Windows and Linux. The available editor was Godot. There is no Unreal dependency or Unreal project.
2. Import `project.godot` in the Project Manager. Press F5 for the full startup flow. Open `main.tscn` and press F6 to skip the loading screen. World and menus are built at runtime. Edit game/drive.gd for road vertices, race gates and physics, game/art.gd for geometry, game/atlas.gd for experimental connections, data/*.json for catalogs. No external art download is needed.
3. With godot on PATH, run `godot --headless --import` then `godot`. On Linux run `./tools/build.sh` for import, automated checks and both exports. For Windows only, create build/ and run `godot --headless --export-release Windows` or choose Project → Export → Windows → Export Project with debug disabled. No scene baking is required.
4. Run `./tools/test.sh` after import on Linux. It isolates user data. Launch `godot -- --DZ_MAP_FULL --DZ_CARS` for both development catalogs, omit either switch for separate tests. Debug builds only. Use an isolated user data directory for these tests. The release game has only the free Bouira course network. No switch triggers a purchase.
5. To run the graphics comparison use `Droub-DZ.exe -- --benchmark`. It automatically clicks each preset and confirms in a separate configuration, writes screenshots and benchmark.json under user data, then exits. Allow several minutes on a software renderer. Run `-- --capture` to save a fixed road screenshot.
6. See [progress](docs/STATUS.md), [sources and offline import](docs/SOURCES.md), [coverage manifest](data/wilayas.json), [vehicle catalog](data/cars.json) and [frame samples](docs/benchmark-linux.json).

## Repository
Local Git branch main. Private creation was denied by GitHub. No push or public mirror was made. With repository creation authorization, create a new empty private Droub-DZ under the verified owner, check owner, URL, visibility and isPrivate again, then add the matching remote and push main. Verify remote HEAD and a clean checkout before announcing a URL. Git LFS is configured for future binary assets. No LFS payloads are required by this build.
