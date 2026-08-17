extends Node

var game_manager
# --- 1. HÀM TỔNG TÀI QUYẾT ĐỊNH ---
func evaluate_showdown():
	print("\n=== BẮT ĐẦU ĐỌ BÀI & TÌM NHÀ VÔ ĐỊCH ===")
	
	var winners = find_winner()
	
	if winners.size() == 1:
		var sole_winner_id = winners[0]
		print("\n=> NHÀ VÔ ĐỊCH ĐỘC TÔN LÀ NGƯỜI CHƠI [", sole_winner_id, "]")
		
		# Chỉ nổ Effect khi có ĐÚNG 1 VUA
		trigger_winner_effect(sole_winner_id)
		
		if is_pot_active(): 
			distribute_pot(winners)
			
	elif winners.size() > 1:
		print("\n=> HÒA (SPLIT POT)! Có ", winners.size(), " người chơi cùng hạng nhất: ", winners)
		print("- Luật POKER MAGIC: Hủy toàn bộ Effect do không có người thắng duy nhất.")
		
		if is_pot_active(): 
			distribute_pot(winners)
	else:
		print("Không có ai thắng (Lỗi hoặc tất cả đã Fold).")

# --- 2. XỬ LÝ HIỆU ỨNG CỦA NHÀ VÔ ĐỊCH ---
func trigger_winner_effect(winner_id: int):
	var winner = game_manager.players[winner_id - 1]
	var winning_hand_type = winner.hand_type
	var full_hand = winner.hand + game_manager.community_cards
	
	match winning_hand_type:
		"FOUR_OF_A_KIND":
			if check_four_of_a_kind(full_hand, 4):
				print("!!! KÍCH HOẠT TỨ TỬ 4444 !!!")
				print("- Hủy toàn bộ tiền trong Pot. Trừ 600 điểm toàn bàn!")
				game_manager.main_pot = 0
				for p in game_manager.players:
					p.points -= 600
					if p.id != winner_id:
						p.is_silenced_next_round = true
			elif check_four_of_a_kind(full_hand, 9):
				print("!!! KÍCH HOẠT TỨ QUÝ 9999 !!!")
				print("- Ván đấu kết thúc HÒA. Trả lại tiền cược, cộng 500đ cho mọi người.")
				for p in game_manager.players:
					p.points += 500
					if p.id == winner_id:
						p.points += 750
			else:
				print("Kích hoạt Tứ Quý! Lấy 500 điểm từ người chơi khác.")
				
		"THREE_OF_A_KIND":
			if check_three_of_a_kind(full_hand, 6):
				print("!!! 666 SATAN KÍCH HOẠT: Kéo điểm mọi người về 1000!")
				for p in game_manager.players:
					if not p.is_bankrupt:
						p.points = 1000
			elif check_three_of_a_kind(full_hand, 9):
				print("!!! 999 KÍCH HOẠT: Hồi sinh chủ nhân về 10000 điểm!")
				winner.points = 10000
			else:
				print("Kích hoạt Sám cô! Giảm 1/2 ván Cooldown cho 3 người.")
		# Các hạng bài khác sẽ được bổ sung logic dần...

# --- 3. THUẬT TOÁN ĐỌ BÀI & CHẤM ĐIỂM ---
func find_winner() -> Array:
	var best_score = -1
	var winners = []
	
	print("\n--- PHÂN TÍCH TAY BÀI ---")
	for p in game_manager.players:
		if p.is_folded or p.is_bankrupt:
			continue
			
		var full_hand = p.hand + game_manager.community_cards
		var eval_result = evaluate_hand(full_hand)
		
		p.hand_type = eval_result["type"] 
		var final_score = eval_result["score"]
		
		# Gán thêm biến detail
		var hand_detail = eval_result["detail"]
		# Sửa lại dòng in cho xịn xò
		print("- Người chơi [", p.id, "] cầm: ", p.hand_type, " ", hand_detail)	
		
		if final_score > best_score:
			best_score = final_score
			winners = [p.id]
		elif final_score == best_score:
			winners.append(p.id)
			
	return winners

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
func is_pot_active() -> bool:
	return game_manager.main_pot > 0

func distribute_pot(winners: Array):
	if winners.size() == 0 or game_manager.main_pot <= 0:
		return
		
	var split_amount = game_manager.main_pot / winners.size()
	print("=> CHIA TIỀN: Pot có ", game_manager.main_pot, " điểm. Mỗi người thắng nhận ", split_amount, " điểm.")
	
	for w_id in winners:
		var p = game_manager.players[w_id - 1]
		p.points += split_amount
		
	game_manager.main_pot = 0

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
