@export
def ep_r(p_F: Float64) raises abi("Mojo") -> Float64:
    return (p_F - 32.0) * 5.0 / 9.0
