extends Collaudo
## Solo app (docs/DIFFERENZE-NOTE.md): ogni tanto tra i giovani del mercato compare un ragazzo inventato, un po' piu' forte dei giovani veri.


func area() -> String:
	return "carriera"


func test_giovane_generato_ogni_tanto() -> void:
	var mercati: int = 0
	var con_gen: int = 0
	var piu_forte: int = 0
	for seme in 12:
		var ctx: ContestoCarriera = ContestoCarriera.new(100 + seme)
		Mercato.collega(ctx)
		var sv: StatoCarriera = AvvioCarriera.avvia("BFD La Fotta Offence", ctx, {"coach": null})
		for n in 3:
			Mercato.build_market(sv, ctx)
			mercati += 1
			var gen: Array = (sv.d["market"] as Array).filter(func(m: Dictionary) -> bool: return m["kind"] == "Giovane promessa" and m["o"].get("gen"))
			var veri: Array = (sv.d["market"] as Array).filter(func(m: Dictionary) -> bool: return m["kind"] == "Giovane promessa" and not m["o"].get("gen"))
			ok("al massimo un giovane inventato per mercato", gen.size() <= 1)
			if gen.is_empty():
				continue
			con_gen += 1
			var o: Dictionary = gen[0]["o"]
			ok("il giovane inventato e' giovane (%d anni)" % o["age"], int(o["age"]) <= CampionatoIA.MK_YOUNG)
			ok("il giovane inventato ha un prezzo", int(gen[0]["price"]) > 0)
			var media: float = 0.0
			for m in veri:
				media += Overall.ovr_x(m["o"])
			if veri.is_empty() or Overall.ovr_x(o) > media / float(veri.size()):
				piu_forte += 1
	ok("compare ogni tanto, non sempre (%d mercati su %d)" % [con_gen, mercati], con_gen > 0 and con_gen < mercati * 2 / 3)
	ok("di solito e' piu' forte della media dei giovani veri (%d su %d)" % [piu_forte, con_gen], piu_forte * 3 >= con_gen * 2)


func test_comprare_il_giovane_generato() -> void:
	for seme in 30:
		var ctx: ContestoCarriera = ContestoCarriera.new(500 + seme)
		Mercato.collega(ctx)
		var sv: StatoCarriera = AvvioCarriera.avvia("BFD La Fotta Offence", ctx, {"coach": null})
		Mercato.build_market(sv, ctx)
		var mk: Array = sv.d["market"]
		for i in mk.size():
			if mk[i]["o"].get("gen"):
				sv.d["cash"] = 100000
				var nome: String = mk[i]["o"]["full"]
				var prima: int = sv.squad.size()
				var esito: bool = Mercato.sign_player(sv, ctx, i)
				ok("si puo' comprare (%s)" % Mercato.can_sign(sv, mk[i]) if not esito else "si compra il giovane inventato", esito or Mercato.can_sign(sv, mk[i]) != "")
				if esito:
					ok("entra in rosa", sv.squad.size() == prima + 1 and RosaLinee.by_full(sv, nome) >= 0)
				return
	ok("in 30 carriere compare almeno un giovane inventato", false)
