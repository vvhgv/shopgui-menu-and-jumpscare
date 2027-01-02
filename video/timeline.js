// Start time of every spoken line and every cut, in seconds. Used by the picture and the sound.
window.TL = {
  end: 60.5,
  say: { m1: 0.9, c1: 4.4, m2: 8.1, c2: 11.6, m3: 15.8, c3: 20.0, c4: 32.0, m4: 36.2, m5: 42.6, m6: 46.0, c5: 53.4, m7: 56.0 },
  shots: [ // [from, name, camera x, y, zoom at start, zoom at end]
    [0, 'room', 960, 540, 1, 1.05], [4.2, 'room', 1370, 500, 1.55, 1.63], [7.9, 'room', 640, 500, 1.6, 1.72], [11.4, 'room', 1370, 500, 1.5, 1.62],
    [15.6, 'room', 960, 540, 1.1, 1.16], [19.8, 'room', 1370, 500, 1.6, 1.72], [23.1, 'build'], [31.5, 'menu'], [35.8, 'game'], [51.6, 'room', 960, 540, 1, 1.04], [55.8, 'room', 640, 560, 1.35, 1.45], [58.3, 'card']]
};
