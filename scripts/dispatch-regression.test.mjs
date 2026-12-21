import assert from 'node:assert/strict';
import test from 'node:test';
import { readFileSync } from 'node:fs';
import * as clt from '../js-out/calcit.core.mjs';
import { store, updater } from '../js-out/app.updater.mjs';
import { Op, parse_prefs } from '../js-out/app.types.mjs';
import { parse_program, lookup_def, sample_ir } from '../js-out/app.program.mjs';
import { cache_key, on_file_change, load_text_$x_, load_remote_$x_ } from '../js-out/app.loader.mjs';
import { comp_container, comp_welcome } from '../js-out/app.comp.container.mjs';
import { with_memo_frame } from '../js-out/respo.memo.mjs';
import { comp_nav_def } from '../js-out/app.comp.nav.mjs';
import { component_$q_, component_tree, render_node_value } from '../js-out/respo.util.detect.mjs';
import { make_string } from '../js-out/respo.render.html.mjs';
import { event__GT_edn } from '../js-out/respo.util.format.mjs';

const t = clt.init_tags(['click', 'event', 'children', 'node', 'some', 'none', 'error', 'program', 'prefs', 'stack', 'file-name', 'namespaces', 'defs', 'types', 'loading', 'focus', 'restore']);
const map = clt._$n__$M_;
const field = (v, k) => clt.option_$o_unwrap(clt.get(v, k));
const toArray = xs => { const out = []; for (let i = 0; i < clt.count(xs); i++) out.push(clt.option_$o_unwrap(clt.get(xs, i))); return out; };
const source = readFileSync(new URL('../calcit.cirru', import.meta.url), 'utf8');


function collect(initial) {
  const ops = [];
  let current = initial;
  const d = (...args) => {
    assert.equal(args.length, 1);
    ops.push(args[0]);
    current = updater(current, args[0]);
  };
  return { d, ops, get: () => current };
}
function handler(node, tag) {
  if (component_$q_(node)) return handler(clt.option_$o_unwrap(component_tree(node)), tag);
  const event = clt.get(node, t.event);
  if (clt._$n_enum_$o_nth(event, 0) === t.some) {
    const h = clt.get(clt.option_$o_unwrap(event), tag);
    if (clt._$n_enum_$o_nth(h, 0) === t.some) return clt.option_$o_unwrap(h);
  }
  return null;
}
function fileEvent(name) {
  const event = new Event('change');
  Object.defineProperty(event, 'target', { value: { files: { item: () => ({ name }) } } });
  return event__GT_edn(event);
}

test('loading the own Snapshot opens the entry and renders the panel stack', () => {
  const run = collect(store);
  load_text_$x_(source, 'calcit.cirru', run.d);
  assert.equal(run.ops.length, 1);
  assert.deepEqual(toArray(field(field(run.get(), t.prefs), t.stack)), ['app.main/main!']);
  const html = make_string(comp_container(run.get()));
  assert.match(html, /render-app!/);
  // The sidebar opens as a call tree from the default entry.
  assert.match(html, /style-side-row[^"]*" style="[^"]*" title="app\.main\/main!"/);
});

test('saved preferences restore the selected panel before the cached file loads', () => {
  const run = collect(store);
  load_text_$x_(source, 'calcit.cirru', run.d);
  run.d(clt._PCT__$o__$o_(Op, t.focus, 'app.main/render-app!'));
  const restored = parse_prefs(clt.format_cirru_edn(field(run.get(), t.prefs)));
  const resumed = collect(updater(store, clt._PCT__$o__$o_(Op, t.restore, restored)));
  load_text_$x_(source, 'calcit.cirru', resumed.d);
  assert.deepEqual(toArray(field(field(resumed.get(), t.prefs), t.stack)), ['app.main/render-app!']);
});

test('clicking a definition in the navigation opens it as the first panel', () => {
  const program = parse_program(sample_ir);
  const run = collect(store);
  const info = clt.option_$o_unwrap(lookup_def(program, 'app.main/double'));
  handler(comp_nav_def(info, false, false), t.click)(null, run.d);
  assert.deepEqual(toArray(field(field(run.get(), t.prefs), t.stack)), ['app.main/double']);
});

test('unreadable text dispatches one error without clobbering cached file', () => {
  const savedWindow = globalThis.window;
  const storage = new Map([[cache_key, 'saved.cirru\n{}']]);
  try {
    globalThis.window = {
      localStorage: {
        getItem: (k) => (storage.has(k) ? storage.get(k) : null),
        setItem: (k, v) => storage.set(k, String(v)),
        removeItem: (k) => storage.delete(k),
      },
    };
    const run = collect(store);
    load_text_$x_('not valid cirru edn (', 'broken.cirru', run.d);
    assert.equal(run.ops.length, 1);
    assert.equal(typeof clt.option_$o_unwrap(field(run.get(), t.error)), 'string');
    assert.equal(storage.get(cache_key), 'saved.cirru\n{}');
  } finally {
    if (savedWindow === undefined) delete globalThis.window;
    else globalThis.window = savedWindow;
  }
});

for (const mode of ['load', 'missing-result', 'error']) {
  test(`FileReader ${mode} marks loading, then dispatches one result`, () => {
    const saved = Object.getOwnPropertyDescriptor(globalThis, 'FileReader');
    const run = collect(store);
    try {
      globalThis.FileReader = class {
        constructor() {
          this.result = null;
          this.onload = null;
          this.onerror = null;
        }
        readAsText() {
          if (mode === 'error') return this.onerror(new Event('error'));
          this.result = mode === 'load' ? sample_ir : null;
          this.onload(new Event('load'));
        }
      };
      on_file_change(fileEvent('program-ir.cirru'), run.d);
      assert.equal(run.ops.length, 2);
      assert.equal(clt._$n_enum_$o_nth(run.ops[0], 0), t.loading);
      assert.equal(clt._$n_enum_$o_nth(field(run.get(), t.loading), 0), t.none);
      if (mode === 'load') {
        assert.equal(field(run.get(), t['file-name']), 'program-ir.cirru');
        assert.deepEqual(toArray(field(field(run.get(), t.prefs), t.stack)), ['app.main/main!']);
        const program = clt.option_$o_unwrap(field(run.get(), t.program));
        const mainNs = field(field(program, t.namespaces), 'app.main');
        assert.equal(clt.count(field(mainNs, t.defs)), 2);
        const double = clt.option_$o_unwrap(lookup_def(program, 'app.main/double'));
        const main = clt.option_$o_unwrap(lookup_def(program, 'app.main/main!'));
        assert.deepEqual(field(double, t.types), map('3', 'Number', '3.1', 'Dynamic'));
        assert.deepEqual(field(main, t.types), map('3', 'Number'));
      } else assert.match(clt.option_$o_unwrap(field(run.get(), t.error)), /Failed to read program-ir.cirru/);
    } finally {
      if (saved) Object.defineProperty(globalThis, 'FileReader', saved);
      else delete globalThis.FileReader;
    }
  });
}

test('file watch option follows browser capability', () => {
  const previous = globalThis.window;
  try {
    globalThis.window = {};
    assert.equal(with_memo_frame(() => make_string(comp_welcome(''))).includes('Watch a file'), false);
    globalThis.window = { showOpenFilePicker() {} };
    assert.equal(with_memo_frame(() => make_string(comp_welcome(''))).includes('Watch a file'), true);
    assert.equal(with_memo_frame(() => make_string(comp_welcome('calcit-lang/calcit-viewer'))).includes('Load URL'), true);
  } finally {
    if (previous === undefined) delete globalThis.window;
    else globalThis.window = previous;
  }
});

test('Snapshot mode shows mode banner and hint; IR mode shows IR badge without Snapshot banner', () => {
  const snapRun = collect(store);
  load_text_$x_(source, 'calcit.cirru', snapRun.d);
  const snapHtml = with_memo_frame(() => make_string(comp_container(snapRun.get())));
  assert.match(snapHtml, /Snapshot mode/);
  assert.match(snapHtml, /calcit calcit\.cirru ir --sources-only/);

  const irRun = collect(store);
  load_text_$x_(sample_ir, 'program-ir.cirru', irRun.d);
  const irHtml = with_memo_frame(() => make_string(comp_container(irRun.get())));
  assert.match(irHtml, /IR mode/);
  assert.doesNotMatch(irHtml, /Snapshot mode/);
});

test('remote GitHub loader falls back from main to master on 404', async () => {
  const savedFetch = globalThis.fetch;
  const seen = [];
  const run = collect(store);
  try {
    globalThis.fetch = async (url) => {
      seen.push(url);
      if (url.includes('/main/')) return { ok: false, status: 404, text: async () => '' };
      return { ok: true, status: 200, text: async () => sample_ir };
    };
    load_remote_$x_('calcit-lang/calcit-viewer', run.d);
    await new Promise((resolve) => setTimeout(resolve, 20));
    assert.deepEqual(seen, [
      'https://raw.githubusercontent.com/calcit-lang/calcit-viewer/main/calcit.cirru',
      'https://raw.githubusercontent.com/calcit-lang/calcit-viewer/master/calcit.cirru',
    ]);
    assert.equal(field(run.get(), t['file-name']), 'calcit-lang/calcit-viewer');
    assert.equal(clt._$n_enum_$o_nth(field(run.get(), t.program), 0), t.some);
  } finally {
    if (savedFetch === undefined) delete globalThis.fetch;
    else globalThis.fetch = savedFetch;
  }
});

test('typed-core metadata pills and traits/implementors/shape render in panel', () => {
  const typedIr = `{} (:configs $ {} (:init-fn |app.main/Point)) (:meta $ {} (:calcit-version |0.69.8) (:package |app) (:schema-version 1)) (:sources $ {} (|app.main $ {} (:origin :project) (:ns-doc |) (:ns-code $ quote $ ns app.main) (:defs $ {} (|Point $ {} (:doc "|2D point") (:hash |md5:1) (:head |defstruct) (:kind :struct) (:layer :static-core) (:features $ [] :io :state) (:traits $ [] |calcit.core/Show) (:implementors $ [] |app.main/Point) (:shape $ {} (:kind :struct) (:fields $ [] ([] :x |Number) ([] :y |Number))) (:deps $ []) (:source $ quote $ defstruct Point (:x Number) (:y Number)) (:types $ [])))))`;
  const run = collect(store);
  load_text_$x_(typedIr, 'program-ir.cirru', run.d);
  const html = with_memo_frame(() => make_string(comp_container(run.get())));
  assert.match(html, /static-core/);
  assert.match(html, /:io/);
  assert.match(html, /:state/);
  assert.match(html, /calcit\.core\/Show/);
  assert.match(html, /traits/);
  assert.match(html, /impls/);
  assert.match(html, /struct/);
  assert.match(html, /:x/);
  assert.match(html, /Number/);
});
