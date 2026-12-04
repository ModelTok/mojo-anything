from unit import identity_build


def main():
    var m = identity_build(3)
    for i in range(len(m)):
        for j in range(len(m[i])):
            print(m[i][j])
