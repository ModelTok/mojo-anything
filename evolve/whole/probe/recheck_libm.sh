set -e
W=evolve/whole/.build
rm -rf /tmp/recheck && mkdir -p /tmp/recheck/ep
cp $W/fill/pilot60b/ep/__init__.mojo /tmp/recheck/ep/
cp $W/skeleton/pkg/ep/prelude.mojo $W/skeleton/pkg/ep/libm.mojo $W/skeleton/pkg/ep/tables.mojo /tmp/recheck/ep/
grep -c 'not ported' /tmp/recheck/ep/__init__.mojo
pixi run mojo package /tmp/recheck/ep -o /tmp/recheck/ep.mojoc 2>&1 | grep -c ' error: ' || true
echo exit ${PIPESTATUS[0]}
