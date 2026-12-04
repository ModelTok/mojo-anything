int lookup_grows(const std::vector<std::string>& words, const std::vector<std::string>& queries){
    std::map<std::string,int> m;
    for (auto& w : words) m[w] += 1;
    int total = 0;
    for (auto& q : queries) total += m[q] * 100;
    return total + (int)m.size();
}
