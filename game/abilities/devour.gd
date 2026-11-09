class_name DevourAbility
extends Ability
## 잡귀 능력(불가사리): 물던 수호물을 부숴 먹을 때마다 step만큼 커진다(체력·공격·크기, max_factor까지). 오래 물게 두면 점점 세짐.


static func required_params() -> PackedStringArray:
	return PackedStringArray(["step", "max_factor"])


func on_ate_guardian(sim: BattleSim, spirit) -> void:
	sim.grow_spirit(spirit, minf(spirit.size_factor + float(params["step"]), float(params["max_factor"])))
