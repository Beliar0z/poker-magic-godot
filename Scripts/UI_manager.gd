extends Node


signal players_selected(targets)
signal spell_selected(spell)

func show_target_selection(amount, winner_id):
	print("Mở UI chọn ", amount, " người chơi...")

func show_spell_selection(winner_id):
	print("Mở UI chọn phép bổ trợ...")
