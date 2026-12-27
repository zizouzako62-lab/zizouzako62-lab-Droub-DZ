"""Stage licensed road data separately from the authored game.

Usage: python tools/import_osm.py /path/to/algeria.osm.pbf /outside/git/roads.sqlite
Requires osmium==4.4.0. Coordinates in metres in local tangent approximation.
"""
import hashlib
import json
import math
import pathlib
import sqlite3
import sys

import osmium

SCALE = 27
ORIGIN = (36.375,3.90)


def project(lat,lon):
    return (round((lon-ORIGIN[1])*111320*math.cos(math.radians(ORIGIN[0]))/SCALE,3),
            round((ORIGIN[0]-lat)*111320/SCALE,3))


def stage(source,out):
    if out.exists():
        raise FileExistsError(out)
    with source.open('rb') as stream:
        digest=hashlib.file_digest(stream,'sha256').hexdigest()
    db=sqlite3.connect(out)
    db.executescript("""
    create table metadata(sha256 text,credit text);
    create table roads(id integer primary key, tile_x int,tile_z int, tags text, spline text);
    create table turns(id integer primary key, tags text, members text);
    create table places(id integer primary key, lat real,lon real,tags text);
    """)
    db.execute('insert into metadata values (?,?)',(digest,'© OpenStreetMap contributors, ODbL 1.0'))
    # Use original node IDs as graph vertices. Never weld by spatial intersection.
    stream=osmium.FileProcessor(str(source)).with_locations('sparse_mem_array')
    stream=stream.with_filter(osmium.filter.TagFilter(('type','restriction'),('place','town'),('place','city'),
        *(('highway',road) for road in ('motorway','trunk','primary','secondary','motorway_link','trunk_link','primary_link','secondary_link'))))
    for obj in stream:
        tags=json.dumps(dict(obj.tags),ensure_ascii=False)
        if obj.is_node() and 'place' in obj.tags:
            db.execute('insert into places values(?,?,?,?)',(obj.id,obj.location.lat,obj.location.lon,tags))
        elif obj.is_way() and obj.tags.get('highway'):
            points=[[n.ref,*project(n.lat,n.lon)] for n in obj.nodes if n.location.valid()]
            if len(points)<2: continue
            _,x,z=points[0]
            db.execute('insert into roads values(?,?,?,?,?)',(obj.id,x//512,z//512,tags,json.dumps(points,separators=(',',':'))))
        elif obj.is_relation() and obj.tags.get('type')=='restriction':
            members=[[m.role,m.type,m.ref] for m in obj.members]
            db.execute('insert into turns values(?,?,?)',(obj.id,tags,json.dumps(members)))
    db.execute('create index tile on roads(tile_x,tile_z)')
    db.commit()
    for table in ('roads','turns','places'):
        print(table,db.execute('select count(*) from '+table).fetchone()[0])
    db.close()


if __name__=='__main__':
    stage(*map(pathlib.Path,sys.argv[1:]))
