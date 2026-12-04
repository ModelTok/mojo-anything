template <typename T>
struct Pair {
    T first; T second;
    Pair(T a, T b) : first(a), second(b) {}
    T smaller() const { return second < first ? second : first; }
    Pair<T> swapped() const { return Pair<T>(second, first); }
};
