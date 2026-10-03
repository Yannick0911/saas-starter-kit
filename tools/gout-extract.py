#!/usr/bin/env python3
import os
import json
import re
import glob

OUTPUT_FILE = os.path.expanduser("~/dev/references-maison/gout/candidats.jsonl")
AGY_TRANSCRIPTS = os.path.expanduser("~/.gemini/antigravity-ide/brain/*/.system_generated/logs/transcript.jsonl")
CLAUDE_PROJECTS = os.path.expanduser("~/.claude/projects/")

KEYWORDS = [
    "couleur", "police", "scroll", "animation", "effet", "section", "image",
    "trop", "pas assez", "vire", "enlève", "enleve", "rajoute", "ralentis",
    "accélère", "accelere", "moche", "beau", "j'aime", "j'aime pas", "filtre",
    "sombre", "clair", "rapide", "lent", "design", "layout", "mouvement"
]

SECRET_PATTERNS = [
    re.compile(r"sk-[a-zA-Z0-9_-]{20,}"),
    re.compile(r"AIza[0-9A-Za-z-_]{35}"),
    re.compile(r"ghp_[a-zA-Z0-9]{36}"),
    re.compile(r"(?i)bearer\s+[a-zA-Z0-9\-_\.]+"),
    re.compile(r"(?i)token[=:]\s*[a-zA-Z0-9\-_\.]+"),
    re.compile(r"(?i)key[=:]\s*[a-zA-Z0-9\-_\.]+")
]

def mask_secrets(text):
    for pattern in SECRET_PATTERNS:
        text = pattern.sub("[MASQUÉ]", text)
    return text

def has_design_keyword(text):
    text_lower = text.lower()
    return any(k in text_lower for k in KEYWORDS)

def process_antigravity():
    results = []
    for path in glob.glob(AGY_TRANSCRIPTS):
        try:
            with open(path, "r", encoding="utf-8") as f:
                for line in f:
                    data = json.loads(line)
                    if data.get("type") == "USER_INPUT":
                        content = data.get("content", "")
                        if has_design_keyword(content):
                            # extract <USER_REQUEST> if it exists
                            req_match = re.search(r"<USER_REQUEST>(.*?)</USER_REQUEST>", content, re.DOTALL)
                            msg_text = req_match.group(1).strip() if req_match else content.strip()
                            masked = mask_secrets(msg_text)
                            results.append({
                                "date": data.get("created_at", ""),
                                "projet": "Antigravity Session",
                                "source": f"{path} (step {data.get('step_index')})",
                                "texte": masked,
                                "longueur": len(masked)
                            })
        except Exception as e:
            print(f"Error reading {path}: {e}")
    return results

def process_claude():
    results = []
    # Project names we care about
    valid_projects = ["akoula", "koffi", "saakan", "alfira", "texas", "estheti", "soutrafood"]
    
    if not os.path.isdir(CLAUDE_PROJECTS):
        return results

    # Search Claude logs if available, Claude Code structure: ~/.claude/projects/.../messages.json
    for root, dirs, files in os.walk(CLAUDE_PROJECTS):
        # Determine project name loosely based on path
        lower_path = root.lower()
        if not any(vp in lower_path for vp in valid_projects):
            continue
            
        for file in files:
            if file.endswith(".json"):
                path = os.path.join(root, file)
                try:
                    with open(path, "r", encoding="utf-8") as f:
                        data = json.load(f)
                        if isinstance(data, list):
                            for idx, msg in enumerate(data):
                                if isinstance(msg, dict) and msg.get("role") == "user":
                                    content = str(msg.get("content", ""))
                                    if has_design_keyword(content):
                                        masked = mask_secrets(content)
                                        results.append({
                                            "date": msg.get("created_at", ""),
                                            "projet": os.path.basename(root),
                                            "source": f"{path} (msg {idx})",
                                            "texte": masked,
                                            "longueur": len(masked)
                                        })
                except Exception:
                    pass
    return results

def main():
    import sys
    os.makedirs(os.path.dirname(OUTPUT_FILE), exist_ok=True)
    
    if len(sys.argv) > 1:
        test_file = sys.argv[1]
        with open(test_file, "r", encoding="utf-8") as f:
            content = f.read()
        masked = mask_secrets(content)
        print(f"Entrée:\n{content}")
        print(f"Sortie:\n{masked}")
        return

    agy_results = process_antigravity()
    claude_results = process_claude()
    
    all_results = agy_results + claude_results
    
    # Sort deterministically
    all_results.sort(key=lambda x: (x["date"], x["source"]))
    
    with open(OUTPUT_FILE, "w", encoding="utf-8") as f:
        for r in all_results:
            f.write(json.dumps(r, ensure_ascii=False) + "\n")
            
    print(f"Extraction terminée. {len(all_results)} résultats écrits dans {OUTPUT_FILE}.")

if __name__ == "__main__":
    main()
