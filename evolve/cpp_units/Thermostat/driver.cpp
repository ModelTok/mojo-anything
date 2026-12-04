int main(){
    Thermostat t(20.0);
    t.adjust(4.0);
    t.step();
    printf("%.10g\n", t.current);
    printf("%.10g\n", t.error());
    t.step();
    printf("%.10g\n", t.current);
    printf("%.10g\n", t.error());
    return 0;
}
