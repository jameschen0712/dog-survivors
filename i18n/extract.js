// Find every piece of player-facing Chinese text in index.html.
// Output: targets (with exact source positions) so build.js can replace them per language.
const fs = require('fs');
const acorn = require('acorn');
const CJK = /[㐀-鿿]/;

function scriptBlocks(html) {
  const out = [];
  const re = /<script(\s[^>]*)?>([\s\S]*?)<\/script>/g;
  let m;
  while ((m = re.exec(html))) {
    if (m[1] && /\bsrc=/.test(m[1])) continue;
    const start = m.index + m[0].indexOf('>') + 1;
    out.push({ start, end: start + m[2].length, code: m[2] });
  }
  return out;
}

function walk(node, fn, parent) {
  if (!node || typeof node.type !== 'string') return;
  if (fn(node, parent) === false) return;
  for (const k in node) {
    if (k === 'loc' || k === 'start' || k === 'end') continue;
    const v = node[k];
    if (Array.isArray(v)) v.forEach(c => c && typeof c.type === 'string' && walk(c, fn, node));
    else if (v && typeof v.type === 'string') walk(v, fn, node);
  }
}

function extract(html) {
  const targets = [];
  const skips = []; // ranges we never translate (patch notes)
  for (const b of scriptBlocks(html)) {
    if (!CJK.test(b.code)) continue;
    const ast = acorn.parse(b.code, { ecmaVersion: 'latest', sourceType: 'script', allowAwaitOutsideFunction: true });
    walk(ast, (n, parent) => {
      if (n.type === 'VariableDeclarator' && n.id && n.id.name === 'NEWS') {
        skips.push([b.start + n.init.start, b.start + n.init.end]);
      }
      if (n.type === 'Literal' && typeof n.value === 'string' && CJK.test(n.value)) {
        if (parent && parent.type === 'Property' && parent.key === n && !parent.computed) {
          targets.push({ kind: 'key', start: b.start + n.start, end: b.start + n.end, key: n.value });
          return;
        }
        targets.push({ kind: 's', start: b.start + n.start, end: b.start + n.end, key: n.value });
      }
      if (n.type === 'TemplateLiteral' && n.quasis.some(q => CJK.test(q.value.cooked || ''))) {
        let key = '';
        n.quasis.forEach((q, i) => { key += q.value.cooked; if (i < n.expressions.length) key += '{' + i + '}'; });
        targets.push({
          kind: 't', start: b.start + n.start, end: b.start + n.end, key,
          exprs: n.expressions.map(e => [b.start + e.start, b.start + e.end]),
        });
      }
      if (n.type === 'Literal' && n.regex && CJK.test(n.regex.pattern)) {
        targets.push({ kind: 're', start: b.start + n.start, end: b.start + n.end, key: n.raw });
      }
    });
  }
  // static HTML outside scripts/styles: text nodes and a few attributes
  const masks = [];
  const reMask = /<(script|style)(\s[^>]*)?>[\s\S]*?<\/\1>/g;
  let m;
  while ((m = reMask.exec(html))) masks.push([m.index, m.index + m[0].length]);
  const inMask = i => masks.some(([a, b]) => i >= a && i < b);
  const reText = />([^<>]*[㐀-鿿][^<>]*)</g;
  while ((m = reText.exec(html))) {
    const s = m.index + 1;
    if (inMask(s)) continue;
    const raw = m[1];
    const lead = raw.match(/^\s*/)[0].length, trail = raw.match(/\s*$/)[0].length;
    targets.push({ kind: 'h', start: s + lead, end: s + raw.length - trail, key: raw.trim() });
  }
  const reAttr = /\s(title|placeholder|aria-label|content|alt|value)="([^"]*[㐀-鿿][^"]*)"/g;
  while ((m = reAttr.exec(html))) {
    if (inMask(m.index)) continue;
    const s = m.index + m[0].indexOf('"') + 1;
    targets.push({ kind: 'h', start: s, end: s + m[2].length, key: m[2] });
  }
  const inSkip = t => skips.some(([a, b]) => t.start >= a && t.end <= b);
  return { targets: targets.filter(t => !inSkip(t)), skips, newsTargets: targets.filter(inSkip).length };
}

module.exports = { extract, CJK };

if (require.main === module) {
  const html = fs.readFileSync(process.argv[2], 'utf8');
  const { targets, newsTargets } = extract(html);
  const by = {};
  for (const t of targets) by[t.kind] = (by[t.kind] || 0) + 1;
  // only outermost need translation keys, but nested template/strings inside expressions are translated too
  const uniq = new Map();
  for (const t of targets) if (t.kind !== 'key' && t.kind !== 're') uniq.set(t.key, (uniq.get(t.key) || 0) + 1);
  let chars = 0; for (const k of uniq.keys()) chars += (k.match(/[㐀-鿿]/g) || []).length;
  console.log(JSON.stringify({ by, unique: uniq.size, cjkChars: chars, newsTargets }));
  console.log('keys:', targets.filter(t => t.kind === 'key').map(t => t.key).slice(0, 40).join(' | '));
  console.log('regex:', targets.filter(t => t.kind === 're').map(t => t.key).join(' | '));
}
