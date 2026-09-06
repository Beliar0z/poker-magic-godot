class_name Player
extends Node # Thường Player sẽ là Node để ông nhét vào Scene dễ quản lý

# --- 1. THÔNG TIN CƠ BẢN ---
var id: int
var player_name: String
var points: int = 10000 # Mỗi trận đấu người chs sẽ đc cấp cho 10000 điểm[cite: 1]
var is_bankrupt: bool = false
var is_folded: bool = false

# --- 2. HỆ THỐNG PHÉP THUẬT ---
var spells: Array[Spell] = [] # Mảng này chứa tối đa 2 phép[cite: 1]

# --- 3. CÁC CỜ TRẠNG THÁI (Đợi Effect kích hoạt) ---
# (Phải có mấy biến này thì GameManager mới có chỗ mà lưu hiệu ứng)
var shield_count: int = 0                  # Để nhận khiên từ Tứ quý 6666[cite: 1]
var is_spell_banned_next_round: bool = false # Để nhận án phạt từ Tứ quý 4444[cite: 1]
var free_ante_next_round: bool = false       # Nhận free tiền sàn từ One Pair Át[cite: 1]
var free_ante_fold_charges: int = 0          # Số lần fold không mất phí sàn từ Straight Flush Đỏ[cite: 1]
var free_spell_casts: int = 0                # Số lần xài phép free từ Straight Flush Đen[cite: 1]

# --- 4. CÁC HÀM XỬ LÝ ---

# Hàm chạy tự động khi ông tạo 1 Player mới
func _init(p_id: int, p_name: String):
	id = p_id
	player_name = p_name
	points = 10000 # Set đúng 10000 điểm khởi đầu[cite: 1]

func add_spell(new_spell: Spell):
	if spells.size() < 2: 
		spells.append(new_spell)
		print(player_name, " đã trang bị phép: ", new_spell.spell_name)

# Viết sẵn hàm nhận khiên cho Tứ quý 6666 gọi
func add_shield(amount: int):
	shield_count += amount
	print(player_name, " được buff ", amount, " khiên!")
