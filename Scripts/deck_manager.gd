extends Node

# Định nghĩa các Chất (Suit) của lá bài
enum Suit { HEARTS, DIAMONDS, CLUBS, SPADES } # Cơ, Rô, Chuồn, Bích
const SUIT_NAME = ["HEART","DIAMONDS","CLUBS","SPADES"]
const RANK_NAMES = {11: "J", 12: "Q", 13: "K", 14: "A"}
var deck: Array = []

# Chạy ngay khi game vừa bật lên
func _ready():
	create_deck()
	shuffle_deck()

# Hàm 1: Khởi tạo bộ bài 52 lá
func create_deck():
	deck.clear()
	# Vòng lặp duyệt qua 4 chất
	for suit in Suit.values():
		# Vòng lặp duyệt qua 13 lá (từ 2 đến 14 - Át)
		for rank in range(2, 15):
			var card = {
				"suit": suit,
				"rank": rank
			}
			deck.append(card)
	print("Đã tạo thành công bộ bài: ", deck.size(), " lá.")

# Hàm 2: Thuật toán xáo bài Fisher-Yates
func shuffle_deck():
	randomize() # Reset hạt giống (seed) random để các ván không bị trùng lặp
	
	# Chạy vòng lặp ngược từ cuối mảng lên đầu
	for i in range(deck.size() - 1, 0, -1):
		var j = randi() % (i + 1)
		# Đổi chỗ 2 phần tử (Swap)
		var temp = deck[i]
		deck[i] = deck[j]
		deck[j] = temp
		
	print("Xáo bài xong! Đã sẵn sàng chia.")

# Hàm 3: Rút 1 lá bài từ nọc ra
func draw_card():
	if deck.size() > 0:
		# Rút lá cuối cùng của mảng (tương đương lá trên cùng nọc)
		return deck.pop_back() 
	else:
		print("Cảnh báo: Đã hết bài trong nọc!")
		return null
#Hàm dịch Data thành Text 
func get_card_string(card: Dictionary) -> String:
	var rank_str = str(card.rank)
	
	if RANK_NAMES.has(card.rank):
		rank_str = RANK_NAMES[card.rank]
		
	return rank_str + " " + SUIT_NAME[card.suit]
