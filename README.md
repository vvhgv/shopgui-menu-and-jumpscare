# shopgui-menu-and-jumpscare

## Murkhide in the browser

`horror-game/` is a first-person horror game that runs in any browser. Serve the folder (`python3 -m http.server` inside it) and open the page. Find five fuses, power the exit door, get out.

`horror-game/video.mp4` is a one-minute cartoon about making it. Its sources are in `video/`. To make it again, serve the repository root on port 8124, then in `video/` run `voices.py`, `capture.js` (with `menu`, `build` and `game`), `sound.js`, `mix.py` and `render.js`, and join the frames and `work/mix.wav` with ffmpeg.

Voices: Kokoro v0.19 `am_michael` and `bm_lewis` (Apache 2.0). 3D: three.js 0.149 (MIT).
