extends Node

const STARTING_POINTS = 10000
const ANTE_FEE = 200

enum GameState {
	INIT_ROUND,
	PRE_FLOP,
	THE_FLOP,
	THE_TURN,
	THE_RIVER,
	SHOWDOWN
}

var current_state: GameState = GameState.INIT_ROUND
var pots: Array = []
var players: Array = []
var community_cards: Array = []
var highest_bet: int = 0 
var min_raise : int =ANTE_FEE
var current_turn_index: int = 0
# Biến móc nối trực tiếp đến Node DeckManager để mượn hàm rút bài
@onready var deck_manager = $"../DeckManager"
@onready var hand_evaluator = $"../HandEvaluator"
@onready var UIManager = $"../UIManager"

func _ready():
	setup_players(4)
	print("=== BẮT ĐẦU VÁN POKER MAGIC ===")
	change_state(GameState.INIT_ROUND)

func setup_players(num_players: int):
	players.clear()
	for i in range(num_players):
		var is_me = false
		if i == 0:
			is_me = true # Chốt luôn thằng ID 1 (Thằng đầu tiên) là ÔNG!
			
		var player = {
			"id": i + 1,
			"points": 10000, # Thay bằng STARTING_POINTS của ông
			"hand": [],
			"hand_type": "",
			"hand_detail": "",
			"power_score": 0,
			"is_folded": false,
			"is_bankrupt": false,
			"round_bet": 0,
			"total_invested": 0,
			"is_silenced_next_round": false,
			"is_human": is_me  # <--- THÊM DÒNG NÀY ĐỂ NHẬN DIỆN
		}
		players.append(player)

func change_state(new_state: GameState):
	current_state = new_state
	
	match current_state:
		GameState.INIT_ROUND:
			print("\n--- STATE: INIT ROUND ---")
			collect_ante()
			change_state(GameState.PRE_FLOP)
			
		GameState.PRE_FLOP:
			print("\n--- STATE: PRE-FLOP ---")
			print("Tổng tiền Main Pot hiện tại: ", get_total_pot())
			deal_hole_cards()
			print(">> Bắt đầu vòng cược 1.")
			start_betting_round()
		GameState.THE_FLOP:
			print("--State:The Flop-- ")
			print("Open 3 Flop Card")
			var card1 = deck_manager.draw_card()
			community_cards.append(card1)
			print("Card 1: ", deck_manager.get_card_string(card1))
			var card2 = deck_manager.draw_card()
			community_cards.append(card2)
			print("Card 2 : ",deck_manager.get_card_string(card2))
			var card3 = deck_manager.draw_card()
			community_cards.append(card3)
			print("Card 3 : ",deck_manager.get_card_string(card3))
			start_betting_round()
		GameState.THE_TURN:
			print("--State:The Turn-- ")
			var turn_card = deck_manager.draw_card()
			community_cards.append(turn_card)
			print("Turn Card:",deck_manager.get_card_string(turn_card))
			start_betting_round()
		GameState.THE_RIVER:
			print("--State:The River-- ")
			var river_card = deck_manager.draw_card()
			community_cards.append(river_card)
			print("River Card:",deck_manager.get_card_string(river_card))
			start_betting_round()
		GameState.SHOWDOWN:
			print("--State:Showdown-- ")
			print("Open Card!!!")
			find_winner()
#Thuật toán xử lý vòng cược:
func start_betting_round():
	print("\n Bắt đầu cược")
	highest_bet = 0
	min_raise = ANTE_FEE
	
	for p in players:
		p.round_bet = 0
	current_turn_index = 0
	ask_next_player()
	
func ask_next_player():
	var current_player = players[current_turn_index]
	
	# Bỏ qua mấy khứa đã Fold hoặc hết tiền
	if current_player.is_folded or current_player.is_bankrupt:
		next_turn()
		return
		
	print("\n--> Player [", current_player.id, "] Turn")
	
	# CHIA ĐÔI NGẢ ĐƯỜNG Ở ĐÂY:
	if current_player.is_human:
		print("Your Turn")
		# RETURN luôn! Cắt đứt luồng chạy. Game sẽ đứng im ở đây cho đến khi ông click nút trên màn hình.
		return 
	else:
		print("... Bot đang suy nghĩ ...")
		# Tạm thời cứ cho bọn Bot tự động Check hoặc Call để test
		bot_auto_play(current_player) 

# Tạo một hàm giả lập độ ngu của Bot để game vẫn chạy được
func bot_auto_play(bot):
	# Bot auto CALL cho nhanh (ông có thể sửa lệnh này thành "FOLD" hay "RAISE" tùy ý)
	var amount_to_call = highest_bet - bot.round_bet
	process_player_action(bot.id, "CALL", amount_to_call)
func get_total_pot() -> int:
	var total = 0
	for p in players:
		total += p.total_invested
	return total
func process_player_action(player_id: int, action: String, amount: int = 0):
	# (Hàm này sau này sẽ nhận tín hiệu từ các nút bấm UI)
	var p = players[player_id - 1]
	
	if action == "FOLD":
		p.is_folded = true
		print("- Người chơi [", p.id, "] FOLD! Úp bài.")
		
	elif action == "CHECK":
		# Chỉ được Check khi số tiền mình đã cược (round_bet) bằng với đỉnh cược hiện tại
		if p.round_bet == highest_bet:
			print("- Người chơi [", p.id, "] CHECK.")
		else:
			print("- Lỗi: Không thể CHECK lúc này! Bạn phải CALL thêm ", highest_bet - p.round_bet, " điểm để theo.")
			return # Không hợp lệ, bắt nhập lại hành động
	elif action == "CALL":
		p.points -= amount
		p.round_bet += amount
		p.total_invested += amount
		print("- Người chơi [", p.id, "] CALL ", amount, " điểm.")
		
	elif action == "RAISE":
		# Kiểm tra xem có Raise đúng luật chặn đáy không
		if amount >= min_raise:
			p.points -= (highest_bet - p.round_bet + amount)
			p.round_bet += (highest_bet - p.round_bet + amount)
			p.total_invested += (highest_bet - p.round_bet + amount)
			
			# Cập nhật lại đỉnh cược và mức chặn đáy mới
			highest_bet = p.round_bet
			min_raise = amount 
			print("- Người chơi [", p.id, "] RAISE thêm ", amount, " điểm!")
		else:
			print("- Lỗi: Mức Raise phải lớn hơn hoặc bằng ", min_raise)
			return # Bắt nhập lại
			
	next_turn()

func next_turn():
	if check_betting_round_over():
		print("\n >> Bet round over ")
		match  current_state:
			GameState.PRE_FLOP:
				change_state(GameState.THE_FLOP)
			GameState.THE_FLOP:
				change_state(GameState.THE_TURN)
			GameState.THE_TURN:
				change_state(GameState.THE_RIVER)
			GameState.THE_RIVER:
				change_state(GameState.SHOWDOWN)
		return
	# TODO: Viết logic kiểm tra xem vòng cược đã kết thúc chưa
	# Nếu chưa thì tăng current_turn_index lên 1 và gọi lại ask_next_player()
	
func check_betting_round_over() -> bool:
		var active_player = 0 
		
		for p in players:
			#Chỉ xét những người chưa Fold 
			if not p.is_folded and not p.is_bankrupt:
				active_player = active_player + 1
				#Nếu có 1 ng chưa call đủ = highest_bet 
				if p.round_bet < highest_bet:
					return false
		#Nếu cả bàn Fold chỉ còn 1 ng chơi => thắng 
		if active_player <= 1: 
			return true
		
		#Tất cả người chơi còn lại đều đã Call/Raise bằng nhau  
		return true
	
# Thuật toán thu Tiền Sàn (Đã fix logic All-in)
func collect_ante():
	print("Bắt đầu thu Tiền Sàn (Ante)...")
	
	for p in players:
		if not p.is_bankrupt:
			# Reset trạng thái trước khi vào ván mới
			p.is_folded = false
			p.hand.clear()
			p.total_invested = 0  # <--- Khởi tạo lại sổ nợ đầu ván
			p.round_bet = 0       # <--- Khởi tạo lại tiền cược vòng
			
			if p.points >= ANTE_FEE:
				p.points -= ANTE_FEE
				p.total_invested += ANTE_FEE  # <--- Ghi nợ tiền thuế
				print("- Người chơi [", p.id, "] nộp đủ sàn. Dư: ", p.points)
			elif p.points > 0:
				p.total_invested += p.points  # <--- Ghi nợ tiền khô máu All-in
				print("- Người chơi [", p.id, "] khô máu! All-in nốt ", p.points, " điểm.")
				p.points = 0
			else:
				print("- Người chơi [", p.id, "] đã cháy túi (Bankrupt) từ trước!")
				p.is_bankrupt = true
	community_cards.clear()

# Thuật toán chia 2 lá bài tẩy
func deal_hole_cards():
	print("Đang chia bài tẩy")
	for p in players:
		if not p.is_bankrupt:
			# Rút 2 lần từ DeckManager ném vào mảng hand của người chơi
			p.hand.append(deck_manager.draw_card())
			p.hand.append(deck_manager.draw_card())
			
			# In ra Console để debug xem có rút đúng bài không
			print("- Người chơi [", p.id, "] nhận 2 lá: ", deck_manager.get_card_string(p.hand[0]), " và ", deck_manager.get_card_string(p.hand[1]))
func check_early_win() -> bool:
	var active_players = 0
	var last_standing_player = null
	
	for p in players:
		if not p.is_folded and not p.is_bankrupt:
			active_players += 1
			last_standing_player = p
			
	# Nếu trên bàn chỉ còn đúng 1 thằng đéo Fold
	if active_players == 1:
		print("\n=> TẤT CẢ ĐÃ FOLD! NGƯỜI CHƠI [", last_standing_player.id, "] THẮNG BẰNG BLUFF!")
		
		# Trả toàn bộ tiền Pot cho thằng chày cối này
		last_standing_player.points += get_total_pot()
		
		# (Tùy chọn) Chuyển thẳng sang State END_ROUND hoặc dọn bàn chơi ván mới
		# change_state(GameState.END_ROUND)
		return true # Báo hiệu là ván đấu đã kết thúc sớm
		
	return false # Báo hiệu ván đấu vẫn tiếp tục
# UI (GIAO DIỆN NÚT BẤM CỦA NGƯỜI CHƠI)
func _on_btn_fold_pressed():
	process_player_action(1, "FOLD")
	next_turn()

func _on_btn_check_pressed():
	process_player_action(1, "CHECK")
	next_turn()

func _on_btn_call_pressed():
	var p = players[0] # Lấy dữ liệu của ông (ID 1)
	var amount_to_call = highest_bet - p.round_bet
	process_player_action(1, "CALL", amount_to_call)
	next_turn()

func _on_btn_raise_pressed(raise_amount: int):
	process_player_action(1, "RAISE", raise_amount)
	next_turn()
func build_pots():
	pots.clear()
	
	# 1. Thu thập tất cả các mốc tiền đã cược (loại bỏ trùng lặp và số 0)
	var thresholds = []
	for p in players:
		if p.total_invested > 0 and not thresholds.has(p.total_invested):
			thresholds.append(p.total_invested)
			
	# Sắp xếp các mốc tiền từ bé đến lớn (Ví dụ: [100, 3000])
	thresholds.sort()
	
	var previous_threshold = 0
	
	# 2. Tạo nồi cho từng mốc
	for t in thresholds:
		var current_pot = {"amount": 0, "eligible": []}
		var diff = t - previous_threshold
		
		# Vơ tiền của tất cả mọi người (Kể cả mấy thằng đã FOLD) vào nồi này
		for p in players:
			if p.total_invested >= t:
				current_pot["amount"] += diff
			elif p.total_invested > previous_threshold:
				current_pot["amount"] += p.total_invested - previous_threshold
				
		# Xác định ai có quyền đọ bài tranh cái nồi này 
		# (Chỉ những thằng chưa FOLD và cược đủ tiền >= mốc t)
		for p in players:
			if not p.is_folded and p.total_invested >= t:
				current_pot["eligible"].append(p)
				
		# Nếu nồi này có tiền, nhét nó vào danh sách Pots
		if current_pot["amount"] > 0:
			pots.append(current_pot)
			
		previous_threshold = t
func find_winner():
	print("\n=== KẾT QUẢ ĐỌ BÀI ===")
	build_pots()
	
	# Chấm điểm bài
	for p in players:
		if not p.is_folded:
			var full_hand = p.hand + community_cards
			var eval_result = hand_evaluator.evaluate_hand(full_hand)
			p.hand_type = eval_result["type"]
			p.power_score = eval_result["score"]
			p.hand_detail = eval_result["detail"]
			print("- Người chơi [", p.id, "] cầm: ", p.hand_type, " ", p.hand_detail)

	# Quét từng Nồi để trả tiền và Kích Phép
	var pot_index = 1
	for pot in pots:
		print("\n>> Đang xét Nồi ", pot_index, " (", pot["amount"], " điểm):")
		pot_index += 1
		
		var eligible_players = pot["eligible"]
		if eligible_players.is_empty() or pot["amount"] == 0:
			continue
			
		var best_score = -1
		for p in eligible_players:
			if p.power_score > best_score:
				best_score = p.power_score
				
		var winners = []
		for p in eligible_players:
			if p.power_score == best_score:
				winners.append(p)
				
		# Trả tiền cho người thắng
		var split_amount = pot["amount"] / winners.size()
		for w in winners:
			w.points += split_amount
			print("   -> Người chơi [", w.id, "] húp ", split_amount, " điểm từ Nồi này!")
			
		# KÍCH HOẠT POKER MAGIC ĐỘC QUYỀN TRONG POT NÀY
		if winners.size() == 1:
			var sole_winner = winners[0]
			print("=> NHÀ VÔ ĐỊCH ĐỘC TÔN LÀ NGƯỜI CHƠI [", sole_winner.id, "]")
			trigger_winner_effect(sole_winner.id) # Nổ Effect!
		else:
			print("=> HÒA (SPLIT POT)! Luật POKER MAGIC: Hủy toàn bộ Effect do không có người thắng duy nhất.")
func trigger_winner_effect(winner_id: int):
	var winner = players[winner_id - 1]
	var winning_hand_type = winner.hand_type
	var full_hand = winner.hand + community_cards
	
	match winning_hand_type:
		"ROYAL FLUSH ":
			winner.points += 4000
			for p in players:
				if p != winner:
					p.points -= int(p.balance * 0.35)
		"STRAIGHT_FLUSH":
			var is_red = hand_evaluator.is_flush_red(full_hand)
			
			if is_red:
				print("Red Straight Flush : Heal 1500 points, free Ante Fee next round ")
				winner.points += 1500
				winner.free_ante_fee_fold_charges = 3 
			else :
				print("Black Straight Flush: Choose 2 player to -1000 points,1 Free Spell Cast ")
				UIManager.show_target_selection(2,winner_id)
				var targets = await UIManager.player_selected 
				for t in targets:
					t.points -= 1000
					print("-1000 player ",t.id)
				UIManager.show_spell_selection(winner_id)
				var chosen_spell = await UIManager.spell_selected
				
				# Check xem phép nó chọn có đang bị cooldown không
				if chosen_spell.current_cooldown > 0:
					chosen_spell.current_cooldown = 0
					print("- Đã hồi chiêu ngay lập tức cho phép: ", chosen_spell.name)
				else:
					# Nếu phép đang không bị CD -> Gắn bùa "Free Cooldown" cho lần dùng tiếp theo
					chosen_spell.has_instant_cooldown_buff = true
					print("- Phép ", chosen_spell.name, " sẽ được hồi ngay sau lần dùng tới!")
				
		
		"FOUR_OF_A_KIND":
			if hand_evaluator.check_four_of_a_kind(full_hand, 4):
				print("!!! KÍCH HOẠT TỨ TỬ 4444 !!!")
				print("- Hủy toàn bộ tiền trong Pot. Trừ 600 điểm toàn bàn!")
				for p in players:
					p.points -= 600
					if p.id != winner_id:
						p.is_silenced_next_round = true
			elif hand_evaluator.check_four_of_a_kind(full_hand,6):
				print(" Tứ quý 6666 ")
				winner.add_shield(1)
			elif hand_evaluator.check_four_of_a_kind(full_hand, 9):
				print("!!! KÍCH HOẠT TỨ QUÝ 9999 !!!")
				print("- Ván đấu kết thúc HÒA. Trả lại tiền cược, cộng 500đ cho mọi người.")
				for p in players:
					p.points += 1000
					if p.id == winner_id:
						p.points += 750
			else:
				print("Kích hoạt Tứ Quý! Lấy 500 điểm từ người chơi khác.")
		"FULL HOUSE":
			print(">>> Kích hoạt FULL HOUSE: Kết hợp effect của Sám cô và 2 Đôi[cite: 1]")
			
			# 1. Chạy effect của phần Sám cô (giảm 1/2 cooldown cho 3 người)
			var targets = get_random_players(3, winner_id)
			for t in targets:
				
				
				print("- Full House (Sám cô): Giảm 1/2 CD cho ", t.id)
				
			var pair_val = HandEvaluator.get_pair_value_from_full_house(full_hand)
			rule_one_pair_logic(winner, pair_val, full_hand)
				
		"THREE_OF_A_KIND":
			if hand_evaluator.check_three_of_a_kind(full_hand, 6):
				print("!!! 666 SATAN KÍCH HOẠT: Kéo điểm mọi người về 1000!")
				for p in players:
					if not p.is_bankrupt:
						p.points = 1000
			elif hand_evaluator.check_three_of_a_kind(full_hand, 9):
				print("!!! 999 KÍCH HOẠT: Hồi sinh chủ nhân về 10000 điểm!")
				winner.points = 10000
			else:
				print("Kích hoạt Sám cô! Giảm 1/2 ván Cooldown cho 3 người.")
		# Các hạng bài khác sẽ được bổ sung logic dần...
func get_random_players(amount:int , exclude_id:int) -> Array:
	var available_targets = []
	for p in players:
		if p.id != exclude_id and not p.is_bankrupt:
			available_targets.append(p)
	available_targets.shuffle()
	var take_count = min(amount, available_targets.size())
	return available_targets.slice(0,take_count)
func rule_one_pair_logic(winner,pair_val,full_hand):
	var bonus = 0 
	if pair_val >= 2 and pair_val <= 8:
		bonus += 75
	elif pair_val >= 9 and pair_val <= 13:
		bonus += 90 
	elif pair_val == 14:
		bonus += 90 
		winner.free_ante_next_round = true
	if HandEvaluator.is_pair_same_color(pair_val, full_hand):
		var multiplier = pair_val
		if pair_val == 14:
			multiplier = 20 # lá A sẽ được tính là 20 điểm[cite: 1]
		bonus += (multiplier * 5) # cộng thêm x * 5[cite: 1]
		print("Pair Effect: Cards numbers * 5 =  ",multiplier)
	winner.points += bonus
	print("- One Pair Effect: Cộng ", bonus, " điểm cho người chiến thắng.")
func _on_round_end():
	for p in players:
		for s in p.spells:
			s.tick_cooldown() # Gọi hàm tick của từng phép
