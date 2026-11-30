shader_type canvas_item;
render_mode blend_mix;
// Il pubblico seduto, disegnato dalla GPU: ogni tifoso e' un'istanza di una MultiMesh (una chiamata di disegno per anello di tribuna).
// Cosa fa a ogni fotogramma lo fa questo shader con le formule di crowdRow (PWA, 20-ui/23-tribune.js): la posizione in pixel dalla camera (quindi
// lo zoom non costa ridisegni), i saltelli, l'ola, l'esultanza della squadra che segna e i corridoi senza nessuno. Il disegno del tifoso
// viene dall'atlante (AtlanteTifosi): una cella a riposo e una con le braccia alzate.
// Dati di ogni istanza: la trasformazione porta il posto in metri (x, precisione piena) e la riga in pixel (y); INSTANCE_CUSTOM, che Godot conserva
// in mezza precisione (interi esatti solo fino a 2048), porta x = colonna della cella nell'atlante, y = riga della cella, z = fase (h modulo 2*pi:
// l'hash intero e' troppo grande per un float della GPU), w = tipo: (squadra+1) + 4 se h%4==0 + 16 se e' un seggiolino vuoto + 32 se sta in un
// settore con corridoi + 64 se e' la bandiera del tifoso + 128 se e' il suo flash + 256 se e' la sua torcia.

uniform sampler2D atlante : filter_nearest;
uniform float zoom = 4.0;           // scala della camera (S): posto in pixel = round(wx * S) - CX, come sxw()
uniform float cx = 0.0;             // CX della camera
uniform float tick = 0.0;           // G.tick
uniform float banner_team = -9.0;   // squadra che ha segnato (G.banner.team), -9 se nessuna
uniform float ola = -999.0;         // posizione dell'ola in metri, -999 se non c'e'
uniform float corridoio = 4.0;      // aisleHW() + 3: dentro questa distanza (pixel) da un corridoio non siede nessuno
uniform float anima = 1.0;          // 0 = tutti fermi (confronto pixel con il disegno diretto)
uniform float origine_x = 0.0;      // la X del nodo nel mondo: va tolta da MODEL_MATRIX per avere il posto in metri

const vec2 CELLA = vec2(12.0, 14.0);   // come AtlanteTifosi.CW e CH
const float AX = 4.0;               // il punto (x, y) del tifoso dentro la cella
const float AY = 13.0;
const float AISLE_STEP = 14.0;
const float AISLE_OFF = 7.0;

varying flat vec2 v_orig;

void vertex() {
	vec4 d = INSTANCE_CUSTOM;
	float wx = MODEL_MATRIX[3].x - origine_x;   // il posto in metri
	float kind = d.w;
	float torcia = floor(kind / 256.0);   // la torcia del telefono (Stadio d'Oro)
	kind -= torcia * 256.0;
	float lampo = floor(kind / 128.0);
	kind -= lampo * 128.0;
	float bandiera = floor(kind / 64.0);
	kind -= bandiera * 64.0;
	float aisle = floor(kind / 32.0);
	float rest = kind - aisle * 32.0;
	float fermo = floor(rest / 16.0);
	rest -= fermo * 16.0;
	float q4 = floor(rest / 4.0);
	float t = rest - q4 * 4.0 - 1.0;
	float hop = 0.0;
	float braccia = 0.0;
	if (fermo < 0.5 && anima > 0.5) {
		if (banner_team > -8.0) {
			bool salta = (t == banner_team) || (t < 0.0 && q4 > 0.5);
			if (salta && sin(tick * 11.0 + d.z) > 0.2) {
				hop = 2.0;
				if (t == banner_team) {
					braccia = 1.0;
				}
			}
		} else if (abs(wx - ola) < 1.6) {
			hop = 2.0;
			braccia = 1.0;
		} else if (sin(tick * 1.3 + d.z) > 0.96) {
			hop = 1.0;
		}
	}
	bool nascosto = false;
	if (lampo > 0.5) {   // il flash c'e' solo alla meta e solo per un tifoso su 97, diverso a ogni nono di secondo
		float casuale = fract(sin(dot(vec2(d.z, floor(tick * 9.0)), vec2(12.9898, 78.233))) * 43758.5453);
		if (banner_team < -8.0 || casuale > 1.0 / 97.0 || anima < 0.5) {
			nascosto = true;
		}
	}
	if (torcia > 0.5) {   // solo alla meta, un tifoso su 23, diverso a ogni quinto di secondo
		float caso_t = fract(sin(dot(vec2(d.z, floor(tick * 5.0)), vec2(39.3468, 11.135))) * 24634.6345);
		if (banner_team < -8.0 || caso_t > 1.0 / 23.0 || anima < 0.5) {
			nascosto = true;
		}
	}
	if (aisle > 0.5) {
		float dd = mod(wx - AISLE_OFF, AISLE_STEP);
		if (min(dd, AISLE_STEP - dd) * zoom < corridoio) {
			nascosto = true;
		}
	}
	float x = floor(wx * zoom + 0.5) - cx;
	float su = bandiera > 0.5 ? 8.0 : 0.0;   // la bandiera sta 8 righe piu' in basso nella sua cella
	if (bandiera > 0.5) {
		braccia = (anima > 0.5 && sin(tick * 5.0 + d.z) > 0.0) ? 1.0 : 0.0;   // le due posizioni della bandiera
	}
	vec2 pos = VERTEX + vec2(x - AX - wx, -AY - hop - su);   // la trasformazione dell'istanza aggiunge wx: si toglie qui
	if (nascosto) {
		pos = vec2(-100000.0);
	}
	VERTEX = pos;
	v_orig = vec2((d.x + braccia) * CELLA.x, d.y * CELLA.y);
}

void fragment() {
	vec2 lp = min(floor(UV * CELLA), CELLA - 1.0);
	COLOR = texelFetch(atlante, ivec2(v_orig + lp), 0);
}
