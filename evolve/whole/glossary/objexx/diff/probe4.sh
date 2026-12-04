#!/usr/bin/env bash
# Try ref-return origin spellings for List-backed storage.
cd "$(dirname "$0")"
try() {
cat > p4.mojo <<EOF
struct L[T: Copyable & Defaultable & Deinitable](Copyable, Movable):
    var d: List[Self.T]
    var shift_: Int

    def __init__(out self):
        self.d = List[Self.T]()
        self.d.append(Self.T())
        self.d.append(Self.T())
        self.shift_ = 1

    def __getitem__(ref self, i: Int) -> ref[$1] Self.T:
        return $2


def main():
    var l = L[Float64]()
    l[1] = 3.0
    l[2] += 1.0
    print(l[1], l[2])
    l[1] = l[2]
    for ref e in l.d:
        e = 2.0
EOF
echo "== $1 | $2"
../mojo.sh run p4.mojo 2>&1 | grep -v warning | head -4
}
try 'self' 'self.d.unsafe_ptr()[unsafe_offset=i - self.shift_]'
try 'self.d' 'self.d.unsafe_ptr()[unsafe_offset=i - self.shift_]'
try 'self' 'self.d.unsafe_ptr().unsafe_origin_cast[origin_of(self)]()[unsafe_offset=i - self.shift_]'
try 'origin_of(self.d)' 'self.d[i - self.shift_]'
