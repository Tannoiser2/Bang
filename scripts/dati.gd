class_name Dati
extends RefCounted
## Le carte del gioco (dati/carte.json, scritto da tools/scrivi_dati.py) e le tabelle fisse.

static var J := {}
static var D := {}           # il Gioco di dadi (dati/dadi.json)
static var MAZZO := []      # [tipo, valore, seme, espansione]: l'indice e' il numero della carta (immagine c000...)

const RUOLI := {
	3: ["vice", "fuorilegge", "rinnegato"],
	4: ["sceriffo", "rinnegato", "fuorilegge", "fuorilegge"],
	5: ["sceriffo", "rinnegato", "fuorilegge", "fuorilegge", "vice"],
	6: ["sceriffo", "rinnegato", "fuorilegge", "fuorilegge", "fuorilegge", "vice"],
	7: ["sceriffo", "rinnegato", "fuorilegge", "fuorilegge", "fuorilegge", "vice", "vice"],
	8: ["sceriffo", "rinnegato", "rinnegato", "fuorilegge", "fuorilegge", "fuorilegge", "vice", "vice"],
}
const SEMI := {"P": "Picche", "C": "Cuori", "Q": "Quadri", "F": "Fiori"}
const VALORI := {"A": 14, "K": 13, "Q": 12, "J": 11}
const ESPANSIONI := ["dodge", "noon", "pugno", "wws", "gold", "valle", "armed", "rapina", "leggende", "ombre", "promo"]
const NOMI_ESP := {"dodge": "Dodge City", "noon": "Mezzogiorno di fuoco", "pugno": "Per un pugno di carte", "wws": "Wild West Show",
	"gold": "Gold Rush", "valle": "La valle delle ombre", "promo": "Carte promo",
	"armed": "Armed & Dangerous", "rapina": "La grande rapina al treno", "leggende": "Leggende", "ombre": "Pistoleri ombra"}

static func prepara() -> void:
	if not J.is_empty():
		return
	J = JSON.parse_string(FileAccess.get_file_as_string("res://dati/carte.json"))
	MAZZO = J["mazzo"]
	D = JSON.parse_string(FileAccess.get_file_as_string("res://dati/dadi.json"))

static func tipo(c: int) -> String:
	return MAZZO[c][0]

static func nome(t: String) -> String:
	return J["tipi"][t]["n"]

static func bordo(t: String) -> String:
	return J["tipi"][t]["b"]

static func img(c: int) -> String:
	return "c%03d" % c

static func pers(id: String) -> Dictionary:
	return J["pers"][id]

static func ruolo(id: String) -> String:
	return J["ruoli"][id]["n"]

static func valore(c: int) -> int:
	var v: String = MAZZO[c][1]
	return VALORI[v] if VALORI.has(v) else int(v)      # i Vagoni non hanno valore: 0

## offusca un testo: la stessa funzione e' in web/js/rete.js (non e' crittografia: serve a non lasciare
## i ruoli e le mani in chiaro nella stanza)
static func vela(testo: String, chiave: String) -> String:
	var b := testo.to_utf8_buffer()
	var k := (chiave if chiave != "" else "x").to_utf8_buffer()
	for i in b.size():
		b[i] = b[i] ^ k[i % k.size()] ^ ((i * 7 + 13) & 255)
	return Marshalls.raw_to_base64(b)

static func svela(velato: String, chiave: String) -> String:
	var b := Marshalls.base64_to_raw(velato)
	var k := (chiave if chiave != "" else "x").to_utf8_buffer()
	for i in b.size():
		b[i] = b[i] ^ k[i % k.size()] ^ ((i * 7 + 13) & 255)
	return b.get_string_from_utf8()
