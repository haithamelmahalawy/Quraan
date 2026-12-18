// «الختمة الزاهرة» (طه الفهد) cut at the sheikh's pauses, and its pieces
// given to the faces of «الجمع المتقدم» a first time, to be reviewed in the
// app. Needs `npm i mpg123-decoder` here.
//   node split.mjs <page.mp3> <faces.json> <out.json> <url>
import { MPEGDecoder } from 'mpg123-decoder';
import fs from 'fs';

const [mp3, facesFile, outFile, url] = process.argv.slice(2);
const d = new MPEGDecoder();
await d.ready;
const r = d.decode(new Uint8Array(fs.readFileSync(mp3)));
const ch = r.channelData[0];
const sr = r.sampleRate;
const step = 0.05;
const win = Math.round(sr * step);
const rms = [];
for (let i = 0; i + win <= ch.length; i += win) {
  let s = 0;
  for (let j = i; j < i + win; j++) s += ch[j] * ch[j];
  rms.push(Math.sqrt(s / win));
}
const sorted = [...rms].sort((a, b) => a - b);
const thr = sorted[Math.floor(sorted.length * 0.9)] * 0.12;
const need = Math.round(0.35 / step);
const chunks = [];
let start = null;
let quiet = 0;
rms.forEach((v, i) => {
  if (v > thr) {
    if (start === null) start = i;
    quiet = 0;
  } else if (start !== null && ++quiet >= need) {
    chunks.push([start, i - quiet + 1]);
    start = null;
    quiet = 0;
  }
});
if (start !== null) chunks.push([start, rms.length]);
// A little of the pause kept on each side.
const pieces = chunks.map(([a, b]) => [
  +Math.max(0, a * step - 0.15).toFixed(2),
  +Math.min(ch.length / sr, b * step + 0.2).toFixed(2),
]);

// The faces in order; each given the pieces nearest its length, pieces left
// over skipped (the isti'adha, faces the app does not tell).
const faces = JSON.parse(fs.readFileSync(facesFile, 'utf8'));
const dur = pieces.map(([a, b]) => b - a);
const n = pieces.length;
const m = faces.length;
let k = dur.reduce((x, y) => x + y, 0) / faces.reduce((x, f) => x + f.chars, 0);
let best;
for (let round = 0; round < 4; round++) {
  const cost = Array.from({ length: n + 1 }, () => Array(m + 1).fill(Infinity));
  const from = Array.from({ length: n + 1 }, () => Array(m + 1).fill(null));
  cost[0][0] = 0;
  for (let i = 0; i <= n; i++) {
    for (let j = 0; j <= m; j++) {
      const c = cost[i][j];
      if (c === Infinity) continue;
      if (i < n && c + 2 < cost[i + 1][j]) {
        cost[i + 1][j] = c + 2;
        from[i + 1][j] = [i, j, null];
      }
      if (j < m) {
        let sum = 0;
        for (let e = i; e < Math.min(n, i + 4); e++) {
          sum += dur[e];
          const want = k * faces[j].chars;
          const cc = c + (sum - want) ** 2 / (want + 1) + (e - i) * 0.5;
          if (cc < cost[e + 1][j + 1]) {
            cost[e + 1][j + 1] = cc;
            from[e + 1][j + 1] = [i, j, [i, e]];
          }
        }
      }
    }
  }
  const got = [];
  let [i, j] = [n, m];
  while (i > 0 || j > 0) {
    const [pi, pj, span] = from[i][j];
    if (span) got.unshift(span);
    [i, j] = [pi, pj];
  }
  best = got;
  const said = got.reduce((x, [a, b]) => x + dur.slice(a, b + 1).reduce((p, q) => p + q, 0), 0);
  k = said / faces.reduce((x, f) => x + f.chars, 0);
}
const out = {
  url,
  pieces,
  faces: faces.map((f, j) => ({
    s: f.s, a: f.a, from: f.from, to: f.to, k: f.k, p: best[j],
  })),
};
fs.writeFileSync(outFile, JSON.stringify(out));
faces.forEach((f, j) => console.log(`${f.s}:${f.a} ${f.i} ${f.lead} → ${best[j].map((x) => x + 1).join('-')}`));
