@tool
class_name Abilities
## Hareketler ve meleğin tüyleriyle açılan yetenekler: tek kaynak.
## Oyuncu (açık mı?), tüy (hangi yetenek?), yetenek ekranı ve açılma kartı (ad, açıklama, tuşlar) buradan okur.
##
## Tüy yetenekleri (docs/hikaye.md §2): çift zıplama, süzülme, dash, yukarı akımda yükselme.
## Diğer hareketler (yürüme, zıplama, duvar zıplaması, kayma, yere çakılma...) baştan açıktır.
## Kural: yetenekler seçime bağlı değildir; tüyler ana yolun üstündedir, herkes alır.
## Tüylerin yeri level sahnelerinde düzenlenir (Entities altındaki feather düğümleri).

const DOUBLE_JUMP := "double_jump"
const GLIDE := "glide"
const DASH := "dash"
const UPDRAFT := "updraft"

## Tüyle açılanlar, açılma sırasıyla
const UNLOCKABLE: Array[String] = [DOUBLE_JUMP, GLIDE, DASH, UPDRAFT]

## Bir level başlarken en az bunlar açık olur (önceki levellerin tüyleri). Debug tuşuyla ya da editörde
## F6 ile doğrudan bir level açılınca da oyuncu o noktaya kadarki yeteneklerle başlar.
const AT_LEVEL_START := {
	1: [],
	2: [DOUBLE_JUMP],
	3: [DOUBLE_JUMP, GLIDE, DASH],
}

## Yetenek ekranındaki sıra ve bilgiler.
##   keys:  [[eylem, eylem...], ...]  içteki liste birlikte basılır (+), dıştakiler alternatif (/)
##   how:   tuşların yanında kısa koşul ("in the air" gibi)
##   part:  tüyün bulunduğu bölüm (sadece tüy yetenekleri)
##   line:  tüy alınınca meleğin sözü
const LIST := [
	{"id": "move", "name": "Walk", "desc": "Run left and right.", "keys": [["move_left"], ["move_right"]]},
	{"id": "jump", "name": "Jump", "desc": "Tap for a hop, hold for a higher jump.", "keys": [["jump"]]},
	{"id": DOUBLE_JUMP, "name": "Double Jump", "desc": "Jump once more in mid-air.",
			"keys": [["jump"]], "how": "in the air", "part": 1,
			"line": "One feather of mine is worth one leap. Use it... but I want it back."},
	{"id": GLIDE, "name": "Glide", "desc": "Hold jump while falling to drift down slowly.",
			"keys": [["jump"]], "how": "hold, while falling", "part": 2,
			"line": "The wind used to carry me. Let it carry you now."},
	{"id": DASH, "name": "Dash", "desc": "Burst forward, even in the air. Breaks cracked rock.",
			"keys": [["dash"]], "how": "", "part": 2,
			"line": "Be quick. I hate waiting."},
	{"id": UPDRAFT, "name": "Ride the Updraft", "desc": "Glide inside rising wind to soar upward.",
			"keys": [["jump"]], "how": "hold, in rising wind", "part": 3,
			"line": "Heaven is close. Can you smell it?"},
	{"id": "wall_jump", "name": "Wall Jump", "desc": "Hold toward a wall to slide down it, then jump off.",
			"keys": [["jump"]], "how": "on a wall"},
	{"id": "slide", "name": "Slide", "desc": "Slide along the ground and crawl under low ceilings.",
			"keys": [["down"]], "how": "on the ground"},
	{"id": "pound", "name": "Ground Pound", "desc": "Slam straight down. Smashes cracked blocks.",
			"keys": [["down"]], "how": "in the air"},
	{"id": "drop", "name": "Drop Down", "desc": "Fall through a thin wooden platform.",
			"keys": [["down", "jump"]], "how": "on a thin platform"},
	{"id": "interact", "name": "Talk / Use", "desc": "Talk to people, read stones, ring bells.",
			"keys": [["interact"]]},
	{"id": "pause", "name": "Pause Menu", "desc": "Abilities, settings and quests.", "keys": [["pause"]]},
	{"id": "abilities", "name": "Abilities", "desc": "See every move and how to do it.",
			"keys": [["abilities"]], "how": "any time"},
]


static func is_unlockable(id: String) -> bool:
	return id in UNLOCKABLE


static func info(id: String) -> Dictionary:
	for a: Dictionary in LIST:
		if a["id"] == id:
			return a
	return {}


static func display_name(id: String) -> String:
	return info(id).get("name", id.capitalize())


## Level başında açık olması gerekenler
static func at_level_start(level_index: int) -> Array:
	return AT_LEVEL_START.get(level_index, UNLOCKABLE)
