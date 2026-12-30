// Structure and language checks. Run: node tests/check_content.js
const fs = require('fs'), path = require('path');
const read = f => JSON.parse(fs.readFileSync(path.join(__dirname, '../data', f + '.json'), 'utf8'));
const M = read('methods'), TREE = read('tree'), REF = read('refs'), UI = read('ui');
const errors = [], cjk = /[\u4e00-\u9fff]/;
(function bilingual(x, at) {
  if (Array.isArray(x)) return x.forEach((y, i) => bilingual(y, `${at}[${i}]`));
  if (!x || typeof x !== 'object') return;
  if ('zh' in x || 'en' in x) {
    if (!x.zh || !x.en) errors.push(`${at}: translation missing`);
    else if (cjk.test(JSON.stringify(x.en))) errors.push(`${at}: Chinese in the English text`);
    else if (Array.isArray(x.zh) && x.zh.length !== x.en.length) errors.push(`${at}: lists differ in length`);
    return;
  }
  for (const k in x) bilingual(x[k], `${at}.${k}`);
})({ M, TREE, UI }, '');
const seen = [];
for (const [area, a] of Object.entries(TREE)) (function walk(n) {
  if (typeof n !== 'string') return n.options.forEach(o => walk(o.go));
  if (!M[n]) return errors.push(`tree: unknown method ${n}`);
  // A method may be linked from other areas; it needs exactly one path in its own.
  if (M[n].area === area) seen.push(n);
})(a.start);
const answers = ['independent', 'repeated', 'nested', 'single'];
for (const [id, m] of Object.entries(M)) {
  if (seen.filter(x => x === id).length !== 1) errors.push(`${id}: must have exactly one path in its own area`);
  for (const k of ['situation', 'method', 'n', 'avoid']) if (!m[k]?.zh) errors.push(`${id}: ${k} missing`);
  for (const r of m.refs) if (!REF[r]) errors.push(`${id}: unknown reference ${r}`);
  if (cjk.test(m.code.join('\n').replace(/\{\{[\s\S]*?\|\|([\s\S]*?)\}\}/g, '$1'))) errors.push(`${id}: untranslated comment`);
  for (const a of answers) if (!m.fits.includes(a) && !UI.unit.warn[a === 'single' ? 'single>*' : `${a}>${m.unit}`]) errors.push(`${id}: no warning text for ${a}`);
  const p = m.paper;
  if (!/^PMC\d+$/.test(p.pmc) || !/^10\./.test(p.doi)) errors.push(`${id}: bad paper id`);
  if (!p.highlights.some(h => h.kind === 'method') || p.highlights.some(h => !h.words.every(Boolean))) errors.push(`${id}: highlight missing`);
}
console.log(`${Object.keys(M).length} methods, ${seen.length} reached, ${errors.length} problems`);
errors.forEach(e => console.log(' -', e)); process.exit(errors.length ? 1 : 0);
