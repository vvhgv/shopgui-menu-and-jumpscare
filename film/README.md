# لا تُضِئ

A one-minute found-footage horror short starring Murkhide, made entirely from code.

```
pip install bpy scipy scikit-image opencv-python-headless pillow
# title cards and wall decals (already in assets/):
npm i playwright @fontsource/amiri @fontsource/aref-ruqaa && node art.js assets
for s in hall cellar night behind fallen; do python3 scene.py $s frames; done
python3 sound.py film.wav
python3 grade.py frames film.wav film.mp4
```

`monster.py` reads the creature's shape from `../MurkhideSculptor.luau`.
