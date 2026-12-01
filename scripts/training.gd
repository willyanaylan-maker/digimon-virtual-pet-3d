
extends RefCounted

var strength = 10
var training_count = 0

func train():
    training_count += 1
    strength += 5

    return {
        "strength": strength,
        "training_count": training_count,
        "message": "Treinamento concluído! Força aumentou!"
    }

func get_strength():
    return strength
