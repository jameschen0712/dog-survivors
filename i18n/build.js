// Build a translated copy of index.html.
// usage: node build.js <src index.html> <lang> <out.html> [--pseudo]
const fs = require('fs');
const path = require('path');
const { extract } = require('./extract');

const LANGS = {
  'zh-TW': { file: 'index.html', name: '繁體中文', font: 'Noto Sans TC', cjk: true },
  'zh-CN': { file: 'zh-cn.html', name: '简体中文', font: 'Noto Sans SC', cjk: true },
  en: { file: 'en.html', name: 'English' },
  ja: { file: 'ja.html', name: '日本語', font: 'Noto Sans JP', cjk: true },
  ko: { file: 'ko.html', name: '한국어', font: 'Noto Sans KR', cjk: true },
  es: { file: 'es.html', name: 'Español' },
  fr: { file: 'fr.html', name: 'Français' },
  de: { file: 'de.html', name: 'Deutsch' },
  it: { file: 'it.html', name: 'Italiano' },
  pt: { file: 'pt.html', name: 'Português (BR)' },
  ru: { file: 'ru.html', name: 'Русский', font: 'Noto Sans' },
};
// full-width punctuation that survives in leftover code for non-CJK languages
const PUNCT = [['，', ', '], ['、', ', '], ['：', ': '], ['；', '; '], ['！', '! '], ['？', '? '], ['（', ' ('], ['）', ') '], ['「', '"'], ['」', '"'], ['『', '"'], ['』', '"'], ['。', '. '], ['　', ' '], ['～', '~'], ['……', '…']];

function loadDict(lang) {
  const f = path.join(__dirname, 'dict', lang + '.json');
  return fs.existsSync(f) ? JSON.parse(fs.readFileSync(f, 'utf8')) : {};
}

function jsStr(s) { return JSON.stringify(s).split(String.fromCharCode(0x2028)).join('\\u2028').split(String.fromCharCode(0x2029)).join('\\u2029'); }
function tplEsc(s) { return s.replace(/\\/g, '\\\\').replace(/`/g, '\\`').replace(/\$\{/g, '\\${'); }
function htmlEsc(s) { return s; } // translations keep their own markup

function build(html, lang, opt) {
  opt = opt || {};
  const L = LANGS[lang];
  const { targets } = extract(html);
  const dict = loadDict(lang), en = lang === 'en' || L.cjk ? {} : loadDict('en');
  const missing = new Set();
  const tr = key => {
    if (lang === 'zh-TW') return key;
    if (opt.pseudo) return key.replace(/[㐀-鿿]+/g, m => '«' + m.length + '»');
    if (Object.prototype.hasOwnProperty.call(dict, key)) return dict[key];
    missing.add(key);
    if (Object.prototype.hasOwnProperty.call(en, key)) return en[key];
    return key;
  };
  // outermost-first rewriting, nested targets handled inside template expressions
  const T = targets.filter(t => t.kind !== 'key').sort((a, b) => a.start - b.start || b.end - a.end);
  function rewrite(start, end) {
    let out = '', i = start;
    for (let k = 0; k < T.length; k++) {
      const t = T[k];
      if (t.start < i || t.end > end || t.start < start) continue;
      out += html.slice(i, t.start);
      out += render(t);
      i = t.end;
    }
    return out + html.slice(i, end);
  }
  function render(t) {
    const v = tr(t.key);
    if (t.kind === 's') return jsStr(v);
    if (t.kind === 'h') return htmlEsc(v);
    if (t.kind === 're') return v;
    if (t.kind === 't') {
      const parts = v.split(/\{(\d+)\}/);
      let s = '`';
      for (let j = 0; j < parts.length; j++) {
        if (j % 2 === 0) s += tplEsc(parts[j]);
        else { const e = t.exprs[+parts[j]]; s += '${' + (e ? rewrite(e[0], e[1]) : "''") + '}'; }
      }
      return s + '`';
    }
    return html.slice(t.start, t.end);
  }
  let out = rewrite(0, html.length);
  if (lang !== 'zh-TW') {
    out = out.replace(/<html lang="[^"]*"/, `<html lang="${lang}"`);
    if (L.font) out = out.split('Noto Sans TC').join(L.font).split('Noto+Sans+TC').join(L.font.replace(/ /g, '+'));
    if (!L.cjk) for (const [a, b] of PUNCT) out = out.replace(new RegExp(`(['"\`])${a}\\1`, 'g'), (m, q) => q + b + q);
    if (!L.cjk) { // leftover full-width punctuation glued around template expressions / static HTML (NEWS stays as-is)
      const ni = out.indexOf('const NEWS=['), nj = ni < 0 ? -1 : out.indexOf('];', ni);
      const fix = t => t.split('[・（(]').join('[・(]').replace(/（/g, ' (').replace(/）/g, ')').replace(/！/g, '!').replace(/：/g, ': ').replace(/／/g, ' / ').replace(/。/g, '.').replace(/＋/g, '+').replace(/～/g, '~').replace(/[「」]/g, '"').replace(/，/g, ', ').replace(/、/g, ', ');
      out = ni < 0 ? fix(out) : fix(out.slice(0, ni)) + out.slice(ni, nj) + fix(out.slice(nj));
    }
  }
  out = out.replace("LANG_ON=true,LANG='zh-TW'", `LANG_ON=true,LANG='${lang}'`).replace("var ON=1,ME='zh-TW'", `var ON=1,ME='${lang}'`);
  return { out, missing: [...missing] };
}

module.exports = { build, LANGS };

if (require.main === module) {
  const [src, lang, dst] = process.argv.slice(2);
  const html = fs.readFileSync(src, 'utf8');
  const { out, missing } = build(html, lang, { pseudo: process.argv.includes('--pseudo') });
  fs.writeFileSync(dst, out);
  console.log(lang, 'missing', missing.length);
}
