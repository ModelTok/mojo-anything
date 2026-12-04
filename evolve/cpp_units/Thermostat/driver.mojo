from unit import Thermostat


def main():
    var t = Thermostat(20.0)
    t.adjust(4.0)
    t.step()
    print(t.current)
    print(t.error())
    t.step()
    print(t.current)
    print(t.error())
