# How to download Roblox (video)

`how_to_download_roblox.mp4` is the finished 1080x1920 video. To change it:

1. `npm install`, and `pip install kokoro-onnx faster-whisper soundfile`
2. `python voice.py <model folder> work` speaks the script (edit the lines in `L`). The model folder needs
   `model.onnx`, `tokenizer.json`, `am_fenrir.bin` and `am_michael.bin` from `onnx-community/Kokoro-82M-v1.0-ONNX`,
   and a `whisper` folder next to it holding `Systran/faster-whisper-base.en`.
3. `node render.js stills 1,5,10` makes test frames and the event times; `node render.js all` draws every frame (needs Playwright)
4. `python mix.py` makes the music and sound effects
5. `ffmpeg -framerate 30 -i work/f/%05d.jpg -i work/audio.wav -c:v libx264 -crf 19 -pix_fmt yuv420p -c:a aac -shortest how_to_download_roblox.mp4`

Font: Luckiest Guy (Apache 2.0). Roblox, App Store and Google Play icons belong to their owners.
