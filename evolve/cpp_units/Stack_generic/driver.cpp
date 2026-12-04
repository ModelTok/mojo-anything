int main(){
    Stack<int> s; s.push(1); s.push(2); s.push(3);
    printf("%d\n", s.pop()); printf("%d\n", s.top()); printf("%d\n", s.size());
    Stack<std::string> t; t.push("x"); t.push("y");
    printf("%s\n", t.pop().c_str()); printf("%d\n", t.size());
    try { Stack<int> e; e.pop(); printf("no\n"); } catch (const std::exception&) { printf("raised\n"); }
    return 0;
}
