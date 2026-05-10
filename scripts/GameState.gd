extends Node

var selected_hero_index: int = 0

const HEROES: Array[String] = ["Wojownik", "Mag", "Rogue"]

const STAT_KEYS: Array[String] = [
	"Zdrowie", "Obrazenia", "Pancerz", "Magia", "Mana", "Unik", "Kryt. Szansa"
]

const HERO_STATS: Array[Dictionary] = [
	{"Zdrowie": "23", "Obrazenia": "1-3", "Pancerz": "10",
	 "Magia": "5",   "Mana": "50",       "Unik": "10%", "Kryt. Szansa": "5%"},
	{"Zdrowie": "15", "Obrazenia": "1-2", "Pancerz": "4",
	 "Magia": "12",  "Mana": "70",       "Unik": "10%", "Kryt. Szansa": "15%"},
	{"Zdrowie": "18", "Obrazenia": "2-3", "Pancerz": "5",
	 "Magia": "6",   "Mana": "30",       "Unik": "20%", "Kryt. Szansa": "10%"},
]


func get_hero_name() -> String:
	return HEROES[selected_hero_index]


func get_hero_stats() -> Dictionary:
	return HERO_STATS[selected_hero_index]
