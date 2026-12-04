int lookup_default(const std::map<std::string,int>& m, const std::string& key, int dflt){
    std::map<std::string,int>::const_iterator it = m.find(key);
    if (it == m.end()) return dflt;
    return it->second;
}
