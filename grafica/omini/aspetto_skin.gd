class_name AspettoSkin
extends RefCounted
## Pixel art delle skin di Ultimate Team. Le teste seguono le pose del giocatore sulla griglia originale del campo.

const TINTE: Dictionary = {
	"alieno": "#a6dc43", "drago": "#e05c42", "robot": "#9ba8b5",
	"scheletro": "#f0e2b9", "astronauta": "#edf4fa", "tifoso": "#dca87f",
}

## Ogni voce contiene l'altezza rispetto all'attacco della testa, poi profilo, schiena, fronte e tavolozza.
## Il punto è trasparente. Il contorno è applicato dal disegno dell'omino insieme al resto del corpo.
const TESTE: Dictionary = {
	"drago": [-4, [
		["II...I.....", ".II..II....", "..HHHRR....", ".rrRRRRR...", "rrRRRYOR...", ".dRRRYORR..", "rrdRRRRRHRR", ".dRRRRORRdR", "..ddRRRRRRR", "....ddRdd.."],
		["I......I", "II....II", ".HRRRRH.", "rRRddRRr", "rdRddRdr", ".dRddRd.", ".rRddRr.", "..dRRd..", "..dddd.."],
		["I......I", "II....II", ".HRRRRH.", "rRRRRRRr", "rYORROYr", ".YORROY.", ".RRHHRR.", "..dRRd..", "..dddd.."],
	], {"I": "#ffe0a2", "H": "#f55a44", "R": "#df382e", "r": "#bf2627", "d": "#882326", "Y": "#ffd63e", "O": "#25131a"}],
	"alieno": [-3, [
		["..LLLL..", ".LLGGGG.", "LGGGGGGG", "GGGOOGGG", "dGGGOWOG", "dGGGGOOG", ".dGGGGGG", "..dGGGG.", "...dGG.."],
		["..LLLL..", ".LGGGGG.", "LGGGGGGd", "LGGGGGdd", "GGGGGGdd", "dGGGGddd", ".dGGGGd.", "..dGGd..", "...GG..."],
		["..LLLL..", ".LGGGGL.", "LGGGGGGL", "GOOGGOOG", "GOWGGWOG", "dGOGGOGd", ".dGGGGd.", "..dGGd..", "...GG..."],
	], {"L": "#d4f65f", "G": "#a6dc43", "d": "#648a28", "O": "#1b2318", "W": "#f8ffeb"}],
	"robot": [-3, [
		["..HHHH...", ".HHHLLL..", "HSSHHLLL.", "SSSSSSLLL", "ShsOOCCCC", "ShsOBCcCC", "SSsOOOOOO", ".SSSSHHH.", "..sSSss.."],
		["..HHHH..", ".HHHLLL.", "HSSHHLLL", "SSSSSSsL", "ShsSSsSS", "ShsSSsSS", "SSSSSSss", ".SSsSSs.", "..ssss.."],
		["..HHHH..", ".HHHHLL.", "HSSHHHLL", "SSSSSLLL", "OOCCCCOO", "OBCCCCBO", "sOOOOOOs", ".SSHHHS.", "..ssss.."],
	], {"L": "#eff3f8", "H": "#bcc9d8", "S": "#8b9bad", "s": "#53657b", "h": "#6380a4", "O": "#1a2738", "C": "#40d7fa", "B": "#1469aa", "c": "#beffff"}],
	"scheletro": [-3, [
		["..LLLL..", ".LLLLLL.", "LLIIIIIL", "sIIIIIII", "ssIIOOII", "sIIIOOIO", ".sIIIIOI", "..sIIIII", "...sIsI."],
		["..LLLL..", ".LLLLLL.", "LLIIIILL", "sIIIIIIs", "sIIIIIIs", "ssIIIIss", ".ssIIss.", "..sIIs..", "...ss..."],
		["..LLLL..", ".LLLLLL.", "LLIIIILL", "IOOIIOOI", "IOOIIOOI", "sIIIOIIs", ".sIIIIs.", "..IsIs..", "..sIsI.."],
	], {"L": "#fff9de", "I": "#f0e2b9", "s": "#b4a17c", "O": "#241d18"}],
	"pirata": [-3, [
		["..RRRRRR..", ".RrrrrrRR.", "RRrrRRRRRR", "rRrRRRrrrr", "rrrHsSOOSS", ".rSHsSOOSS", "rrYSsSSSSS", "...ssSSSs.", "....sSSs.."],
		["..RRRR..", ".RrrrrR.", "RRRRRRRR", "rRRRRRRr", "HrRHHRHH", "rHrHHHHH", "rrYHHHHH", ".ssHHss.", "..ssss.."],
		["..RRRR..", ".RrrrrR.", "RRRRRRRR", "rRRRRRRr", "SHsOSSOS", "YSsOOSSS", "sSSSSSSs", ".sSSSSs.", "..sSSs.."],
	], {"R": "#d8443c", "r": "#932928", "H": "#4c2b21", "S": "@skin", "s": "@shadow", "O": "#1f1b1b", "Y": "#ffd046"}],
	"astronauta": [-4, [
		["..WWWWW...", ".WWWWWWL..", "WWWWWOOOO.", "WWWWOafffO", "LWWOaaggaO", "LLLOaggggO", "LLLLObggoO", ".LLLObooO.", "..LWWOOOO.", "...sLLLL.."],
		["..WWWW..", ".WWWWWW.", "WWWWWWWW", "WWWLLWWW", "LWWLLWWL", "LLWWWWLL", "LLLWWLLL", ".sLLLLs.", "..WLLW..", "...ss..."],
		["..WWWW..", ".WWWWWW.", "WWOOOOWW", "WOaffgaO", "WOaggggO", "LOoggggO", "LOooggoO", ".LOOOOL.", "..WLLW..", "...ss..."],
	], {"W": "#f2f7ff", "L": "#aabbd0", "s": "#687a94", "O": "#302939", "a": "#f6bd27", "f": "#fff5a2", "g": "#d69312", "o": "#8d6016", "b": "#ad7719"}],
	"tifoso": [-2, [
		["..HHHH..", ".HHhHHH.", "HHHHHHHH", "HHHSsSS.", "HhSSOSSS", ".sSSSSSS", ".ssSSSs.", "..sbsb.."],
		["..HHHH..", ".HHhHHH.", "HHHHHHHH", "HHhHHHHH", "HhHHhHHH", "sHHHHHHs", ".ssHHss.", "..ssss.."],
		["..HHHH..", ".HHhHHH.", "HHHHHHHH", "HSSssSSH", "sOSSSSOs", "sSSSSSSs", ".sbsSbs.", "..sbbs.."],
	], {"H": "#71402e", "h": "#ad6a48", "S": "#dca87f", "s": "#ac7258", "O": "#352a22", "b": "#885642"}],
}


static func tinta(id: String, pelle: String) -> String:
	return TINTE.get(id, pelle)


static func altezza(id: String) -> int:
	if not TESTE.has(id):
		return 0
	return -int(TESTE[id][0]) + 1


static func testa(id: String, r: Callable, hx: int, y: int, verso: int, vista: int, pelle: String) -> bool:
	if not TESTE.has(id):
		return false
	var dati: Array = TESTE[id]
	var disegno: Array = dati[1][vista]
	var colori: Dictionary = dati[2]
	var cima: int = y + int(dati[0])
	var larghezza: int = (disegno[0] as String).length()
	var origine: int = hx - floori((larghezza - 6 + (1 if vista == 0 and verso < 0 else 0)) / 2.0)
	var riflesso: bool = vista == 0 and verso < 0
	var ombra: String = Pittore.shade(pelle, -0.16) if id == "pirata" else pelle
	for j in disegno.size():
		var riga: String = disegno[j]
		for i in larghezza:
			var pixel: String = riga[i]
			if pixel == ".":
				continue
			var colore: String = colori[pixel]
			if colore == "@skin":
				colore = pelle
			elif colore == "@shadow":
				colore = ombra
			r.call(origine + (larghezza - 1 - i if riflesso else i), cima + j, 1, 1, colore)
	return true


static func dietro(id: String, r: Callable, x: int, bacino: int, verso: int, fase: int, vista: int) -> void:
	match id:
		"drago":
			_coda_drago(r, x, bacino, verso, fase, vista)
		"astronauta":
			var zaino: int = x - (6 if verso > 0 else -2)
			if vista != 2:
				r.call(zaino if vista == 0 else x - 3, bacino - 14, 4 if vista == 0 else 6, 6, "#aabbd0")
				r.call(zaino if vista == 0 else x - 3, bacino - 14, 2, 4, "#f2f7ff")


static func busto(id: String, r: Callable, x: int, y: int, verso: int, vista: int) -> void:
	match id:
		"astronauta":
			r.call(x - 2, y + 3, 5, 1, "#448bd4")
			if vista != 1:
				r.call(x - 1 + (verso if vista == 0 else 0), y + 1, 2, 2, "#2c70bd")
		"alieno", "drago", "robot", "scheletro":
			var colletto: int = x + (verso if vista == 0 else 0)
			r.call(colletto - 1, y, 2, 1, "#eef4ff")
			r.call(colletto, y + 1, 1, 1, "#bac9e5")
			r.call(x - 3, y + 1, 1, 2, "#79a9ff")


static func _coda_drago(r: Callable, x: int, bacino: int, verso: int, fase: int, vista: int) -> void:
	if vista != 0:
		r.call(x - verso * 2 - 1, bacino - 7, 2, 4, "#882326")
		r.call(x - verso * 3 - 1, bacino - 4, 2, 2, "#c63129")
		return
	var piega: int = 1 if fase in [1, 2, 3] else 0
	for punto: Vector2i in [Vector2i(1, -8), Vector2i(2, -7), Vector2i(3, -6), Vector2i(4, -5), Vector2i(5, -5), Vector2i(6, -6), Vector2i(7, -7 - piega), Vector2i(7, -8 - piega)]:
		r.call(x - punto.x * verso, bacino + punto.y, 1, 2, "#a52626")
		r.call(x - punto.x * verso, bacino + punto.y, 1, 1, "#df382e")
