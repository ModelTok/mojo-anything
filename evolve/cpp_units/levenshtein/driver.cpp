int main(){
    printf("%d\n", levenshtein("kitten", "sitting"));
    printf("%d\n", levenshtein("flaw", "lawn"));
    printf("%d\n", levenshtein("abc", "abc"));
    printf("%d\n", levenshtein("", "abc"));
    printf("%d\n", levenshtein("abc", ""));
    printf("%d\n", levenshtein("", ""));
    printf("%d\n", levenshtein("sunday", "saturday"));
    printf("%d\n", levenshtein("gumbo", "gambol"));
    printf("%d\n", levenshtein("book", "back"));
    printf("%d\n", levenshtein("a", "b"));
    printf("%d\n", levenshtein("héllo", "hello"));
    return 0;
}
