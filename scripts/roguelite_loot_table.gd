extends RefCounted
class_name EmberRogueliteLootTable

## Currency is the only randomized container reward quantity.
## The per-drop ceiling advances with campaign stage to constrain inflation.
const CURRENCY_CEILINGS := [100, 150, 200, 250]

static func currency_ceiling(stage_index: int) -> int:
    return int(CURRENCY_CEILINGS[clampi(stage_index, 0, CURRENCY_CEILINGS.size() - 1)])

static func roll_currency_amount(stage_index: int, rng: RandomNumberGenerator, source: String = "enemy") -> int:
    var ceiling := currency_ceiling(stage_index)
    match source:
        "boss":
            # Boss reward is deliberately fixed, not randomized.
            return 100
        "miniboss":
            # Zone 1 / Stage 1: 50-100. Later stages scale the same reward band.
            return rng.randi_range(maxi(1, int(ceil(float(ceiling) * 0.5))), ceiling)
        _:
            # Containers and all ordinary enemies share this exact currency band.
            return rng.randi_range(1, ceiling)
