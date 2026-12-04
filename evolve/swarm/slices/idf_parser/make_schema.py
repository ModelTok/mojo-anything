"""Writes slices/idf_parser/schema.json: EnergyPlus's epJSON schema, restricted to the object types
the recording inputs use.

The schema is generated, not checked in: idd/schema/generate_epJSON_schema.py turns Energy+.idd.in
into Energy+.schema.epJSON. This runs it on a copy in .build/, so the EnergyPlus fork is not
written to, and keeps the "properties" of TYPES only (with the schema's other top-level keys).

Run in WSL: python3 evolve/swarm/slices/idf_parser/make_schema.py
"""
import json, os, shutil, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
SW = os.path.dirname(os.path.dirname(HERE))
EP = os.path.expanduser("~/github/EnergyPlus")
TYPES = ["Version", "SimulationControl", "Building", "Timestep", "GlobalGeometryRules", "ScheduleTypeLimits",
         "Schedule:Constant", "Schedule:Compact", "Material", "Construction", "Zone", "BuildingSurface:Detailed",
         "Output:Variable"]


def main():
    work = os.path.join(SW, ".build", "idf_schema")
    shutil.rmtree(work, ignore_errors=True)
    shutil.copytree(os.path.join(EP, "idd", "schema"), os.path.join(work, "schema"))
    idd = open(os.path.join(EP, "idd", "Energy+.idd.in")).read()
    # What CMake substitutes; the fork's version line.
    idd = idd.replace("${CMAKE_VERSION_MAJOR}", "25").replace("${CMAKE_VERSION_MINOR}", "2") \
        .replace("${CMAKE_VERSION_PATCH}", "0").replace("${CMAKE_VERSION_BUILD}", "a772faae4")
    open(os.path.join(work, "Energy+.idd"), "w").write(idd)
    r = subprocess.run([sys.executable, os.path.join(work, "schema", "generate_epJSON_schema.py"), work],
                       capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit(r.stdout + r.stderr)
    full = json.load(open(os.path.join(work, "Energy+.schema.epJSON")))
    missing = [t for t in TYPES if t not in full["properties"]]
    if missing:
        sys.exit(f"not in the schema: {missing}")
    out = {k: v for k, v in full.items() if k != "properties"}
    out["properties"] = {t: full["properties"][t] for t in TYPES}
    json.dump(out, open(os.path.join(HERE, "schema.json"), "w"), indent=1, sort_keys=True)
    print(f"schema.json: {len(TYPES)} of {len(full['properties'])} object types, "
          f"{os.path.getsize(os.path.join(HERE, 'schema.json'))} bytes")


if __name__ == "__main__":
    main()
