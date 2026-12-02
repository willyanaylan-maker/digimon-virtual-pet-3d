
extends RefCounted

var level = 1
var experience = 0
var evolution_stage = "Bebê"

func gain_experience(amount: int):
    experience += amount

    if experience >= 100 and level == 1:
        level = 2
        evolution_stage = "Novato"
        return "Seu Digimon evoluiu para Novato!"

    if experience >= 300 and level == 2:
        level = 3
        evolution_stage = "Campeão"
        return "Seu Digimon evoluiu para Campeão!"

    return "Experiência aumentada!"

func get_level():
    return level

func get_experience():
    return experience

func get_stage():
    return evolution_stage
