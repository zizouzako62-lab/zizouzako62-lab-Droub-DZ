# Source register and import notes

Access date from the build machine was 2026-12-27. The game ships original procedural art, geometry, engine effects and shaders, the supplied brief's names and product definitions and the font below. No scraped map tiles, imagery, real vehicle badges, third-party car meshes or music are included.

| Record | Origin and use |
| --- | --- |
| brief | User-supplied project brief. Arabic register and aliases, working names, roster, objectives and prices. Official Arabic spelling validation and rights clearance for commercial names remain open. |
| JO25 | [Algerian Official Gazette 25, p.4](https://www.joradp.dz/FTP/JO-francais/2026/F2026025.pdf#page=4). Count of 69 verified from French text. Reference only. |
| JO58-p9 | [Gazette 58, 12 August 2026, p.9](https://www.joradp.dz/FTP/JO-FRANCAIS/2026/F2026058.pdf#page=9). Codes and French names 59–69 checked against the table. Arabic issue 87 and full local cross-checks remain pending. No PDF art used. |
| author-estimate | Approximate design anchors and schematic corridors manually specified for scale studies. No surveyed boundaries or lane claims. |
| Noto Kufi Arabic Bold | Google Inc. and Google LLC, [Noto Fonts](https://github.com/notofonts/noto-fonts), Debian fonts-noto-core file, unmodified. SIL OFL 1.1, permitted redistribution and embedding with [notice](../art/Noto-license.txt). |
| Godot | Official [4.7.2-stable](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable) export templates, embedded game PCK. MIT and bundled third-party terms in Godot-LICENSE.txt and Godot-COPYRIGHT.txt. |
| DZ-261226 | [Geofabrik Algeria, 2026-12-26](https://download.geofabrik.de/africa/algeria/algeria-261226.osm.pbf), © OpenStreetMap contributors, [ODbL 1.0](https://www.openstreetmap.org/copyright). Offline staging only. Separate from executable, art and private code. |

## Offline staging
Use Python 3.12 with osmium 4.4.0. Obtain the PBF above separately. SHA-256 of the tested snapshot is `02e64dd07eb7fa5e2b5c5fa9c4007b3cece56d206cf5482175ac6a2473c862c2`. If the dated download expires, use an authorized archive or explicitly record a new snapshot and checksum.

    python -m venv ../osm-env
    ../osm-env/bin/pip install osmium==4.4.0
    ../osm-env/bin/python tools/import_osm.py ../algeria.osm.pbf ../roads.sqlite

The last command runs offline. Supply an unused output path. The staged SQLite file holds 58,990 principal highway ways, 6,071 restriction relations and 652 town/city nodes in the tested snapshot. Road points retain source node IDs and original tags including one-way, layer, tunnel, surface and bridge where present. Each line is indexed by the 512 m cell containing its first point. Turn members retain type, role and ID. Restriction references may include minor ways outside the filter. Crossing geometry alone never establishes a junction. This is an intermediate database. Lane routing, restrictions enforcement, full tile clipping, DEM draping, building import, field verification and seam tests remain open. Keep derived data separate. Before public use, provide required attribution and offer the derived database or allowed reconstruction under ODbL where applicable. No OSM database is included in Git or the release packages.

## Scale
Game X points east and Z south. The national study uses X = (longitude − 3.90) × 111320 × cos(36.375°) / 27 and Z = (36.375 − latitude) × 111320 / 27 metres. These are equirectangular estimates, compressed 27:1. They distort distant terrain. The hand-built Bouira network replaces the central anchor with a dense fictional layout. GPS sums planar road edges from the nearest segment projection, including the approach offset. It excludes road grade. The garage-to-workshop segment is 1,200 game metres. The executable does not read staged OSM data.

Copernicus DEM, Sentinel-2, the provincial tourism inventory and Wikimedia imagery have not been incorporated. Source and license review for each district's landscape and landmarks is outstanding.
