class_name RegolePwa
extends RefCounted
## Interruttore delle novita' dell'app rispetto alla PWA (docs/DIFFERENZE-NOTE.md: litigi, morale in partita, serie negative piu' lunghe, effetti del morale alto).
## Nel gioco e' sempre spento. Lo accendono solo i test di parita' (tests/parita/), che devono provare che il porting fa esattamente come la PWA: con l'interruttore
## acceso ogni novita' si ferma e il motore e la carriera tornano a quelli originali.

static var solo_pwa: bool = false
