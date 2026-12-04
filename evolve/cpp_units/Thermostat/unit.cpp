struct Thermostat {
    double setpoint;
    double current;
    Thermostat(double sp) : setpoint(sp), current(sp) {}
    void adjust(double delta) {
        setpoint = setpoint + delta;
    }
    void step() {
        current = current + (setpoint - current) * 0.5;
    }
    double error() const {
        double e = setpoint - current;
        if (e < 0) e = -e;
        return e;
    }
};
