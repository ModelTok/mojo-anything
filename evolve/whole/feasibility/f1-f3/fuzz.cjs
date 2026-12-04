// F3: load the C++ and Mojo wasm modules of one function and compare results bit for bit.
// Use: node fuzz.cjs <cpp.wasm> <mojo.wasm> <export> <nargs> <ret f64|bool> <n> [seed]
// libm (pow, exp) is imported from the host for both modules: the same Math.pow/Math.exp, so
// this compares the ports' arithmetic, not two libms.
const fs = require("fs");
const [cppPath, mojoPath, name, nargsS, ret, nS, seedS] = process.argv.slice(2);
const nargs = +nargsS, n = +nS;
const env = { pow: Math.pow, exp: Math.exp, fabs: Math.abs };
const load = (p) => {
  const m = new WebAssembly.Module(fs.readFileSync(p));
  const imports = {};
  for (const i of WebAssembly.Module.imports(m)) {
    if (i.kind === "memory") continue;
    if (!(i.name in env)) throw new Error(`${p} imports ${i.module}.${i.name}`);
    (imports[i.module] ??= {})[i.name] = env[i.name];
  }
  const inst = new WebAssembly.Instance(m, imports);
  const f = inst.exports[name];
  if (typeof f !== "function") throw new Error(`${p} has no export ${name}`);
  return f;
};
const fc = load(cppPath), fm = load(mojoPath);

// xorshift64* so runs repeat.
let s = BigInt(seedS ?? 1) || 1n;
const M = (1n << 64n) - 1n;
const next = () => { s ^= s >> 12n; s ^= (s << 25n) & M; s ^= s >> 27n; return (s * 2685821657736338717n) & M; };
const buf = new DataView(new ArrayBuffer(8));
const fromBits = (b) => { buf.setBigUint64(0, b); return buf.getFloat64(0); };
const bits = (x) => { buf.setFloat64(0, x); return buf.getBigUint64(0); };
const EDGE = [0, -0, 1, -1, 2, -2, 0.5, 9, 32, -32, 235, -235, 1e-10, -1e-10, 1e-5, 2.001, 1e10, -1e10,
  5e-324, -5e-324, 2.2250738585072014e-308, 1.7976931348623157e308, -1.7976931348623157e308,
  Infinity, -Infinity, NaN, 0.1, 0.3, 100, -100];
const rnd = () => {
  const r = Number(next() % 4n);
  if (r === 0) return EDGE[Number(next() % BigInt(EDGE.length))];
  if (r === 1) return fromBits(next()); // any bit pattern
  const u = Number(next() >> 11n) / 2 ** 53; // [0,1)
  return r === 2 ? (u - 0.5) * 2000 : (u - 0.5) * 2 * 10 ** Number(next() % 40n - 20n);
};
let mism = 0, nanOnly = 0, first = null;
const args = new Array(nargs);
for (let k = 0; k < n; k++) {
  for (let j = 0; j < nargs; j++) args[j] = rnd();
  const a = fc(...args), b = fm(...args);
  if (ret === "bool") { if ((a ? 1 : 0) !== (b ? 1 : 0)) { mism++; first ??= [args.slice(), a, b]; } continue; }
  if (bits(a) !== bits(b)) {
    if (Number.isNaN(a) && Number.isNaN(b)) { nanOnly++; continue; }
    mism++; first ??= [args.slice(), a, b];
  }
}
console.log(JSON.stringify({ name, n, mismatches: mism, nan_payload_only: nanOnly,
  first: first && first.map((v) => (Array.isArray(v) ? v.map(String) : String(v))) }));
