import assert from 'node:assert/strict';
import test from 'node:test';
import { readFileSync } from 'node:fs';
import * as clt from '../js-out/calcit.core.mjs';
import { store, updater, active_def_id } from '../js-out/app.updater.mjs';
import { Op, parse_prefs } from '../js-out/app.types.mjs';
import { parse_program, lookup_def, sample_ir } from '../js-out/app.program.mjs';
import { cache_key, on_file_change, load_text_$x_, load_remote_$x_, load_from_query_$x_, sync_url_target_$x_ } from '../js-out/app.loader.mjs';
import { comp_container, comp_welcome } from '../js-out/app.comp.container.mjs';
import { with_memo_frame } from '../js-out/respo.memo.mjs';
import { comp_nav_def } from '../js-out/app.comp.nav.mjs';
import { comp_type_meta, comp_call_relations } from '../js-out/app.comp.panel.mjs';
import { component_$q_, component_tree, render_node_value } from '../js-out/respo.util.detect.mjs';
import { make_string } from '../js-out/respo.render.html.mjs';
import { event__GT_edn } from '../js-out/respo.util.format.mjs';

const t = clt.init_tags(['click', 'event', 'children', 'node', 'some', 'none', 'error', 'program', 'prefs', 'stack', 'file-name', 'namespaces', 'defs', 'types', 'loading', 'focus', 'restore', 'attrs', 'inner-text', 'title']);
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

function findByText(node, text) {
  if (component_$q_(node)) return findByText(clt.option_$o_unwrap(component_tree(node)), text);
  const attrs = clt.get(node, t.attrs);
  if (clt._$n_enum_$o_nth(attrs, 0) === t.some) {
    for (const kv of toArray(clt.option_$o_unwrap(attrs))) {
      const k = clt.option_$o_unwrap(clt.get(kv, 0));
      const v = clt.option_$o_unwrap(clt.get(kv, 1));
      if (k === t['inner-text'] && v === text) return node;
    }
  }
  const children = clt.get(node, t.children);
  if (clt._$n_enum_$o_nth(children, 0) === t.some) {
    for (const pair of toArray(clt.option_$o_unwrap(children))) {
      const nodeVal = clt.get(pair, t.node);
      let rawChild = clt._$n_enum_$o_nth(nodeVal, 0) === t.some
        ? clt.option_$o_unwrap(nodeVal)
        : clt.option_$o_unwrap(clt.get(pair, 1));
      if (clt._$n_enum_$o_nth(rawChild, 0) === t.none) continue;
      if (clt._$n_enum_$o_nth(rawChild, 0) === t.some) rawChild = clt.option_$o_unwrap(rawChild);
      const child = render_node_value(rawChild);
      const found = findByText(child, text);
      if (found) return found;
    }
  }
  return null;
}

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

test('clicking traits, implementors, and nominal shape references navigates in the panel stack', () => {
  const navIr = `{} (:configs $ {} (:init-fn |app.main/Point)) (:meta $ {} (:calcit-version |0.70.1) (:package |app) (:schema-version 1)) (:sources $ {} (|app.main $ {} (:origin :project) (:ns-doc |) (:ns-code $ quote $ ns app.main) (:defs $ {} (|Coord $ {} (:doc |) (:hash |md5:c) (:head |defstruct) (:kind :lazy-value) (:layer :static-core) (:shape $ {} (:kind :struct) (:fields $ [] ({} (:name |v) (:type |Number)))) (:deps $ []) (:source $ quote $ defstruct Coord (:v Number)) (:types $ [])) (|Point $ {} (:doc |) (:hash |md5:p) (:head |defstruct) (:kind :lazy-value) (:layer :static-core) (:traits $ [] |calcit.core/Show |UnknownTrait) (:shape $ {} (:kind :struct) (:fields $ [] ({} (:name |coords) (:type "|List app.main/Coord")) ({} (:name |label) (:type |String)))) (:deps $ []) (:source $ quote $ defstruct Point (:coords (List app.main/Coord)) (:label String)) (:types $ [])) (|ShapeEnum $ {} (:doc |) (:hash |md5:e) (:head |defenum) (:kind :lazy-value) (:layer :static-core) (:shape $ {} (:kind :enum) (:variants $ [] ({} (:tag :at) (:payload $ [] |app.main/Point |Number)))) (:deps $ []) (:source $ quote $ defenum ShapeEnum (:at app.main/Point Number)) (:types $ [])) (|GeomUnion $ {} (:doc |) (:hash |md5:u) (:head |defunion) (:kind :lazy-value) (:layer :static-core) (:shape $ {} (:kind :union) (:members $ [] |app.main/Point |String)) (:deps $ []) (:source $ quote $ defunion GeomUnion app.main/Point String) (:types $ [])))) (|calcit.core $ {} (:origin :core) (:ns-doc |) (:ns-code $ quote $ ns calcit.core) (:defs $ {} (|Show $ {} (:doc |) (:hash |md5:s) (:head |deftrait) (:kind :lazy-value) (:layer :static-core) (:implementors $ [] |app.main/Point |List) (:shape $ {} (:kind :trait) (:methods $ [] ({} (:name |show) (:type "|Fn Self $ -> String")))) (:deps $ []) (:source $ quote $ deftrait Show (.show (Fn Self $ -> String))) (:types $ [])))))`;
  const run = collect(store);
  load_text_$x_(navIr, 'program-ir.cirru', run.d);
  const program = clt.option_$o_unwrap(field(run.get(), t.program));

  // 1. Clicking a trait link on Point opens calcit.core/Show; unresolved trait stays non-clickable.
  const pointMeta = comp_type_meta(program, clt.option_$o_unwrap(lookup_def(program, 'app.main/Point')), 1);
  const showNode = findByText(pointMeta, 'calcit.core/Show');
  assert.ok(showNode, 'expected calcit.core/Show trait node');
  const showClick = handler(showNode, t.click);
  assert.equal(typeof showClick, 'function');
  showClick(null, run.d);
  assert.deepEqual(toArray(field(field(run.get(), t.prefs), t.stack)), ['app.main/Point', 'calcit.core/Show']);

  const unknownTraitNode = findByText(pointMeta, 'UnknownTrait');
  assert.ok(unknownTraitNode);
  assert.equal(handler(unknownTraitNode, t.click), null);

  // 2. Clicking a nominal struct field type (`app.main/Coord` inside `List app.main/Coord`) opens app.main/Coord.
  const coordNode = findByText(pointMeta, 'app.main/Coord');
  assert.ok(coordNode, 'expected app.main/Coord shape link');
  handler(coordNode, t.click)(null, run.d);
  assert.deepEqual(toArray(field(field(run.get(), t.prefs), t.stack)), ['app.main/Point', 'app.main/Coord']);
  assert.equal(handler(findByText(pointMeta, 'List '), t.click), null);
  assert.equal(handler(findByText(pointMeta, 'String'), t.click), null);

  // 3. Clicking an implementor link on Show opens app.main/Point; builtin List is non-clickable.
  run.d(clt._PCT__$o__$o_(Op, t.focus, 'calcit.core/Show'));
  const showMeta = comp_type_meta(program, clt.option_$o_unwrap(lookup_def(program, 'calcit.core/Show')), 1);
  const implNode = findByText(showMeta, 'app.main/Point');
  assert.ok(implNode, 'expected app.main/Point implementor node');
  handler(implNode, t.click)(null, run.d);
  assert.deepEqual(toArray(field(field(run.get(), t.prefs), t.stack)), ['calcit.core/Show', 'app.main/Point']);
  assert.equal(handler(findByText(showMeta, 'List'), t.click), null);

  // 4. Clicking a nominal enum variant payload type opens app.main/Point.
  run.d(clt._PCT__$o__$o_(Op, t.focus, 'app.main/ShapeEnum'));
  const enumMeta = comp_type_meta(program, clt.option_$o_unwrap(lookup_def(program, 'app.main/ShapeEnum')), 1);
  const payloadPoint = findByText(enumMeta, 'app.main/Point');
  assert.ok(payloadPoint, 'expected app.main/Point enum payload link');
  handler(payloadPoint, t.click)(null, run.d);
  assert.deepEqual(toArray(field(field(run.get(), t.prefs), t.stack)), ['app.main/ShapeEnum', 'app.main/Point']);

  // 5. Clicking a nominal union member opens app.main/Point.
  run.d(clt._PCT__$o__$o_(Op, t.focus, 'app.main/GeomUnion'));
  const unionMeta = comp_type_meta(program, clt.option_$o_unwrap(lookup_def(program, 'app.main/GeomUnion')), 1);
  const unionPoint = findByText(unionMeta, 'app.main/Point');
  assert.ok(unionPoint, 'expected app.main/Point union member link');
  handler(unionPoint, t.click)(null, run.d);
  assert.deepEqual(toArray(field(field(run.get(), t.prefs), t.stack)), ['app.main/GeomUnion', 'app.main/Point']);
});

function findByTitle(node, title) {
  if (component_$q_(node)) return findByTitle(clt.option_$o_unwrap(component_tree(node)), title);
  const attrs = clt.get(node, t.attrs);
  if (clt._$n_enum_$o_nth(attrs, 0) === t.some) {
    for (const kv of toArray(clt.option_$o_unwrap(attrs))) {
      const k = clt.option_$o_unwrap(clt.get(kv, 0));
      const v = clt.option_$o_unwrap(clt.get(kv, 1));
      if (k === t.title && v === title) return node;
    }
  }
  const children = clt.get(node, t.children);
  if (clt._$n_enum_$o_nth(children, 0) === t.some) {
    for (const pair of toArray(clt.option_$o_unwrap(children))) {
      const nodeVal = clt.get(pair, t.node);
      let rawChild = clt._$n_enum_$o_nth(nodeVal, 0) === t.some
        ? clt.option_$o_unwrap(nodeVal)
        : clt.option_$o_unwrap(clt.get(pair, 1));
      if (clt._$n_enum_$o_nth(rawChild, 0) === t.none) continue;
      if (clt._$n_enum_$o_nth(rawChild, 0) === t.some) rawChild = clt.option_$o_unwrap(rawChild);
      const child = render_node_value(rawChild);
      const found = findByTitle(child, title);
      if (found) return found;
    }
  }
  return null;
}

test('Calls, Callers, and Referenced By sections render when present, navigate on click, and stay hidden for legacy IR', () => {
  const callGraphIr = `{} (:configs $ {} (:init-fn |app.main/worker)) (:meta $ {} (:calcit-version |0.71.1) (:package |app) (:schema-version 1)) (:sources $ {} (|app.main $ {} (:origin :project) (:ns-doc |) (:ns-code $ quote $ ns app.main) (:defs $ {} (|helper $ {} (:doc |) (:hash |md5:h) (:head |defn) (:kind :fn) (:deps $ []) (:callers $ [] |app.main/worker) (:referenced-by $ [] |app.main/worker) (:source $ quote $ defn helper (x) x) (:types $ [])) (|worker $ {} (:doc |) (:hash |md5:w) (:head |defn) (:kind :fn) (:deps $ [] |app.main/helper) (:calls $ [] |app.main/helper |missing.ns/ghost) (:callers $ [] |app.main/main!) (:referenced-by $ [] |app.main/main! |app.main/ref-only) (:source $ quote $ defn worker (x) (helper x)) (:types $ [])) (|main! $ {} (:doc |) (:hash |md5:m) (:head |defn) (:kind :fn) (:deps $ [] |app.main/worker) (:calls $ [] |app.main/worker) (:source $ quote $ defn main! () (worker 1)) (:types $ [])) (|ref-only $ {} (:doc |) (:hash |md5:r) (:head |def) (:kind :value) (:deps $ [] |app.main/worker) (:source $ quote $ def ref-only worker) (:types $ [])))))`;
  const run = collect(store);
  load_text_$x_(callGraphIr, 'program-ir.cirru', run.d);
  const program = clt.option_$o_unwrap(field(run.get(), t.program));

  // 1. Rendered panel shows Calls (2), Callers (1), and Referenced By (2).
  const html = with_memo_frame(() => make_string(comp_container(run.get())));
  assert.match(html, /Calls \(2\)/);
  assert.match(html, /Callers \(1\)/);
  assert.match(html, /Referenced By \(2\)/);

  // 2. Clicking Calls / Callers / Referenced By cards navigates in the panel stack; missing target is a no-op.
  const workerRel = comp_call_relations(program, clt.option_$o_unwrap(lookup_def(program, 'app.main/worker')), 1);
  const helperCard = findByTitle(workerRel, 'app.main/helper');
  assert.ok(helperCard, 'expected app.main/helper card in Calls');
  handler(helperCard, t.click)(null, run.d);
  assert.deepEqual(toArray(field(field(run.get(), t.prefs), t.stack)), ['app.main/worker', 'app.main/helper']);

  const callerCard = findByTitle(workerRel, 'app.main/main!');
  assert.ok(callerCard, 'expected app.main/main! card in Callers');
  handler(callerCard, t.click)(null, run.d);
  assert.deepEqual(toArray(field(field(run.get(), t.prefs), t.stack)), ['app.main/worker', 'app.main/main!']);

  const refOnlyCard = findByTitle(workerRel, 'app.main/ref-only');
  assert.ok(refOnlyCard, 'expected app.main/ref-only card in Referenced By');
  handler(refOnlyCard, t.click)(null, run.d);
  assert.deepEqual(toArray(field(field(run.get(), t.prefs), t.stack)), ['app.main/worker', 'app.main/ref-only']);

  const ghostCard = findByTitle(workerRel, 'missing.ns/ghost');
  assert.ok(ghostCard, 'expected missing.ns/ghost card in Calls');
  handler(ghostCard, t.click)(null, run.d);
  assert.deepEqual(toArray(field(field(run.get(), t.prefs), t.stack)), ['app.main/worker', 'app.main/ref-only']);

  // 3. Partial metadata renders only non-empty sections (main! has :calls only, no :callers / :referenced-by).
  const mainHtml = with_memo_frame(() => make_string(comp_call_relations(program, clt.option_$o_unwrap(lookup_def(program, 'app.main/main!')), 1)));
  assert.match(mainHtml, /Calls \(1\)/);
  assert.doesNotMatch(mainHtml, /Callers \(/);
  assert.doesNotMatch(mainHtml, /Referenced By \(/);

  // 4. Legacy IR without :calls/:callers/:referenced-by omits all three sections.
  const legacyRun = collect(store);
  load_text_$x_(sample_ir, 'program-ir.cirru', legacyRun.d);
  const legacyHtml = with_memo_frame(() => make_string(comp_container(legacyRun.get())));
  assert.doesNotMatch(legacyHtml, /Calls \(/);
  assert.doesNotMatch(legacyHtml, /Callers \(/);
  assert.doesNotMatch(legacyHtml, /Referenced By \(/);
});

test('URL query deep-linking opens requested ns/def with graceful fallback and syncs history.replaceState', async () => {
  const multiNsIr = `{} (:configs $ {} (:init-fn |app.main/main!)) (:meta $ {} (:calcit-version |0.78.0) (:package |app) (:schema-version 1)) (:sources $ {} (|app.main $ {} (:origin :project) (:ns-doc |) (:ns-code $ quote $ ns app.main) (:defs $ {} (|main! $ {} (:doc |) (:hash |h1) (:head |defn) (:kind :fn) (:deps $ []) (:source $ quote $ defn main! () 1) (:types $ [])))) (|app.schema $ {} (:origin :project) (:ns-doc |) (:ns-code $ quote $ ns app.schema) (:defs $ {} (|encode-op $ {} (:doc |) (:hash |h2) (:head |defn) (:kind :fn) (:deps $ []) (:source $ quote $ defn encode-op () 1) (:types $ [])) (|parse-server-op $ {} (:doc |) (:hash |h3) (:head |defn) (:kind :fn) (:deps $ []) (:source $ quote $ defn parse-server-op () 2) (:types $ [])))))`;
  const savedWindow = globalThis.window;
  const savedFetch = globalThis.fetch;
  try {
    globalThis.fetch = async () => ({ ok: true, status: 200, text: async () => multiNsIr });

    // 1. ?repo=...&ns=app.schema&def=parse-server-op opens the exact target definition.
    const replaced = [];
    const loc = { pathname: '/calcit-viewer/', search: '?repo=TopixIM/copyboard&ns=app.schema&def=parse-server-op', hash: '' };
    globalThis.window = {
      location: loc,
      history: {
        replaceState: (_state, _title, nextUrl) => {
          replaced.push(nextUrl);
          const qIdx = nextUrl.indexOf('?');
          loc.search = qIdx >= 0 ? nextUrl.slice(qIdx) : '';
        },
      },
    };
    const run = collect(store);
    assert.equal(load_from_query_$x_(run.d), true);
    await new Promise((resolve) => setTimeout(resolve, 20));
    assert.equal(field(run.get(), t['file-name']), 'TopixIM/copyboard');
    assert.deepEqual(toArray(field(field(run.get(), t.prefs), t.stack)), ['app.schema/parse-server-op']);

    // Switching definition syncs ?repo=...&ns=...&def=... via history.replaceState.
    run.d(clt._PCT__$o__$o_(Op, t.focus, 'app.main/main!'));
    sync_url_target_$x_(field(run.get(), t['file-name']), active_def_id(run.get()));
    assert.deepEqual(replaced, ['/calcit-viewer/?repo=TopixIM/copyboard&ns=app.main&def=main!']);
    // Calling sync again with the same target is a no-op.
    sync_url_target_$x_(field(run.get(), t['file-name']), active_def_id(run.get()));
    assert.equal(replaced.length, 1);

    // Local file name does not overwrite the remote URL query.
    sync_url_target_$x_('local-calcit.cirru', active_def_id(run.get()));
    assert.equal(replaced.length, 1);

    // 2. ?repo=...&ns=app.schema (without def) opens the first sorted definition in that namespace.
    loc.search = '?repo=TopixIM/copyboard&ns=app.schema';
    const nsOnlyRun = collect(store);
    assert.equal(load_from_query_$x_(nsOnlyRun.d), true);
    await new Promise((resolve) => setTimeout(resolve, 20));
    assert.deepEqual(toArray(field(field(nsOnlyRun.get(), t.prefs), t.stack)), ['app.schema/encode-op']);

    // 3. Unknown namespace gracefully falls back to default init-fn.
    loc.search = '?repo=TopixIM/copyboard&ns=missing.ns&def=unknown';
    const fallbackRun = collect(store);
    assert.equal(load_from_query_$x_(fallbackRun.d), true);
    await new Promise((resolve) => setTimeout(resolve, 20));
    assert.deepEqual(toArray(field(field(fallbackRun.get(), t.prefs), t.stack)), ['app.main/main!']);

    // 4. ?repo=...&path=fighters/calcit/calcit.cirru loads the relative subpath and preserves &path= on sync.
    const pathSeen = [];
    globalThis.fetch = async (url) => {
      pathSeen.push(url);
      return { ok: true, status: 200, text: async () => multiNsIr };
    };
    const pathReplaced = [];
    const pathLoc = {
      pathname: '/calcit-viewer/',
      search: '?repo=HerringtonDarkholme/leaderboards&path=fighters/calcit/calcit.cirru&ns=app.schema&def=parse-server-op',
      hash: '',
    };
    globalThis.window = {
      location: pathLoc,
      history: {
        replaceState: (_state, _title, nextUrl) => {
          pathReplaced.push(nextUrl);
          const qIdx = nextUrl.indexOf('?');
          pathLoc.search = qIdx >= 0 ? nextUrl.slice(qIdx) : '';
        },
      },
    };
    const pathRun = collect(store);
    assert.equal(load_from_query_$x_(pathRun.d), true);
    await new Promise((resolve) => setTimeout(resolve, 20));
    assert.deepEqual(pathSeen, [
      'https://raw.githubusercontent.com/HerringtonDarkholme/leaderboards/main/fighters/calcit/calcit.cirru',
    ]);
    assert.equal(field(pathRun.get(), t['file-name']), 'HerringtonDarkholme/leaderboards/fighters/calcit/calcit.cirru');
    assert.deepEqual(toArray(field(field(pathRun.get(), t.prefs), t.stack)), ['app.schema/parse-server-op']);

    pathRun.d(clt._PCT__$o__$o_(Op, t.focus, 'app.main/main!'));
    sync_url_target_$x_(field(pathRun.get(), t['file-name']), active_def_id(pathRun.get()));
    assert.deepEqual(pathReplaced, [
      '/calcit-viewer/?repo=HerringtonDarkholme/leaderboards&path=fighters/calcit/calcit.cirru&ns=app.main&def=main!',
    ]);
  } finally {
    if (savedWindow === undefined) delete globalThis.window;
    else globalThis.window = savedWindow;
    if (savedFetch === undefined) delete globalThis.fetch;
    else globalThis.fetch = savedFetch;
  }
});
