"""Timeline shared by picture and sound: (name, start, length) in seconds."""
SEQ, t = [], 0.
for n, d in (("card1", 4.5), ("hall", 15), ("cellar", 15), ("night", 16), ("dark", 5), ("behind", 11), ("static", .5), ("gone", 1.7), ("fallen", 12), ("gone2", 1.2), ("title", 5), ("card2", 5), ("end", 3.5)):
    SEQ.append((n, t, d)); t += d
TOTAL = t; AT = {n: s for n, s, _ in SEQ}
STEPS = [1.0, 2.15, 3.3, 4.45, 5.5]  # the creature, in the last shot
