int merge_sum(const std::vector<std::string>& k1, const std::vector<int>& v1, const std::vector<std::string>& k2, const std::vector<int>& v2, const std::string& target){
    std::map<std::string,int> m;
    for (size_t i = 0; i < k1.size(); ++i) m[k1[i]] += v1[i];
    for (size_t i = 0; i < k2.size(); ++i) m[k2[i]] += v2[i];
    return m[target];
}
