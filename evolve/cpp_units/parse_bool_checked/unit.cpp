int parse_bool_checked(std::string s){ if(s=="true") return 1; if(s=="false") return 0; throw std::runtime_error("not a bool"); }
