extends Node

func evaluate_hand(cards: Array) -> Dictionary:
	var ranks = []
	var suits = []
	for c in cards:
		ranks.append(c.rank)
		suits.append(c.suit)
		
	ranks.sort_custom(func(a, b): return a > b) 
	
	var rank_counts = {}
	for r in ranks:
		rank_counts[r] = rank_counts.get(r, 0) + 1
		
	var is_flush = false
	var suit_counts = {}
	for s in suits:
		suit_counts[s] = suit_counts.get(s, 0) + 1
		if suit_counts[s] >= 5:
			is_flush = true
			
	var is_straight = false
	var straight_high = 0
	var unique_ranks = rank_counts.keys()
	unique_ranks.sort_custom(func(a, b): return a > b)
	
	var consec = 1
	for i in range(unique_ranks.size() - 1):
		if unique_ranks[i] - 1 == unique_ranks[i+1]:
			consec += 1
			if consec >= 5:
				is_straight = true
				straight_high = unique_ranks[i - 3]
				break
		else:
			consec = 1
			
	# --- ĐẾM SỐ LƯỢNG ĐỂ IN CHI TIẾT ---
	var four_rank = -1
	var three_ranks = []
	var pair_ranks = []
	
	for r in rank_counts.keys():
		if rank_counts[r] == 4: four_rank = r
		elif rank_counts[r] == 3: three_ranks.append(r)
		elif rank_counts[r] == 2: pair_ranks.append(r)
		
	three_ranks.sort_custom(func(a, b): return a > b)
	pair_ranks.sort_custom(func(a, b): return a > b)

	# === PHÂN LOẠI XẾP HẠNG ===
	var type = "HIGH_CARD"
	var base_score = 0
	var detail = "" 
	
	if is_straight and is_flush:
		if straight_high == 14:
			type = "ROYAL_FLUSH"
			base_score = 90000
			detail = "[ 10-J-Q-K-A Đồng chất ]"
		else:
			type = "STRAIGHT_FLUSH"
			base_score = 80000
			detail = "[ Đỉnh " + get_rank_name(straight_high) + " Đồng chất ]"
	elif four_rank != -1:
		type = "FOUR_OF_A_KIND"
		base_score = 70000
		detail = "[ Tứ quý " + get_rank_name(four_rank) + " ]"
	elif (three_ranks.size() >= 1 and pair_ranks.size() >= 1) or three_ranks.size() >= 2:
		type = "FULL_HOUSE"
		base_score = 60000
		var fh_three = three_ranks[0]
		var fh_pair = pair_ranks[0] if pair_ranks.size() > 0 else three_ranks[1]
		detail = "[ Xám " + get_rank_name(fh_three) + ", Đôi " + get_rank_name(fh_pair) + " ]"
	elif is_flush:
		type = "FLUSH"
		base_score = 50000
		detail = "[ 5 lá Đồng chất ]"
	elif is_straight:
		type = "STRAIGHT"
		base_score = 40000
		var s_str = ""
		for i in range(5):
			s_str = get_rank_name(straight_high - i) + ("-" if i < 4 else "") + s_str
		detail = "[ Dây " + s_str + " ]"
	elif three_ranks.size() >= 1:
		type = "THREE_OF_A_KIND"
		base_score = 30000
		detail = "[ Xám cô " + get_rank_name(three_ranks[0]) + " ]"
	elif pair_ranks.size() >= 2:
		type = "TWO_PAIR"
		base_score = 20000
		detail = "[ Hai đôi: " + get_rank_name(pair_ranks[0]) + " và " + get_rank_name(pair_ranks[1]) + " ]"
	elif pair_ranks.size() == 1:
		type = "ONE_PAIR"
		base_score = 10000
		detail = "[ Đôi " + get_rank_name(pair_ranks[0]) + " ]"
	else:
		type = "HIGH_CARD"
		base_score = 0
		detail = "[ Lá cao nhất: " + get_rank_name(ranks[0]) + " ]"
		
	var final_score = base_score + ranks[0]
	
	# Trả về thêm trường detail
	return {"type": type, "score": final_score, "detail": detail}
# --- 4. CÁC HÀM HELPER BỔ TRỢ ---
func count_rank(hand: Array, target_rank: int) -> int:
	var count = 0
	for card in hand:
		if card.rank == target_rank:
			count += 1
	return count

func check_four_of_a_kind(hand: Array, target_rank: int) -> bool:
	return count_rank(hand, target_rank) == 4

func check_three_of_a_kind(hand: Array, target_rank: int) -> bool:
	return count_rank(hand, target_rank) == 3
func get_rank_name(rank: int) -> String:
	match rank:
		14: return "A"
		13: return "K"
		12: return "Q"
		11: return "J"
		_: return str(rank)
func is_suit_red(suit:String) -> bool:
	return suit ==  "HEARTS" or suit == "DIAMONDS"
func is_flush_red(hand: Array) ->bool :
	return is_suit_red(hand[0].suit)
func is_pair_same_color(pair_val: int , hand: Array) -> bool:
	var pair_cards = []
	for card in hand :
		if card.value == pair_val:
			pair_cards.append(card)
			if pair_cards.size() == 2 :
				break 
	if pair_cards.size() == 2:
		var color1 = is_suit_red(pair_cards[0].suit)
		var color2 = is_suit_red(pair_cards[1].suit)
		return color1 == color2
	
	return false 
# Hàm dùng chung để đếm lại số lượng các lá trong mảng 5 lá
func _get_hand_counts(hand: Array) -> Dictionary:
	var counts = {}
	for card in hand:
		var r = card.value
		if counts.has(r):
			counts[r] += 1
		else:
			counts[r] = 1
	return counts

# Lấy giá trị của cái Đôi (Dùng cho ONE_PAIR và FULL_HOUSE)
func get_pair_value(hand: Array) -> int:
	var counts = _get_hand_counts(hand)
	for r in counts.keys():
		if counts[r] == 2:
			return r # Tìm thấy thằng nào có 2 lá thì ném ra giá trị của nó
	return -1


func get_two_pairs_values(hand: Array) -> Array:
	var counts = _get_hand_counts(hand)
	var pairs = []
	for r in counts.keys():
		if counts[r] == 2:
			pairs.append(r)
	return pairs 

func get_pair_value_from_full_house(hand: Array) -> int:
	return get_pair_value(hand)
