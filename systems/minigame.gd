
extends RefCounted

var score = 0
var game_active = false

func start_game():
    score = 0
    game_active = true
    return "Minijogo iniciado! Toque para marcar pontos!"

func tap():
    if not game_active:
        return "Inicie o minijogo primeiro!"

    score += 1

    if score >= 10:
        game_active = false
        return "VITÓRIA! Você marcou 10 pontos!"

    return "Pontos: %d/10" % score

func get_score():
    return score

func is_finished():
    return not game_active and score >= 10
