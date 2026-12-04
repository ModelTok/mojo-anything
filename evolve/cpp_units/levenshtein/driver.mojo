from unit import levenshtein


def main():
    print(levenshtein("kitten", "sitting"))
    print(levenshtein("flaw", "lawn"))
    print(levenshtein("abc", "abc"))
    print(levenshtein("", "abc"))
    print(levenshtein("abc", ""))
    print(levenshtein("", ""))
    print(levenshtein("sunday", "saturday"))
    print(levenshtein("gumbo", "gambol"))
    print(levenshtein("book", "back"))
    print(levenshtein("a", "b"))
    print(levenshtein("héllo", "hello"))
