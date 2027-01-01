// Usage: node render.mjs <timing.json> <song> <out.mp4>      (full video, 30 fps)
//        node render.mjs <timing.json> --still <dir> t1 t2 …  (test frames)
// Needs: npm i three@0.170 esbuild playwright, and ffmpeg.
import { build } from "esbuild"; import { createRequire } from "module"; import { spawn, execFileSync } from "child_process"; import fs from "fs"; import path from "path"; import os from "os";
const { chromium } = createRequire(import.meta.url)("playwright"), here = path.dirname(new URL(import.meta.url).pathname), [timing, song, out, ...times] = process.argv.slice(2), FPS = 30, WORKERS = 4;
const js = (await build({ entryPoints: [path.join(here, "dance.js")], bundle: true, write: false, format: "iife", alias: { "timing.json": path.resolve(timing) }, nodePaths: (process.env.NODE_PATH || "").split(":").filter(Boolean) })).outputFiles[0].text;
async function open() {
  const b = await chromium.launch({ args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist"] }), p = await b.newPage({ viewport: { width: 720, height: 1280 } });
  p.on("pageerror", e => { console.error(String(e)); process.exit(1); }); p.on("console", m => m.type() === "error" && console.error(m.text().slice(0, 600)));
  await p.setContent("<body></body>"); await p.addScriptTag({ content: js }); await p.waitForFunction("window.ready"); return [b, p];
}
if (song === "--still") {
  const [b, p] = await open(); for (const t of times) { const t0 = Date.now(); fs.writeFileSync(path.join(out, `f_${t.padStart(6, "0")}.jpg`), Buffer.from(await p.evaluate(t => frame(t, .9), +t), "base64")); console.log(t, Date.now() - t0, "ms"); } await b.close();
} else {
  const n = Math.floor(JSON.parse(fs.readFileSync(timing)).length * FPS), tmp = fs.mkdtempSync(path.join(path.dirname(path.resolve(out)), "parts-")), parts = []; let done = 0;
  await Promise.all(Array.from({ length: WORKERS }, async (_, w) => {
    const a = Math.floor(n * w / WORKERS), z = Math.floor(n * (w + 1) / WORKERS), file = path.join(tmp, `${w}.mp4`); parts[w] = file; const [b, p] = await open();
    const ff = spawn("ffmpeg", ["-y", "-v", "error", "-f", "image2pipe", "-c:v", "mjpeg", "-r", FPS, "-i", "-", "-threads", "1", "-c:v", "libx264", "-preset", "medium", "-crf", "21", "-pix_fmt", "yuv420p", file], { stdio: ["pipe", "inherit", "inherit"] }), end = new Promise((r, j) => ff.on("close", c => c ? j(new Error("ffmpeg " + c)) : r()));
    for (let i = a; i < z; i++) { const buf = Buffer.from(await p.evaluate(t => frame(t, .95), i / FPS), "base64"); if (!ff.stdin.write(buf)) await new Promise(r => ff.stdin.once("drain", r)); if (++done % 100 === 0) console.log(`${done}/${n}`); }
    ff.stdin.end(); await end; await b.close();
  }));
  fs.writeFileSync(path.join(tmp, "list.txt"), parts.map(f => `file '${f}'`).join("\n"));
  execFileSync("ffmpeg", ["-y", "-v", "error", "-f", "concat", "-safe", "0", "-i", path.join(tmp, "list.txt"), "-i", song, "-map", "0:v", "-map", "1:a", "-c:v", "copy", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", out], { stdio: "inherit" }); fs.rmSync(tmp, { recursive: true }); console.log("wrote", out);
}
