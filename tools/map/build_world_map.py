"""Dünya haritası verisini üretir: data/config/world_map.json

Kaynak: Natural Earth 1:50m "Admin 0 - Countries" (kamu malı, https://www.naturalearthdata.com).
Kaynak dosya repoda tutulmaz. Kullanım (yalnız standart kütüphane):

    python -I tools/map/build_world_map.py ne_50m_admin_0_countries.geojson data/config/world_map.json

Koordinatlar Miller izdüşümüyle 0-20000 tam sayısına çevrilir. Ortak sınırlar tek kez
sadeleştirilir; böylece komşu ülkeler arasında boşluk ya da bindirme olmaz.
"""

import json
import math
import sys

SCALE = 20000
WEST, EAST = -169.0, 191.0
SOUTH, NORTH = -56.5, 79.0
TOLERANCE = 10.0
MIN_AREA = 360.0
MAX_ROUNDS = 8
SKIP = {"ATA"}
PLACES = {
    "kayseri": (35.48, 38.73),
    "germany": (10.3, 51.0),
    "italy": (12.6, 42.8),
    "middle_east": (43.8, 33.0),
    "russia": (38.5, 55.8),
    "usa": (-95.0, 39.5),
}


def miller(lat):
    return 1.25 * math.log(math.tan(math.pi / 4 + 0.4 * math.radians(lat)))


TOP, BOTTOM = miller(NORTH), miller(SOUTH)
ASPECT = math.radians(EAST - WEST) / (TOP - BOTTOM)


def project(lon, lat):
    x = (lon - WEST) / (EAST - WEST) * SCALE
    y = (TOP - miller(lat)) / (TOP - BOTTOM) * SCALE
    return round(x, 3), round(y, 3)


def area(ring):
    total = 0.0
    for (x1, y1), (x2, y2) in zip(ring, ring[1:] + ring[:1]):
        total += x1 * y2 - x2 * y1
    return abs(total) / 2 / ASPECT


def distance(p, a, b):
    ax, ay, bx, by, px, py = a[0], a[1] / ASPECT, b[0], b[1] / ASPECT, p[0], p[1] / ASPECT
    dx, dy = bx - ax, by - ay
    length = dx * dx + dy * dy
    t = 0.0 if length == 0 else max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / length))
    return math.hypot(px - ax - t * dx, py - ay - t * dy)


def simplify(points, tolerance):
    """Douglas-Peucker; uçlar korunur."""
    keep = {0, len(points) - 1}
    stack = [(0, len(points) - 1)]
    while stack:
        first, last = stack.pop()
        best, index = tolerance, None
        for i in range(first + 1, last):
            d = distance(points[i], points[first], points[last])
            if d > best:
                best, index = d, i
        if index is not None:
            keep.add(index)
            stack += [(first, index), (index, last)]
    return [points[i] for i in sorted(keep)]


def read_rings(path):
    with open(path, encoding="utf-8") as source:
        features = json.load(source)["features"]
    rings = []
    for feature in features:
        code = feature["properties"]["ADM0_A3"]
        if code in SKIP:
            continue
        geometry = feature["geometry"]
        polygons = geometry["coordinates"]
        if geometry["type"] == "Polygon":
            polygons = [polygons]
        for polygon in polygons:
            # Yalnız dış halka: içteki ülkeler (Lesotho gibi) üstüne çizilir.
            outer = polygon[0]
            shift = 360.0 if max(p[0] for p in outer) < WEST + 1 else 0.0
            points = [project(p[0] + shift, p[1]) for p in outer]
            clean = [p for i, p in enumerate(points) if p != points[i - 1]]
            if len(clean) >= 3 and area(clean) >= MIN_AREA:
                rings.append((code, clean))
    return rings


def find_junctions(rings):
    """Komşuları halkadan halkaya değişen noktalar: ortak sınırın başladığı ve bittiği yerler."""
    neighbours, junctions = {}, set()
    for _, ring in rings:
        for i, point in enumerate(ring):
            pair = frozenset((ring[i - 1], ring[(i + 1) % len(ring)]))
            if neighbours.setdefault(point, pair) != pair:
                junctions.add(point)
    return junctions


def crosses(a, b, c, d):
    def side(p, q, r):
        value = (q[0] - p[0]) * (r[1] - p[1]) - (q[1] - p[1]) * (r[0] - p[0])
        return (value > 0) - (value < 0)

    def within(p, q, r):
        return min(p[0], q[0]) <= r[0] <= max(p[0], q[0]) and min(p[1], q[1]) <= r[1] <= max(p[1], q[1])

    s1, s2, s3, s4 = side(a, b, c), side(a, b, d), side(c, d, a), side(c, d, b)
    if s1 != s2 and s3 != s4:
        return True
    return (
        (s1 == 0 and within(a, b, c))
        or (s2 == 0 and within(a, b, d))
        or (s3 == 0 and within(c, d, a))
        or (s4 == 0 and within(c, d, b))
    )


def is_simple(ring):
    """Kendini kesmiyor ve bir noktadan iki kez geçmiyor mu (yoksa oyun çizemez)?"""
    count = len(ring)
    if count < 3 or len(set(ring)) != count:
        return False
    edges = [(ring[i], ring[(i + 1) % count]) for i in range(count)]
    for i in range(count):
        a, b = edges[i]
        for j in range(i + 2, count - (i == 0)):
            c, d = edges[j]
            if max(c[0], d[0]) < min(a[0], b[0]) or min(c[0], d[0]) > max(a[0], b[0]):
                continue
            if crosses(a, b, c, d):
                return False
    return True


def rounded(ring):
    points = [(round(x), round(y)) for x, y in ring]
    points = [p for i, p in enumerate(points) if p != points[i - 1]]
    # Yuvarlamanın bıraktığı git-gel çıkıntıları (A, B, A) atılır.
    changed = True
    while changed and len(points) > 3:
        changed = False
        for i in range(len(points)):
            if points[i - 1] == points[(i + 1) % len(points)]:
                for index in sorted({i, (i + 1) % len(points)}, reverse=True):
                    del points[index]
                changed = True
                break
    return points


def simplify_ring(ring, junctions, tolerances, finer):
    """finer: bu halkanın yaylarının toleransı yarıya iner (ortak yayda komşu da aynısını alır)."""
    cuts = [i for i, p in enumerate(ring) if p in junctions]
    if not cuts:
        # Ada ya da tek komşulu ülke: iki halkada da aynı olan uç noktalardan bölünür.
        cuts = sorted({ring.index(min(ring)), ring.index(max(ring))})
    result = []
    for n, start in enumerate(cuts):
        end = cuts[(n + 1) % len(cuts)]
        arc = ring[start : end + 1] if end > start else ring[start:] + ring[: end + 1]
        # Ortak yay iki ülkede ters yönde gezilir; hep aynı yönde sadeleştirilir.
        flip = arc[0] > arc[-1] or (arc[0] == arc[-1] and arc[1] > arc[-2])
        if flip:
            arc = arc[::-1]
        key = (arc[0], arc[1], arc[-1])
        if finer:
            tolerances[key] = tolerances.get(key, TOLERANCE) / 2
        arc = simplify(arc, tolerances.get(key, TOLERANCE))
        if flip:
            arc = arc[::-1]
        result += arc[:-1]
    return result


def main(source, target):
    rings = read_rings(source)
    junctions = find_junctions(rings)
    tolerances = {}
    bad = []
    for _ in range(MAX_ROUNDS):
        shapes = [rounded(simplify_ring(ring, junctions, tolerances, False)) for _, ring in rings]
        bad = [i for i, shape in enumerate(shapes) if not is_simple(shape)]
        if not bad:
            break
        for i in bad:
            simplify_ring(rings[i][1], junctions, tolerances, True)
    countries = {}
    for i, (code, _) in enumerate(rings):
        if i in bad:
            print("UYARI: çizilemeyen parça atlandı:", code, len(shapes[i]))
            continue
        countries.setdefault(code, []).append([v for p in shapes[i] for v in p])
    lines = [
        '    {"id": "%s", "rings": %s}' % (code, json.dumps(countries[code], separators=(",", ":")))
        for code in sorted(countries)
    ]
    with open(target, "w", encoding="utf-8", newline="\n") as output:
        output.write('{\n  "source": "Natural Earth 1:50m, public domain",\n')
        output.write('  "aspect": %.4f,\n  "scale": %d,\n' % (ASPECT, SCALE))
        x, y = project(*PLACES["kayseri"])
        output.write('  "home": [%.4f, %.4f],\n' % (x / SCALE, y / SCALE))
        output.write('  "countries": [\n' + ",\n".join(lines) + "\n  ]\n}\n")
    print("ülke:", len(countries), "nokta:", sum(len(r) // 2 for c in countries.values() for r in c))
    for name, place in PLACES.items():
        x, y = project(*place)
        print("%s: [%.4f, %.4f]" % (name, x / SCALE, y / SCALE))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
