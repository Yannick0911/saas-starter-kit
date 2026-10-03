#!/usr/bin/env python3
import json
import sys
import os

CORRECTIONS_FILE = os.path.expanduser("~/dev/references-maison/gout/CORRECTIONS.jsonl")
CANDIDATS_FILE = os.path.expanduser("~/dev/references-maison/gout/candidats.jsonl")
VALIDATED_FILE = os.path.expanduser("~/dev/references-maison/gout/CORRECTIONS_validees.jsonl")

def main():
    if not os.path.exists(CORRECTIONS_FILE) or not os.path.exists(CANDIDATS_FILE):
        print("Erreur: fichiers manquants.")
        sys.exit(1)

    candidats = {}
    with open(CANDIDATS_FILE, "r", encoding="utf-8") as f:
        for line in f:
            try:
                data = json.loads(line)
                candidats[data["source"]] = data["texte"]
            except Exception:
                pass

    valid = []
    rejected = []

    with open(CORRECTIONS_FILE, "r", encoding="utf-8") as f:
        for line in f:
            try:
                data = json.loads(line)
                citation = data.get("citation", "")
                source = data.get("source", "")
                
                # Check if citation exists exactly in the candidat text
                candidat_text = candidats.get(source)
                
                if candidat_text and citation in candidat_text:
                    valid.append(data)
                else:
                    rejected.append(data)
            except Exception:
                pass

    with open(VALIDATED_FILE, "w", encoding="utf-8") as f:
        for v in valid:
            f.write(json.dumps(v, ensure_ascii=False) + "\n")

    print(f"Valides: {len(valid)}")
    print(f"Rejetés: {len(rejected)}")
    if rejected:
        print("--- Éléments rejetés ---")
        for r in rejected:
            print(f"[{r.get('id', '?')}] Citation: {r.get('citation')}")

if __name__ == "__main__":
    main()
