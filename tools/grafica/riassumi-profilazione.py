#!/usr/bin/env python3
"""Riepiloga i tempi tra disegni di una singola sessione Godot."""
import argparse
import csv
import json
import math
import statistics
import sys
from collections import defaultdict
from pathlib import Path


def leggi_sessione(percorso, per_fase):
    gruppi = defaultdict(list)
    with percorso.open(encoding="utf-8") as file:
        intestazione = json.loads(next(file, "{}"))
        if intestazione.get("tipo") != "sessione" or intestazione.get("formato") != 1:
            raise ValueError("intestazione della sessione assente o non supportata")
        for riga in file:
            finestra = json.loads(riga)
            if finestra["tipo"] != "finestra" or not finestra["scena"]:
                continue
            scena = Path(finestra["scena"]).stem
            for nome, gruppo in finestra["gruppi"].items():
                segmento = nome if per_fase else nome.split("/", maxsplit=1)[0]
                gruppi[scena, finestra["visita"], segmento].extend(gruppo["intervalli_ms"])
    if not gruppi:
        raise ValueError("nessun intervallo di scena nel diario")
    return gruppi


def statistiche(intervalli):
    intervalli.sort()
    n = len(intervalli)
    media = statistics.mean(intervalli)
    return [
        n, round(1000 / max(media, 0.001), 2), round(media, 2),
        round(statistics.median(intervalli), 2),
        round(intervalli[math.ceil(0.95 * n) - 1], 2),
        round(intervalli[math.ceil(0.99 * n) - 1], 2),
        round(intervalli[-1], 2),
        *(sum(ms > soglia for ms in intervalli) for soglia in (16.67, 20, 33.33)),
    ]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("diario", type=Path)
    parser.add_argument("--per-fase", action="store_true", help="distingue zoom, replay, scene laterali e stati di gioco")
    args = parser.parse_args()
    try:
        gruppi = leggi_sessione(args.diario, args.per_fase)
    except (OSError, ValueError, KeyError) as errore:
        parser.exit(1, f"{args.diario}: {errore}\n")
    tabella = csv.writer(sys.stdout, delimiter="\t", lineterminator="\n")
    tabella.writerow(["scena", "visita", "segmento", "n", "fps", "media_ms", "p50_ms",
                      "p95_ms", "p99_ms", "max_ms", "oltre_16.67", "oltre_20", "oltre_33.33"])
    for chiave, campioni in gruppi.items():
        tabella.writerow([*chiave, *statistiche(campioni)])


if __name__ == "__main__":
    main()
