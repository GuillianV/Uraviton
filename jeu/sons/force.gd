# How strong a hit is, from the speed lost against the wall: 0 for a graze, 1 for the strongest. The sound and the picture share it.
class_name ImpactForce

const GRAZE_MPS := 1.0  # under this, nothing is heard nor seen
const FULL_MPS := 15.0  # a wall that gives back half of 10 m/s takes 15 from it


static func measure(speed_mps: float) -> float:
	return clampf((speed_mps - GRAZE_MPS) / (FULL_MPS - GRAZE_MPS), 0.0, 1.0)
