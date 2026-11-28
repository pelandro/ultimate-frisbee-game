class_name Pittore
extends RefCounted
## Primitive di disegno a pixel con la stessa forma di quelle della PWA (px, fillRect, sprite a righe), su un CanvasItem dentro il suo _draw().
## PWA: px(), ri=Math.round (20-ui/02-pixel-art.js), sprDraw (22-campo-retro.js). Si completa con la tappa M5.
## I colori della PWA sono testi CSS («#3d5779», «rgba(22,26,43,.55)»): si convertono una volta sola e restano in memoria.

static var _colori: Dictionary = {}

var tela: CanvasItem


func _init(su: CanvasItem) -> void:
	tela = su


## Colore da testo CSS: #rgb, #rrggbb, rgb(r,g,b), rgba(r,g,b,a).
static func colore(css: String) -> Color:
	if _colori.has(css):
		return _colori[css]
	var c: Color
	if css.begins_with("#"):
		var h: String = css.substr(1)
		if h.length() == 3:
			h = h[0] + h[0] + h[1] + h[1] + h[2] + h[2]
		c = Color.html(h)
	elif css.begins_with("rgb"):
		var v: PackedStringArray = css.substr(css.find("(") + 1).trim_suffix(")").split(",")
		c = Color8(int(v[0]), int(v[1]), int(v[2]), int(round(float(v[3]) * 255.0)) if v.size() > 3 else 255)
	else:
		c = Color.from_string(css, Color.MAGENTA)
	_colori[css] = c
	return c


## PWA: px(x,y,w,h,c) -> fillRect(ri(x), ri(y), w, h)
func px(x: float, y: float, w: float, h: float, c: String) -> void:
	tela.draw_rect(Rect2(Js.arrotonda(x), Js.arrotonda(y), w, h), colore(c))


## Rettangolo con un Color gia' pronto (per i cicli caldi).
func rett(x: float, y: float, w: float, h: float, c: Color) -> void:
	tela.draw_rect(Rect2(x, y, w, h), c)


## PWA: sprDraw(x, y, righe, mappa, specchiato). Ogni riga e' un testo, ogni carattere un colore della mappa («.» = vuoto);
## i pixel uguali consecutivi diventano un solo rettangolo, come nella PWA.
func sprite(x: int, y: int, righe: Array, mappa: Dictionary, specchiato: bool = false) -> void:
	for r in righe.size():
		var riga: String = righe[r]
		var w: int = riga.length()
		var c: int = 0
		while c < w:
			var ch: String = riga[c]
			var e: int = c + 1
			while e < w and riga[e] == ch:
				e += 1
			if ch != ".":
				var col: Variant = mappa.get(ch)
				if col != null:
					var x0: int = (x + w - e) if specchiato else (x + c)
					tela.draw_rect(Rect2(x0, y + r, e - c, 1), colore(col))
			c = e
