# Recording format for the whole-EnergyPlus oracle

Both sides follow this file: the C++ recorder (instrumented EnergyPlus build) writes it, the Mojo
replay (decoders generated from the same type model into the skeleton's types) reads it.

## Cases

`evolve/whole/.build/rec/cases/<F-id>.jsonl`, one JSON object per recorded call, ids from
`.build/skeleton_index.json` (`functions[F-id].usr` is the libclang USR of the C++ function).

    {"f": "F123", "run": "<idf name>", "seq": <global call counter>,
     "this_before": <value> | null, "this_after": <value> | null,       # methods only
     "args_before": [<value>...], "args_after": [<value>...],          # every parameter, deep
     "state_before": {"<Struct>::<field>": <value>, ...},              # module state fields touched
     "state_after":  {"<Struct>::<field>": <value>, ...},
     "ret": <value> | null, "raised": null | "<exception type>: <what()>"}

- `EnergyPlusData& state` parameters appear in args as null; state is in state_before/after.
  Unnamed parameters are `{"$opaque": "unnamed parameter"}`.
- `ret` is null for void functions; `{"$opaque": "result not captured"}` for the few non-void
  functions whose result the recorder cannot capture (bodies that print `__func__`).
- State keys are `<module data struct C++ name>::<field>`, e.g. `EnergyPlus::DataHeatBalance::HeatBalanceData::Zone`
  (the struct held by `EnergyPlusData::dataHeatBal`). The set recorded for F is the transitive
  closure of the state fields F and its callees touch (from the chunk index `state_fields` plus the
  call graph), restricted to fields of the module data structs held by EnergyPlusData, sorted.
  Pure memo caches are left out (a hit returns the same bits as recomputing):
  `PsychrometricCacheData::cached_Twb` and `cached_Psat`. The list is `EXCLUDE_KEYS` in
  `recorder/gen.py`.
- A call whose record would exceed 16 MB is replaced by
  `{"f": ..., "run": ..., "seq": ..., "too_big": <bytes>}`. `<bytes>` is a lower bound: the
  encoder stops walking once the limit is crossed.
- Values EnergyPlus never initialises (fresh heap arrays, locals declared without a value) are
  recorded as zero: the recording run zero-fills the heap and the build zero-initialises locals.

## Values

- double/float: a JSON number written with 17 significant digits (round-trips exactly), or
  `{"$num": "NaN"|"Infinity"|"-Infinity"|"-0"}`; NaN payloads `{"$num": "NaN", "bits": "0x..."}`.
- integers: JSON integers (64-bit range; unsigned above 2^63 as a string `{"$u64": "..."}`).
- bool: true/false. char: integer.
- enums: the underlying integer.
- std::string / string_view / const char* / std::filesystem::path / char[N] (up to the first NUL):
  JSON string when valid UTF-8, else `{"$bytes": [..]}`.
- record (struct/class, base-class fields first, as the skeleton flattens them):
  `{"<field>": <value>, ...}` with every field, C++ names. A field of an unnamed struct type
  (`struct { ... } Sol;`) is a nested object of its fields.
- Polymorphic object (behind a pointer, `unique_ptr`/`shared_ptr`, an owning container, `this`, a
  reference parameter or a result) whose dynamic type is a derived record: the derived record's
  fields (base fields first), with `"$type": "<derived C++ name>"` as the first key, e.g.
  `{"$type": "EnergyPlus::Sched::ScheduleConstant", "Name": ..., ...}`. No `$type` when the
  dynamic type is the static type.
- ObjexxFCL ArrayND<T>: `{"l": [l1, ...], "u": [u1, ...], "a": [<value>... column-major]}`;
  unallocated: `{"l": [], "u": [], "a": []}`. Array1D_bool same with booleans.
- std::vector<T>, EPVector<T>, std::array<T,N>, C arrays: JSON array.
- std::pair / std::tuple: JSON array of the members.
- std::map/unordered_map<K,V>: `[[<key>, <value>], ...]` in iteration order (std::map sorted).
- std::set: JSON array in iteration order.
- std::unique_ptr<T>, std::shared_ptr<T>, std::optional<T>, ObjexxFCL::Optional<T>: null or the
  pointee's value.
- raw pointer T*: `{"$ptr": null}`, or `{"$ptr": "<Struct>::<field>[<i>]"}` when it points to an
  object held by a state container (`std::vector`, `EPVector` or `Array1D` of `T`, `T*`,
  `unique_ptr<T>`); `<i>` is the 0-based position in that container's JSON array (so
  `CurveManagerData::curves[0]` is ObjexxFCL index 1). The owning container, or the one of the
  type's own module, is tried first. Else `{"$ptr": "opaque"}` (not compared).
- Owning pointer containers: a state container whose raw-pointer elements own their objects (the
  first container tried for that type, e.g. `ScheduleManagerData::schedules`,
  `CurveManagerData::curves`, `OutputProcessorData::outVars`) is written with the objects
  themselves (null for a null element), not with `$ptr` to its own elements.
- std::function, std::variant, std::weak_ptr, nlohmann::json, function pointers, third-party
  records and opaque handles (sqlite3*, etc.), class-template records (`BlindTraAbsRef<N>`),
  records declared in a .cc file: `{"$opaque": "<type>"}`.
