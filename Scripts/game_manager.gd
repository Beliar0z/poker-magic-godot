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

var players: Array = []
var main_pot: int = 0
var community_cards: Array = []
var highest_bet: int = 0 
var min_raise : int =ANTE_FEE
var current_turn_index: int = 0
# Biến móc nối trực tiếp đến Node DeckManager để mượn hàm rút bài
@onready var deck_manager = $"../DeckManager"
@onready var hand_evaluator = $"../HandEvaluator"


func _ready():
	hand_evaluator.game_manager = self
	setup_players(4)
	print("=== BẮT ĐẦU VÁN POKER MAGIC ===")
	change_state(GameState.INIT_ROUND)

func setup_players(num_players: int):
	players.clear()
	for i in range(num_players):
		var player = {
			"id": i + 1,
			"points": STARTING_POINTS,
			"is_folded": false,
			"is_bankrupt": false,
			"hand": [] # Thêm mảng trống để chứa 2 lá bài tẩy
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
			print("Tổng tiền Main Pot hiện tại: ", main_pot)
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
			hand_evaluator.evaluate_showdown()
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
	var p =players[current_turn_index]
	#Skip qua ai het point hoac fold 
	if p.is_folded or p.is_bankrupt:
		next_turn()
		return
	print("Đến lượt người chơi [",p.id,"]")
	print("Số tiền cần call để theo : ",highest_bet - p.round_bet)
	print("Số tiền tối thiểu để Raise :",min_raise)
	
	process_player_action(p.id,"Call",highest_bet - p.round_bet)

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
		# Trừ tiền người chơi và cộng vào Pot
		p.points -= amount
		p.round_bet += amount
		main_pot += amount
		print("- Người chơi [", p.id, "] CALL ", amount, " điểm.")
		
	elif action == "RAISE":
		# Kiểm tra xem có Raise đúng luật chặn đáy không
		if amount >= min_raise:
			p.points -= (highest_bet - p.round_bet + amount)
			p.round_bet += (highest_bet - p.round_bet + amount)
			main_pot += (highest_bet - p.round_bet + amount)
			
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
	main_pot = 0
	
	for p in players:
		if not p.is_bankrupt:
			# Reset trạng thái trước khi vào ván mới
			p.is_folded = false
			p.hand.clear() 
			
			if p.points >= ANTE_FEE:
				p.points -= ANTE_FEE
				main_pot += ANTE_FEE
				print("- Người chơi [", p.id, "] nộp đủ sàn. Dư: ", p.points)
			elif p.points > 0:
				print("- Người chơi [", p.id, "] khô máu! All-in nốt ", p.points, " điểm.")
				main_pot += p.points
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
		last_standing_player.points += main_pot
		main_pot = 0
		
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
