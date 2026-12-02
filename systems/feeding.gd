
extends RefCounted

var hunger = 50
var energy = 100

func feed():
    if hunger <= 0:
        return "Seu Digimon está sem fome!"

    hunger = max(0, hunger - 25)
    energy = min(100, energy + 15)

    return "Digimon alimentado! Energia recuperada."

func get_hunger():
    return hunger

func get_energy():
    return energy
