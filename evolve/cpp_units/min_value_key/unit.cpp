int min_value_key(const std::vector<int>& keys, const std::vector<int>& vals){
    std::map<int,int> m;
    for (size_t i = 0; i < keys.size(); ++i) m[keys[i]] = vals[i];
    int best_key = keys[0];
    int best_val = m[keys[0]];
    for (size_t i = 0; i < keys.size(); ++i){
        if (m[keys[i]] < best_val){ best_val = m[keys[i]]; best_key = keys[i]; }
    }
    return best_key;
}
