# shopgui-menu-and-jumpscare

Murkhide, a Roblox horror game. Open `Murkhide.rbxlx` in Roblox Studio. After changing a `.luau` file,
run `python3 build_place.py` to put it into the place.

## The BAM BAM dance

The BAM BAM button on the title screen plays `MurkhideDance`: the PDHM123g avatar dancing on a car.
Click, tap or press a key to skip it.

- **Song:** Roblox only plays sounds uploaded to it. Upload the video's audio, then put its ID in `SONG`
  at the top of `MurkhideDance.luau`. Until then a simple built-in beat plays.
- **Avatar:** it is stored in `PDHM123gData1` to `6`. To swap in a newer export, run
  `python3 tools/pack_avatar.py <folder with the OBJ>`, then `python3 build_place.py`.
