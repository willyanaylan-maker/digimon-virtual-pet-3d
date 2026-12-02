
extends RefCounted

var player_hp = 100
var enemy_hp = 100
var battle_finished = false

func attack(strength: int):
    if battle_finished:
        return "A batalha terminou!"

    var damage = strength * 2
    enemy_hp = max(0, enemy_hp - damage)

    if enemy_hp <= 0:
        battle_finished = true
        return "VITÓRIA! Você derrotou o inimigo!"

    var enemy_damage = 10
    player_hp = max(0, player_hp - enemy_damage)

    if player_hp <= 0:
        battle_finished = true
        return "DERROTA! Seu Digimon foi derrotado!"

    return "Você causou %d de dano! O inimigo revidou!" % damage

func reset_battle():
    player_hp = 100
    enemy_hp = 100
    battle_finished = false
    return "Uma nova batalha começou!"

func get_player_hp():
    return player_hp

func get_enemy_hp():
    return enemy_hp

func is_finished():
    return battle_finished
