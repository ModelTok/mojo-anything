#include <functional>
void running_apply(function<int(int)> f, int x, int n){
    int cur = x; for(int i = 0; i < n; i++){ cur = f(cur); printf("%d\n", cur); } }
