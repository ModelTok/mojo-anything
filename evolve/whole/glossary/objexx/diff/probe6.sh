#!/usr/bin/env bash
# Try closure parameter spellings.
cd "$(dirname "$0")"
try() {
cat > p6.mojo <<EOF
def apply[$1]():
    var v = 3
    F(v)
    print("applied", v)


def main():
    var k = 10

    $2
    def g(mut v: Int):
        v += k

    apply[g]()
    k = 20
    apply[g]()
EOF
echo "== $1 | $2"
../mojo.sh run p6.mojo 2>&1 | grep -v warning | head -4
}
try 'F: def(mut Int) capturing -> None' '@__parameter'
try 'F: def(mut Int) capturing[_] -> None' '@__parameter'
try 'F: def(mut Int) -> None' '@__parameter'
