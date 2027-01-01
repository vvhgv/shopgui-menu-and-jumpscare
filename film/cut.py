"""Timeline shared by picture and sound: (name, start, length) in seconds."""
SEQ, t = [], 0.
for n, d in (("card1", 4.5), ("hall", 15), ("cellar", 15), ("night", 16), ("dark", 5), ("behind", 11), ("static", .5), ("gone", 1.7), ("fallen", 12), ("gone2", 1.2), ("title", 5), ("card2", 5), ("end", 3.5)):
    SEQ.append((n, t, d)); t += d
TOTAL = t; AT = {n: s for n, s, _ in SEQ}
STEPS = [1.0, 2.15, 3.3, 4.45, 5.5]  # the creature, in the last shot

# The one-minute edit: the parts of each section that stay (section, from, to)
KEEP = [("card1", 0, 4.5), ("hall", 4, 6.6), ("hall", 7, 10.2), ("hall", 11.8, 15), ("cellar", 4.6, 6.6), ("cellar", 10.4, 14.8), ("night", 0, 1), ("night", 6.4, 12.5),
        ("dark", 2.3, 5), ("behind", 4, 11), ("static", 0, .5), ("gone", 0, 1.2), ("fallen", 3, 5.6), ("fallen", 6.8, 12), ("gone2", 0, .3), ("title", 0, 5), ("card2", 0, 5), ("end", 0, 3.5)]
SPANS = [(AT[n]+a, AT[n]+b) for n, a, b in KEEP]
