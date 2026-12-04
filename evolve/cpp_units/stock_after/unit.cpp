int stock_after(const std::vector<std::string>& items, const std::vector<int>& counts, const std::vector<std::string>& ask){
    std::map<std::string,int> stock;
    for (size_t i = 0; i < items.size(); ++i) stock[items[i]] = counts[i];
    int missing = 0;
    for (auto& a : ask) { if (stock[a] == 0) missing++; else stock[a] -= 1; }
    return missing * 1000 + (int)stock.size();
}
