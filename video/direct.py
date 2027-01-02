"""Decides when he says what: reads work10/plan.json (what happened) and writes work10/say.json."""
import json, glob, random
from lines10 import SAY
random.seed(5); D = {}
for f in glob.glob('work10/lines_[0-9]*.json'): D.update(json.load(open(f)))
json.dump(D, open('work10/lines.json', 'w')); P = json.load(open('work10/plan.json')); say = {}; busy = []
parts = lambda c, i: len(SAY[c][i].split('|')); dur = lambda c, i: sum(D[f'{c}_{i}_{j}']['dur'] + .3 for j in range(parts(c, i)))
free = lambda a, b: all(b <= x or a >= y for x, y in busy)
def put(c, i, t):
    a = t
    for j in range(parts(c, i)): say[f'{c}_{i}_{j}'] = round(t, 3); t += D[f'{c}_{i}_{j}']['dur'] + .3
    busy.append((a - .2, t))
E = P['E']; deaths = [e[0] for e in E if e[1] == 'death']; win = [e[0] for e in E if e[1] == 'win'][0]; dead = lambda a, b: any(a < d + 2 and b > d - .1 for d in deaths)
put('intro', 0, 1.2); put('win', 0, win + .7)
for i, t in enumerate(deaths): put('death', i, t + 2.1)
for i, t in enumerate(P['tries']): put('start', i, max([t + .8] + [y + .4 for x, y in busy if x < t + 1 < y + 1.5]))
used = {}; miss = 0
def event(c, t, late):
    global miss
    k = used.get(c, 0)
    for i in list(range(k, len(SAY[c]))):
        d = dur(c, i)
        for s in range(int(late * 10)):
            a = t + .2 + s / 10
            if free(a, a + d) and not dead(a, a + d): put(c, i, a); SAY[c][k], SAY[c][i] = SAY[c][i], SAY[c][k]; order(c, k, i); used[c] = k + 1; return
    miss += 1
def order(c, k, i): # keep recordings in step with the swapped script
    if k == i: return
    for store in (D, say):
        a = {j: store.pop(f'{c}_{k}_{j}') for j in range(4) if f'{c}_{k}_{j}' in store}; b = {j: store.pop(f'{c}_{i}_{j}') for j in range(4) if f'{c}_{i}_{j}' in store}
        for j, v in b.items(): store[f'{c}_{k}_{j}'] = v
        for j, v in a.items(): store[f'{c}_{i}_{j}'] = v
for c, late in (('fuse', 2.5), ('chase', 1.6), ('see', 1.2), ('safe', 2), ('hide', 1.5)):
    for e in E:
        if e[1] == c: event(c + (str(e[2]) if c == 'fuse' else ''), e[0], late)
hot = []; st = None
for e in E:
    if e[1] == 'chase': st = e[0]
    if st and e[1] in ('safe', 'death'): hot.append((st, e[0])); st = None
for a, b in hot: # keep shouting through a long chase
    t = a + 1
    while t < b:
        k = used.get('more', 0)
        if k < len(SAY['more']) and free(t - 1.3, t + dur('more', k) + .6) and not dead(t, t + dur('more', k)): put('more', k, t); used['more'] = k + 1
        t += .5
t = P['tries'][0] + 3; n = 0
while t < win - 2 and n < len(SAY['idle']):
    d = dur('idle', n)
    if free(t - .9, t + d + .5) and not dead(t, t + d + .3) and not any(t < b and t + d > a for a, b in hot): put('idle', n, t); n += 1; t += d + random.uniform(2.2, 4.2)
    else: t += .25
say = dict(sorted(say.items(), key=lambda x: x[1])); json.dump(say, open('work10/say.json', 'w')); json.dump(D, open('work10/lines.json', 'w'))
it = list(say.items()); gaps = [(round(it[i][1] + D[it[i][0]]['dur'], 1), round(it[i + 1][1] - it[i][1] - D[it[i][0]]['dur'], 1)) for i in range(len(it) - 1)]
print(len(say), 'lines; idle', n, 'of', len(SAY['idle']), '; events without a remark', miss, '; overlaps', [g for g in gaps if g[1] < 0], '; long silences', [g for g in gaps if g[1] > 9], '; last ends', it[-1][1] + D[it[-1][0]]['dur'])
