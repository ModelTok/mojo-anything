template <typename T>
struct Stack {
    std::vector<T> items;
    void push(T x) { items.push_back(x); }
    T pop() { if (items.empty()) throw std::runtime_error("empty"); T x = items.back(); items.pop_back(); return x; }
    T top() const { if (items.empty()) throw std::runtime_error("empty"); return items.back(); }
    int size() const { return (int)items.size(); }
};
