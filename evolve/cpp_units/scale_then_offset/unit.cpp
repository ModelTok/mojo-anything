#include <functional>
function<double(double)> scale_then_offset(double s, double o){
    return [s,o](double x){ return x * s + o; }; }
