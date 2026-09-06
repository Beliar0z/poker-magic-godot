# spell.gd
class_name Spell 
extends Resource # Dùng Resource để sau này dễ tạo ra các lá phép khác nhau

var spell_name: String
var max_cooldown: int
var current_cooldown: int = 0
var has_instant_cooldown_buff: bool = false # Cái buff của Straight Flush Đen nãy mình bàn

func cast_spell():
	if current_cooldown == 0:
		print("Đã cast phép: ", spell_name)
		# Nếu có buff free CD thì xài luôn, không thì dính CD
		if has_instant_cooldown_buff:
			print("Được free hồi chiêu!")
			has_instant_cooldown_buff = false
		else:
			current_cooldown = max_cooldown
	else:
		print("Đang hồi chiêu, cút!")

func tick_cooldown():
	if current_cooldown > 0:
		current_cooldown -= 1
		
func apply_cooldown_reduction(n: float):
	var x = current_cooldown
	
	# 1. Điều kiện cắn trộm: Đang 2 round thì về 0 luôn
	if x == 2:
		current_cooldown = 0
		print(">>> Cooldown đang là 2 -> Giảm thẳng về 0 luôn!")
		return
		
	# 2. Công thức gốc: x - x*n
	var exact_val = x - (x * n)
	
	# 3. Tách phần thập phân ra để check luật làm tròn
	var decimal_part = exact_val - floor(exact_val)
	
	if decimal_part > 0.5:
		current_cooldown = int(ceil(exact_val)) # > 0.5 làm tròn lên
	else:
		current_cooldown = int(floor(exact_val)) # <= 0.5 làm tròn xuống
		
	# Chặn đáy đề phòng âm round (dù công thức x - x*n khó âm nhưng cứ rào lại cho chắc)
	current_cooldown = max(0, current_cooldown)
	
	print(">>> Đã giảm Cooldown! Từ ", x, " xuống còn: ", current_cooldown)
