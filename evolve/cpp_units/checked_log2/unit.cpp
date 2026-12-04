double checked_log2(double x){ if(x<=0.0) throw std::runtime_error("non-positive"); return std::log2(x); }
