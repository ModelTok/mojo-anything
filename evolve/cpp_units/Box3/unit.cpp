struct Box3 {
    double lx, ly, lz, ux, uy, uz;
    Box3(double lx_, double ly_, double lz_, double ux_, double uy_, double uz_)
        : lx(lx_), ly(ly_), lz(lz_), ux(ux_), uy(uy_), uz(uz_) {}
    double volume() const { return (ux-lx)*(uy-ly)*(uz-lz); }
    bool contains(double x, double y, double z) const {
        return x >= lx && x <= ux && y >= ly && y <= uy && z >= lz && z <= uz;
    }
};
