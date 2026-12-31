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
const filled = x => typeof x === 'string' && x.trim() !== '';
// Format checks only: they cannot tell whether an identifier belongs to the right paper.
const PMC = /^PMC[1-9]\d{5,7}$/, DOI = /^10\.\d{4,9}\/[-._;()\/:A-Za-z0-9]*[A-Za-z0-9)]$/;
function goodUrl(u) {
  // Printable ASCII only; the URL parser alone accepts spaces, a single slash and other slips.
  if (typeof u !== 'string' || !/^https:\/\/[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}(:\d+)?([/?#][!-~]*)?$/.test(u) || /["<>\\]|%(?![0-9A-Fa-f]{2})/.test(u)) return false;
  try { return new URL(u).protocol === 'https:'; } catch { return false; }
}
function checkPaper(id, p) {
  if (!p) return errors.push(`${id}: paper missing`);
  for (const k of ['pmc', 'doi', 'cite', 'title']) if (!filled(p[k])) errors.push(`${id}: paper.${k} missing`);
  if (!filled(p.note?.zh) || !filled(p.note?.en)) errors.push(`${id}: paper.note missing`);
  if (filled(p.pmc) && !PMC.test(p.pmc)) errors.push(`${id}: bad PMC id`);
  if (filled(p.doi) && !DOI.test(p.doi)) errors.push(`${id}: bad DOI`);
  if (!Array.isArray(p.highlights) || !p.highlights.length) return errors.push(`${id}: paper.highlights missing`);
  p.highlights.forEach((h, i) => {
    if (!['design', 'method', 'result'].includes(h.kind)) errors.push(`${id}: highlight ${i + 1}: unknown kind`);
    if (!Array.isArray(h.words) || h.words.length < 1 || h.words.length > 2 || !h.words.every(filled)) errors.push(`${id}: highlight ${i + 1}: words must be 1 or 2 texts`);
  });
  if (!p.highlights.some(h => h.kind === 'method')) errors.push(`${id}: highlight missing`);
}
// Optional link under the code example: a CTTIR tutorial, or the software's own documentation.
function checkTutorial(id, x) {
  if (x === undefined) return;
  if (!x || Object.keys(x).sort().join() !== 'source,title,url') return errors.push(`${id}: tutorial must have exactly source, title and url`);
  if (!['cttir', 'docs'].includes(x.source)) errors.push(`${id}: tutorial: unknown source`);
  if (!filled(x.title)) errors.push(`${id}: tutorial.title missing`);
  if (!goodUrl(x.url)) return errors.push(`${id}: tutorial: bad link (https, parsable, no spaces)`);
  if (x.source === 'cttir' && new URL(x.url).host !== 'cttir.github.io') errors.push(`${id}: tutorial: a CTTIR link must be on cttir.github.io`);
}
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
  // A note replaces the plain confirmation, so it only makes sense for a data structure that fits.
  for (const a in m.notes || {}) {
    if (!m.fits.includes(a)) errors.push(`${id}: note for ${a}, which is not in fits`);
    if (!filled(m.notes[a]?.zh) || !filled(m.notes[a]?.en)) errors.push(`${id}: note for ${a} missing`);
  }
  checkPaper(id, m.paper);
  checkTutorial(id, m.tutorial);
}
for (const [r, x] of Object.entries(REF)) {
  if (!Object.values(M).some(m => m.refs.includes(r))) errors.push(`refs.${r}: not used`);
  if (!filled(x.title)) errors.push(`refs.${r}: title missing`);
  if (!goodUrl(x.url)) errors.push(`refs.${r}: bad link (https, parsable, no spaces)`);
}
console.log(`${Object.keys(M).length} methods, ${seen.length} reached, ${errors.length} problems`);
errors.forEach(e => console.log(' -', e)); process.exit(errors.length ? 1 : 0);
