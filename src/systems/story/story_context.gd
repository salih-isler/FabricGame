class_name StoryContext
extends RefCounted
## Hikaye koşullarının bakıldığı anlık oyun durumu (oturum her seferinde yeniden kurar).

var flags: Array[StringName] = []
var rejected: int = 0
var money: int = 0
var stage: int = 1
var originals: int = 4
var morale: float = 50.0
var reputation: int = 50
