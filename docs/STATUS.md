# Droub DZ v0.1.1

See [Lake Cup release notes](v0.1.1.md). This update adds four local events, a bridge and ridge loop, two ghost-enabled time trials and photo controls. The notes and benchmark below describe the prior version. They do not certify a new Windows build.

# v0.1.0 · historical baseline

**الخلاصة** — تقدر تسوق في شبكة تجريبية تاع البويرة بلا إنترنت وتلعب ثمانية سباقات. الرسومات مؤقتة. كامل الولاية والطرق الحقيقية والخريطة الوطنية المفصّلة ما زالوا قيد الإنجاز. ما كاين حتى دفع حقيقي. نسخة Windows خرجت من Godot، وجرّبنا الـEXE باستعمال Wine على Linux. ما زال ما تجرّبش على Windows أصلي.

## What is playable

- Original stylized 3D Bouira course network with a rising shutter, a 1.2 km drive to a workshop, underpass, rival cars, directional gates, results, replayable events and offline progress. Physical entry requires engine on, E and speed below 5 km/h. GPS selection cannot start a race.
- Eight driving challenges including two-lap circuit, time trial, timed sunrise with two validated branches, a drift score threshold and a night meeting. Viewpoints, double flash and three-event classic restoration are functional early versions. Completion of all eight awards a local bonus.
- Three starters and seven earned vehicles. Data drives the 50-entry catalog, gear and handling parameters, eligibility and shared parametric 3D previews. Paint, plate code, upgrade stages, day cycle, weather, surface grip, four views, orbit photo view, key mapping and some controller inputs are implemented. Some menus use Arabic text with Noto Kufi shaping.
- Two independent, non-transactional development products at 50 USD cents each. No checkout, actual entitlements or live listings. The test toggles exist only in debug. Cancellation is limited to leaving the catalog. No real purchase cancellation or platform restoration has been tested.

## Coverage and limits

| Area | State |
| --- | --- |
| 10 Bouira | Hand-authored road and district studies with town signs, workshop, cedar route, reservoir, gravel track, tower and service point. Eight events completed under scripted control. The complete wilaya has not been modeled. |
| 01–09, 11–69 | All 68 debug hubs reachable by graph from Bouira. Unreachable graph hubs = 0. Each uses a schematic road, bilingual gantry and garage radius. First 28 have simple two-rival runs, remaining 40 have timed sectors. All 68 need end-to-end drive checks. No finished wilayas or independently validated highway geometry. |
| Vehicles | All 50 IDs can drive in tests. Ten shared body families with variations, shared interiors, simplified arcade dynamics and synthesized sound. Unique finished bodies, suspension, drivetrains, gearbox behavior, full tuning and detailed interiors remain. |
| World | Coarse corridor boundaries, no full contact physics or prop collision. Scenery is instanced and distance-culled in cells, built at launch. AI follows gate lines with speed limits and simple braking. Cars can overlap. Lane networks, AI avoidance, full terrain streaming, regional landmark art, seam testing and national championship progression remain. |
| Other gaps | Further Arabic localization, controller validation, district ambience, replay ghosts, photo controls, manual weather refinement, detailed restoration stages, instant time-trial replay, a complete graphics menu, publisher integration and a real PC hardware test matrix remain. |

## Verification

The isolated Godot test scripts check the first drive from rest to reward and reload, ignition lockout, speed-gated entry, abort, duplicate payouts, wet braking, all eight free routes, all six starter/branch combinations, missed branch and reverse direction, graph accessibility, presets and rollback, menu navigation, vehicle and pack availability, save migration from a simulated P30 profile and reinstall. [Recorded tests](test-run.txt) include results and times. These are automated model and UI checks. The test driver starts at each event for the broader career suite. It follows the actual 1.2 km approach for the first-drive test.

The project was rebuilt from a local clean Git clone. Linux release execution was checked with the GL compatibility renderer. The Windows release was cross-exported and checked for x86-64 PE format. The standalone executable ran in a folder without supporting files using Wine 10 on Linux. It reached the graphics menu and the car left the garage after confirming the preset, toggling ignition and accelerating. Wine used software graphics and a dummy audio driver. Native Windows, real audio output, dedicated GPU performance and a remote clone remain unverified.

## Graphics measurements

Development snapshot with the same three presets on a Linux x86-64 cloud VM, Intel Xeon Platinum 8573C, Mesa 25.0.7 llvmpipe CPU OpenGL, 1280 × 720 window. The packaged Linux benchmark clicked all three Arabic choices, confirmed each and captured the same wet street and forest ascent. Some concurrent build work and shader compilation affected the run. [Frame data](benchmark-linux.json) predates final terrain, vehicle and UI changes. These figures only characterize the software-rendered test.

| Preset | Scale | MSAA | Avg fps | Slowest-frame fps | Peak renderer memory |
| --- | ---: | ---: | ---: | ---: | ---: |
| بيسي خرا | 67% | off | 3.14 | 1.42 | 28.0 MiB |
| بيسي متوسط | 90% | 2× | 0.90 | 0.65 | 41.9 MiB |
| بيسي تع ناسا | 100% | 4× | 0.69 | 0.46 | 53.0 MiB |

Each sample contains 22 frame times, so the 1% low estimator reduces to the slowest frame. This is too short for reliable 1% lows. The renderer reports allocations. Dedicated VRAM was unavailable. All presets were slow here. Use the first preset for software rendering. The 1080p/60 goal is unverified. VSync control was unavailable on this display.

### Rendering paths

StandardMaterial3D handles physical roughness, metallic paint, glass tint, rubber, wet asphalt, clear coat and emissive lamps. Generated normals add road grain. Sky reflections and ambient color track time of day. A simple shadow mesh sits under the car and higher presets add directional shadows. Windows are flat cards. Rain and droplets are drawn on a canvas with a simplified wiper mask. Headlights use a spotlight and haze uses depth fog. Water is a simple reflective surface. The build uses bilinear scaling and optional MSAA. Full interior mapping, dedicated contact shadows, planar captures, GPU weather particles, physical volumetrics, HDR bloom, motion blur, ambient occlusion, dynamic GI and temporal reconstruction remain unimplemented. No ray tracing or Lumen is active.
