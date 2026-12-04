#include <functional>
function<int(int)> make_clamp(int lo, int hi){
    return [lo,hi](int x){ return x < lo ? lo : (x > hi ? hi : x); }; }
