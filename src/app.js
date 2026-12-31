// Content lives in data/*.json. This file only holds behaviour.
const { methods: M, tree: TREE, refs: REF, ui: UI } = DATA;
const $ = id => document.getElementById(id);
const el = (tag, props = {}, ...kids) => { const e = Object.assign(document.createElement(tag), props); e.append(...kids); return e; };
const btn = (text, onclick, className = 'btn') => el('button', { textContent: text, onclick, className });
const link = (href, text, className = '') => el('a', { href, textContent: text, className, target: '_blank', rel: 'noopener noreferrer' });

// unit: answer to "what is n"; area: research area; path: chosen option at each question.
// screen: '' (questions), 'help' (how to work out n) or 'exit' (nothing fits).
const FRESH = { view: 'tree', unit: null, area: null, path: [], screen: '', filter: 'clinical', q: '', pending: null };
let st = { ...FRESH }, lang = 'zh';
const t = x => x[lang];
const go = change => { Object.assign(st, change); render(); };

function walk() {
  let node = st.area && TREE[st.area].start;
  const labels = [];
  for (const i of st.path) {
    if (!node.options?.[i]) { st.path = []; return walk(); }
    labels.push(t(node.options[i].label)); node = node.options[i].go;
  }
  return { node, labels };
}
function find(id, node, path = []) {
  if (node === id) return path;
  if (typeof node === 'string') return null;
  for (let i = 0; i < node.options.length; i++) { const r = find(id, node.options[i].go, [...path, i]); if (r) return r; }
  return null;
}
const open = id => go({ view: 'tree', screen: '', area: M[id].area, path: find(id, TREE[M[id].area].start) });

// Compare the answer about n with what the method needs.
function checkUnit(id) {
  const m = M[id], u = UI.unit;
  if (!st.unit) return { kind: 'missing', text: t(u.missing) };
  if (m.fits.includes(st.unit) && m.notes?.[st.unit]) return { kind: 'note', title: t(u.noteTitle), text: t(m.notes[st.unit]) };
  if (m.fits.includes(st.unit)) return { kind: 'ok', text: t(u.ok) };
  return { kind: 'warn', title: t(u.warnTitle), text: t(st.unit === 'single' ? u.warn['single>*'] : u.warn[`${st.unit}>${m.unit}`]) };
}

// Text-fragment link: the browser scrolls to the words after :~:text= and highlights them.
const frag = x => encodeURIComponent(x).replace(/-/g, '%2D');
const paperUrl = (p, words) => `https://pmc.ncbi.nlm.nih.gov/articles/${p.pmc}/#:~:text=${words.map(frag).join(',')}`;
const HL = { design: 'hlDesign', method: 'hlMethod', result: 'hlResult' };
const hlButtons = p => el('div', { className: 'hls' }, ...p.highlights.map(h => link(paperUrl(p, h.words), t(UI[HL[h.kind]]) + (h.label || ''), 'hl')));
const cite = p => { const s = el('span', {}, link('https://doi.org/' + p.doi, p.cite)); if (p.status === 'replace') s.append(el('span', { className: 'tag', textContent: t(UI.toReplace) })); return s; };
const code = m => m.code.join('\n').replace(/\{\{([\s\S]*?)\|\|([\s\S]*?)\}\}/g, (_, zh, en) => lang === 'en' ? en : zh);

function copyBlock(text, wrap) {
  const b = btn(t(UI.copy), () => navigator.clipboard.writeText(text).then(() => b.textContent = t(UI.copied), () => b.textContent = t(UI.copyFail)), 'copy');
  return el('div', { className: 'codewrap' }, el('pre', { textContent: text, className: wrap ? 'wrap' : '' }), b);
}

function methodCard(id) {
  const m = M[id], p = m.paper, c = checkUnit(id), u = UI.unit;
  const check = el('div', { className: 'check ' + c.kind }, el('span', {}, ...(c.title ? [el('b', { textContent: c.title })] : []), c.text));
  if (c.kind === 'missing') check.append(btn(t(u.answer), () => go({ ...FRESH, pending: id })));
  if (c.kind === 'warn') check.append(btn(t(u.change), () => go({ unit: null, area: null, path: [], pending: id })));
  const card = el('article', { className: 'leaf' },
    el('h2', { textContent: t(m.method) }), el('p', { className: 'sc', textContent: t(m.situation) }),
    el('p', { className: 'nline' }, el('b', { textContent: t(UI.nLabel) }), t(m.n)), check,
    el('h3', { textContent: t(id === 'gwas' ? UI.command : UI.code) }), copyBlock(code(m)),
    ...(m.tutorial ? [el('div', { className: 'hls tut' }, link(m.tutorial.url, t(UI.tutorial[m.tutorial.source]) + m.tutorial.title, 'hl'))] : []),
    el('h3', { textContent: t(UI.tips) }), el('ul', {}, ...m.tips.map(x => el('li', { textContent: t(x) }))),
    el('div', { className: 'no' }, el('b', { textContent: t(UI.avoid) }), t(m.avoid)),
    el('div', { className: 'expaper' }, el('h3', { textContent: t(UI.paper) }),
      el('div', {}, cite(p), lang === 'en' ? '. ' : '。', el('span', { lang: 'en', textContent: p.title })),
      el('p', { textContent: t(p.note) }), hlButtons(p),
      el('p', { className: 'exhint' }, t(UI.hlHelp), el('code', { textContent: p.highlights.find(h => h.kind === 'method').words[0] }))));
  if (m.report) card.append(el('h3', { textContent: t(UI.report) }), copyBlock(t(m.report), true), el('p', { className: 'exhint', textContent: t(UI.reportHelp) }));
  if (m.refs.length) card.append(el('div', { className: 'refs' }, el('h3', { textContent: t(UI.refs) }), ...m.refs.map(r => el('div', {}, link(REF[r].url, REF[r].title)))));
  return card;
}

function options(list) {
  return el('div', { className: 'opts' }, ...list.map(o => {
    const b = el('button', { className: 'opt' + (o.quiet ? ' quiet' : ''), onclick: o.onclick }, el('strong', { textContent: o.label }));
    if (o.hint) b.append(el('span', { textContent: o.hint }));
    return b;
  }));
}
const exitOption = () => ({ label: t(UI.exit.option), hint: t(UI.exit.optionHint), quiet: true, onclick: () => go({ screen: 'exit' }) });
const question = (text, opts, explain) => [el('div', { className: 'q', textContent: text }), ...(explain ? [el('p', { className: 'explain', textContent: explain })] : []), options(opts)];

// After n is answered, return to the method the reader came from, if any.
function setUnit(unit) {
  const id = st.pending;
  Object.assign(st, { unit, screen: '', area: null, path: [], pending: null });
  if (id) open(id); else render();
}
function unitQuestion() {
  const u = UI.unit;
  return question(t(u.question), Object.entries(u.options).map(([k, o]) => ({ label: t(o.label), hint: t(o.hint), quiet: k === 'unsure', onclick: () => k === 'unsure' ? go({ screen: 'help' }) : setUnit(k) })), t(u.explain));
}
function unitHelp() {
  const u = UI.unit;
  return [el('div', { className: 'panel' }, el('h2', { textContent: t(u.helpTitle) }), el('ol', {}, ...u.helpSteps.map(x => el('li', { textContent: t(x) }))),
    el('h3', { textContent: t(u.helpExamplesTitle) }),
    ...u.helpExamples.map(([a, n, k]) => el('div', { className: 'ex' }, el('div', {}, el('b', { textContent: t(a) }), el('span', { textContent: t(n) })), btn(t(u.helpPick), () => setUnit(k)))),
    el('p', {}, link('https://arriveguidelines.org/arrive-guidelines/study-design/1b/explanation', t(u.helpRef))),
    el('div', { className: 'btns' }, btn(t(u.helpBack), () => go({ screen: '' })), btn(t(UI.exit.option), () => go({ screen: 'exit' }))))];
}
function singleStop() {
  const u = UI.unit;
  return [el('div', { className: 'panel' }, el('h2', { textContent: t(u.singleTitle) }), el('p', { textContent: t(u.singleText) }),
    el('div', { className: 'btns' }, btn(t(u.singleBulk), () => open('norep')), btn(t(u.singleCell), () => open('scnorep')), btn(t(u.singleGo), () => go({ ...FRESH }))))];
}
function exitPanel(labels) {
  const x = UI.exit;
  const list = t(x.list).map((s, i) => `${i + 1}. ` + s.replace('{unit}', st.unit ? t(UI.unit.options[st.unit].label) : '').replace('{path}', [st.area && t(TREE[st.area].name), ...labels].filter(Boolean).join(' › '))).join('\n');
  return [el('div', { className: 'panel' }, el('h2', { textContent: t(x.title) }), el('p', { textContent: t(x.text) }),
    el('h3', { textContent: t(x.uncoveredTitle) }), el('ul', {}, ...x.uncovered.map(s => el('li', { textContent: t(s) }))),
    el('p', {}, link('https://www.equator-network.org/', t(x.guidelines))),
    el('h3', { textContent: t(x.listTitle) }), copyBlock(list, true))];
}

function crumbs(labels) {
  const out = [];
  const add = (text, change) => { if (out.length) out.push(el('span', { textContent: '›' })); out.push(el('button', { textContent: text, title: t(UI.backHere), onclick: () => go({ screen: '', ...change }) })); };
  if (st.unit || st.area || st.screen) out.push(btn(t(UI.restart), () => go({ ...FRESH }), ''));
  if (st.unit) add(t(UI.unit.crumb) + t(UI.unit.options[st.unit].short), { unit: null, area: null, path: [] });
  if (st.area) add(t(TREE[st.area].name), { area: null, path: [] });
  labels.forEach((l, i) => add(l, { path: st.path.slice(0, i) }));
  return out;
}

function content(node, labels) {
  if (st.screen === 'help') return unitHelp();
  if (st.screen === 'exit') return exitPanel(labels);
  if (typeof node === 'string') return [methodCard(node)];
  if (!st.unit) return unitQuestion();
  if (!st.area && st.unit === 'single') return singleStop();
  if (!st.area) return question(t(UI.areaQuestion), [...Object.entries(TREE).map(([k, a]) => ({ label: t(a.name), onclick: () => go({ area: k, path: [] }) })), exitOption()]);
  return question(t(node.question), [...node.options.map((o, i) => ({ label: t(o.label), hint: o.hint && t(o.hint), onclick: () => go({ path: [...st.path, i] }) })), exitOption()]);
}

function render() {
  document.documentElement.lang = lang === 'en' ? 'en' : 'zh-CN';
  document.title = t(UI.title);
  document.querySelectorAll('[data-t]').forEach(e => e.textContent = t(UI[e.dataset.t]));
  $('lang').textContent = lang === 'en' ? '中文' : 'English'; $('lang').lang = lang === 'en' ? 'zh-CN' : 'en';
  for (const v of ['tree', 'table']) { $(v).hidden = st.view !== v; $('v-' + v).setAttribute('aria-pressed', st.view === v); }
  const { node, labels } = walk();
  $('crumbs').replaceChildren(...crumbs(labels));
  $('node').replaceChildren(...content(node, labels));
  $('areas').replaceChildren(...Object.entries(TREE).map(([k, a]) => { const b = btn(t(a.name), () => go({ filter: k }), ''); b.setAttribute('aria-pressed', k === st.filter); return b; }));
  $('search').placeholder = t(UI.searchHint); $('search').setAttribute('aria-label', t(UI.viewTable));
  $('foot').replaceChildren(...UI.footer.map(x => el('p', { textContent: t(x) })));
  rows();
  // The address keeps the language and the open method, so a method can be bookmarked.
  try { history.replaceState(null, '', '#' + lang + (st.view === 'tree' && !st.screen && typeof node === 'string' ? '/' + node : '')); } catch {}
}

function rows() {
  const q = st.q.trim().toLowerCase();
  // Search covers both languages, whichever one is shown.
  const text = m => [TREE[m.area].name, m.situation, m.method, m.n, m.avoid, ...m.tips, m.paper.note].flatMap(x => [x.zh, x.en]).concat(m.paper.cite, m.paper.title).join(' ').toLowerCase();
  const list = Object.entries(M).filter(([, m]) => q ? text(m).includes(q) : m.area === st.filter);
  $('rows').replaceChildren(...list.map(([id, m]) => el('tr', {},
    el('td', {}, (q ? t(TREE[m.area].name) + t(UI.colon) : '') + t(m.situation), el('div', { className: 'exn', textContent: t(UI.unit.tag) + t(m.n) })),
    el('td', {}, btn(t(m.method), () => { open(id); $('tree').scrollIntoView(); }, '')), el('td', { textContent: t(m.avoid) }),
    el('td', {}, cite(m.paper), el('div', { className: 'exn', textContent: t(m.paper.note) })), el('td', {}, hlButtons(m.paper)))));
  if (!list.length) $('rows').replaceChildren(el('tr', {}, el('td', { colSpan: 5, textContent: t(UI.noMatch) })));
}

for (const v of ['tree', 'table']) $('v-' + v).onclick = () => go({ view: v });
$('search').oninput = e => { st.q = e.target.value; rows(); };
$('lang').onclick = () => { lang = lang === 'en' ? 'zh' : 'en'; try { localStorage.setItem('lang', lang); } catch {} render(); };

// Language: the address first (#en, #zh/welch), then the last choice, then the browser's language.
function readHash() {
  const [l, id] = location.hash.slice(1).split('/');
  let saved = null; try { saved = localStorage.getItem('lang'); } catch {}
  lang = ['zh', 'en'].includes(l) ? l : ['zh', 'en'].includes(saved) ? saved : /^zh/i.test(navigator.language) ? 'zh' : 'en';
  return Object.hasOwn(M, id) ? id : null;
}
addEventListener('hashchange', () => { const id = readHash(); if (id) open(id); else render(); });

// The page is one file, so the offline version is the page itself. A saved copy does not need the link.
if (/^https?:$/.test(location.protocol)) $('offline').href = location.pathname; else $('offline').hidden = true;

const first = readHash();
if (first) open(first); else render();
