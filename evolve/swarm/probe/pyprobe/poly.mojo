# Probe: how Mojo 1.2 can express C++ runtime polymorphism (a base class with virtual methods and
# a vector<unique_ptr<Base>> of derived objects), and a pointer into shared state.
from std.utils import Variant


trait PlantComponent:
    def simulate(mut self, load: Float64) -> Float64:
        ...


@fieldwise_init
struct Boiler(Copyable, Movable, PlantComponent):
    var eff: Float64

    def simulate(mut self, load: Float64) -> Float64:
        return load / self.eff


@fieldwise_init
struct Chiller(Copyable, Movable, PlantComponent):
    var cop: Float64

    def simulate(mut self, load: Float64) -> Float64:
        return load / self.cop


comptime AnyComp = Variant[Boiler, Chiller]


def simulate_any(mut c: AnyComp, load: Float64) -> Float64:
    if c.isa[Boiler]():
        return c[Boiler].simulate(load)
    return c[Chiller].simulate(load)


def main():
    var comps = List[AnyComp]()
    comps.append(AnyComp(Boiler(0.8)))
    comps.append(AnyComp(Chiller(3.0)))
    var total = 0.0
    for i in range(len(comps)):
        total += simulate_any(comps[i], 12.0)
    print(total)
    # a raw pointer into a list element, as C++ code holds `Zone *z = &state.dataHeatBal->Zone(i)`
    var xs: List[Float64] = [1.0, 2.0, 3.0]
    var p = UnsafePointer(to=xs[1])
    p[] = 20.0
    print(xs[1])
