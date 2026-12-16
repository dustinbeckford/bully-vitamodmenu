"""Builds bmnav.bin, the street network the Vita overlay draws and finds routes on, from the game's own GRIDS.DAT.
usage: build_nav.py <GRIDS.DAT, or patch.obb> <bmnav.bin>"""
import struct, sys, zipfile
from math import hypot

def network(text):
    nodes, links, road, cur = [], {}, 0, -1
    for line in text.splitlines():
        t = line.strip()
        if t == 'PEDGRID': road, cur = 0, -1
        elif t == 'CARGRID': road, cur = 1, -1
        elif t == 'LINK': cur = -1                      # link blocks repeat data the nodes already have
        elif t.startswith('Position '):
            nodes.append(tuple(float(v) for v in t[9:].split(',')[:3]) + (road,)); cur = len(nodes) - 1
        elif cur >= 0 and t.startswith('LINKID '): links.setdefault((road, t[7:]), []).append(cur)
    assert len(nodes) >= 100, 'GRIDS.DAT could not be read (unexpected format)'
    edges = [(v[0], v[1], 1) for v in links.values() if len(v) == 2]
    roads = [j for j, m in enumerate(nodes) if m[3]]
    for i, n in enumerate(nodes):                       # join footpaths to the nearest road
        if n[3]: continue
        near = [(hypot(n[0]-nodes[j][0], n[1]-nodes[j][1]), j) for j in roads if abs(n[2]-nodes[j][2]) < 4]
        d, j = min(near, default=(99, -1))
        if d < 22: edges.append((i, j, 2))
    parent = list(range(len(nodes)))
    def root(a):
        while parent[a] != a: a = parent[a]
        return a
    for a, b, _ in edges: parent[root(a)] = root(b)
    outdoor = [i for i, n in enumerate(nodes) if n[0] > -135]
    start = next(i for i in outdoor if nodes[i][3])
    while True:                                         # outdoor footpath islands: join the closest pair
        main = [i for i in outdoor if root(i) == root(start)]; rest = [i for i in outdoor if root(i) != root(start)]
        d, i, j = min(((hypot(nodes[i][0]-nodes[j][0], nodes[i][1]-nodes[j][1]), i, j) for i in rest for j in main), default=(99, 0, 0))
        if d >= 60: break
        edges.append((i, j, 2)); parent[root(i)] = root(j)
    return nodes, edges

if __name__ == '__main__':
    src, out = sys.argv[1:3]
    if zipfile.is_zipfile(src):
        with zipfile.ZipFile(src) as z: data = z.read(next(n for n in z.namelist() if n.lower().endswith('/grids.dat')))
    else: data = open(src, 'rb').read()
    nodes, edges = network(data.decode('latin1'))
    assert len(nodes) <= 2600 and len(edges) <= 4200, 'too large for the overlay'
    with open(out, 'wb') as f:
        f.write(struct.pack('<4sII', b'BMN1', len(nodes), len(edges)))
        for x, y, z, r in nodes: f.write(struct.pack('<4h', round(x*10), round(y*10), round(z*10), r))
        for a, b, k in edges: f.write(struct.pack('<4H', a, b, k, 0))
    print('street network:', len(nodes), 'nodes', len(edges), 'links')
