// «الوافي في شرح الشاطبية» by عبد الفتاح القاضي (ت ١٤٠٣ هـ): a concise,
// widely taught explanation of every bayt of the Shatibiyya.
// Rebuild: node tool/build_wafi_explanations.js [download-cache-directory]
// Source: the Shamela text (no. 38075, 4th ed., مكتبة السوادي 1412/1992,
// printed page numbers) as served by quranpedia.app, one file per chapter.
// Al-Wafi quotes each bayt as «N - first hemistich ... second hemistich»
// and then explains it. Its numbering is checked against manzumat.json
// (index n-1 is bayt n) by comparing the quoted text, not trusted alone.
const fs = require('fs');
const path = require('path');
const os = require('os');
const base = 'https://quranpedia.app/books/b38075/';
const sections = 36;
const cache = process.argv[2] || path.join(os.tmpdir(), 'quraan-wafi');
const root = path.resolve(__dirname, '..');
const poems = JSON.parse(fs.readFileSync(path.join(root, 'assets/data/manzumat.json'), 'utf8'));
// «[تصوير]» marks a spot of the scan the Shamela typist flagged; it is not
// text. Between two quoted bayts it stands for no explanation: the bayts
// are then explained together after the later one.
const plain = s => s.replace(/<sup\b[\s\S]*?<\/sup>/g, '').replace(/\[تصوير\]/g, '')
  .replace(/<[^>]*>/g, '')
  .replace(/&nbsp;|&#160;/g, ' ').replace(/&quot;/g, '"').replace(/&lt;/g, '<')
  .replace(/&gt;/g, '>').replace(/&#39;/g, "'").replace(/&amp;/g, '&')
  .replace(/\s+([:؛،.])/g, '$1').replace(/\s+/g, ' ').trim();
const letters = s => s.normalize('NFC').replace(/[أإآٱ]/g, 'ا')
  .replace(/ى/g, 'ي').replace(/ـ/g, '').replace(/[^ء-ي]/g, '');
const grams = s => new Set(Array.from({ length: Math.max(0, s.length - 2) }, (_, i) => s.slice(i, i + 3)));
const verses = new Map(poems.shatibiyya.map(v => [v[0], grams(letters(v[2] + v[3]))]));
// The share of the quote's letter trigrams found in bayt n (a quote may
// give only part of the bayt).
function similarity(text, n) {
  const g = grams(letters(text)), v = verses.get(n);
  if (!v || !g.size) return 0;
  let common = 0;
  for (const x of g) if (v.has(x)) common++;
  return g.size < 8 ? 0 : common / g.size;
}
const sleep = ms => new Promise(r => setTimeout(r, ms));
// A paragraph that does not end a sentence was cut by a printed line or
// page break; the next one continues it. A colon leads on as well, mostly
// to the very word it introduces.
const continues = s => !/[.؛!؟?»)\]"]$/.test(s);

(async () => {
  fs.mkdirSync(cache, { recursive: true });
  const blocks = [];
  for (let s = 1; s <= sections; s++) {
    const file = path.join(cache, `s${s}.html`);
    if (!fs.existsSync(file)) {
      const r = await fetch(`${base}s${s}.html`);
      if (!r.ok) throw new Error(`${s}: ${r.status}`);
      fs.writeFileSync(file, await r.text());
      await sleep(800);
    }
    const html = fs.readFileSync(file, 'utf8');
    for (const a of html.matchAll(/<article class="bk-page"[^>]*data-loc="([^"]+)"[^>]*>([\s\S]*?)<\/article>/g)) {
      const body = /<div class="bk-text">([\s\S]*?)<\/div>/.exec(a[2]);
      if (!body) continue;
      for (const p of body[1].matchAll(/<(p|h2)\b[^>]*>([\s\S]*?)<\/\1>/g)) {
        const text = plain(p[2]);
        if (text) blocks.push({ text, heading: p[1] === 'h2', url: `${base}s${s}.html`, page: a[1] });
      }
    }
  }

  const out = new Map();
  let current = null, last = 0;
  for (const b of blocks) {
    if (b.heading) { current = null; if (last === 1173) break; continue; }
    const marker = /^(\d+)\s*[-–]\s*(.*)$/.exec(b.text);
    const n = marker && Number(marker[1]);
    if (marker && n === last + 1 && marker[2].includes('...')) {
      const score = similarity(marker[2], n);
      if (score < 0.7) throw new Error(`Bayt ${n} does not match its quote (${score.toFixed(2)}): ${marker[2]}`);
      // A bayt quoted with no explanation of its own is explained together
      // with the next one.
      current = current && !current.text.length ? current : { text: [], url: b.url, page: b.page, group: [] };
      current.group.push(n);
      out.set(n, current);
      last = n;
      continue;
    }
    if (!current) continue;
    // The same bayt quoted again (part of it, dotted) to explain its rest.
    if (marker && n === last) {
      if (similarity(marker[2].replace(/\./g, ''), n) < 0.7) throw new Error(`Repeated ${n} unverified`);
      current.text.push(marker[2].replace(/^[.\s]+/, '… '));
      continue;
    }
    const prev = current.text.length - 1;
    if (prev >= 0 && continues(current.text[prev])) current.text[prev] += ' ' + b.text;
    else current.text.push(b.text);
  }

  const entries = [...out].filter(([, v]) => v.text.length)
    .map(([n, v]) => [n, v.text.join('\n\n'), v.url, v.page, v.group]);
  const covered = new Set(entries.map(e => e[0]));
  const missing = poems.shatibiyya.map(v => v[0]).filter(n => !covered.has(n));
  const result = {
    source: 'الوافي في شرح الشاطبية في القراءات السبع - عبد الفتاح القاضي (1403 هـ) الطبعة الرابعة 1412 هـ',
    url: base + 'index.html',
    shatibiyya: entries,
  };
  fs.writeFileSync(path.join(root, 'assets/data/poem_explanations_wafi.json'), JSON.stringify(result));
  const grouped = [...new Set(entries.filter(e => e[4].length > 1).map(e => e[4].join('+')))];
  console.log(`Explained: ${entries.length} entries covering ${covered.size} bayts; ` +
    `grouped: ${grouped.join(', ') || 'none'}; missing: ${missing.join(', ') || 'none'}`);
})();
