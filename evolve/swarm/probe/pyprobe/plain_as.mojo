import sys


class Zone:
    def __init__(self, name, area):
        self.name = name
        self.area = area


def total(zones):
    return sum(z.area for z in zones)


zones = [Zone(f"z{i}", 10.0 * i) for i in range(1, 4)]
print(total(zones), sys.version_info[0])
