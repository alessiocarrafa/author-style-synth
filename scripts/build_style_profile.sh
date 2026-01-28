#!/usr/bin/env bash
# ------------------------------------------------------------
# build_style_profile.sh
# ------------------------------------------------------------
# Usage: ./build_style_profile.sh <markdown_dir> <output_json> [baseline_dir]
# ------------------------------------------------------------
set -euo pipefail

if [[ $# -lt 2 ]]; then
    echo "Usage: $0 <markdown_dir> <output_json> [baseline_dir]" >&2
    exit 1
fi

MD_DIR="$(realpath "$1")"
OUT_JSON="$(realpath "$2")"
BASELINE_DIR="${3:-}" # opzionale

# ---------- 0. dipendenze di sistema ------------------------
command -v pandoc >/dev/null || {
    echo "❌  Pandoc non trovato." >&2
    exit 1
}
command -v python3 >/dev/null || {
    echo "❌  Python3 non trovato." >&2
    exit 1
}

# ---------- 1. virtualenv isolato ---------------------------
WORKDIR="$(mktemp -d)"
python3 -m venv "$WORKDIR/venv"
source "$WORKDIR/venv/bin/activate"
pip -q install --upgrade pip
pip -q install spacy textstat lexicalrichness faststylometry

# scarica il modello italiano di spaCy (prima volta impiega ~1-2 min)
python -m spacy validate | grep -q it_core_news_sm || python -m spacy download it_core_news_sm

# ---------- 2. converte MD ➜ TXT ----------------------------
TXT_DIR="$WORKDIR/txt"
mkdir -p "$TXT_DIR"

shopt -s nullglob
MD_FILES=("$MD_DIR"/*.md)
if [[ ${#MD_FILES[@]} -eq 0 ]]; then
    echo "❌  Nessun Markdown trovato in $MD_DIR" >&2
    exit 1
fi

echo "→ Converto ${#MD_FILES[@]} file Markdown in testo semplice…"
for md in "${MD_FILES[@]}"; do
    base="$(basename "${md%.*}")"
    pandoc "$md" -t plain -o "$TXT_DIR/$base.txt"
done

# ---------- 3. lancia l’analisi Python ----------------------
export TXT_DIR OUT_JSON BASELINE_DIR
python3 - <<'PY'
import os, json, glob, datetime, pathlib, collections, statistics, math, re, sys
import spacy, textstat
from lexicalrichness import LexicalRichness

TXT_DIR      = pathlib.Path(os.environ['TXT_DIR'])
OUT_JSON     = os.environ['OUT_JSON']
BASELINE_DIR = os.environ.get('BASELINE_DIR') or ""

nlp = spacy.load("it_core_news_sm", disable=["ner", "lemmatizer"])
stop_words = nlp.Defaults.stop_words

# ---------------- helper ------------------------------------------------
def gulpease(text):
    """Calcola indice Gulpease manualmente se textstat non lo supporta."""
    letters = sum(ch.isalpha() for ch in text)
    words   = len(text.split())
    sents   = max(1, textstat.sentence_count(text))
    return 89 + (300 * sents - 10 * letters) / max(1, words)

def passive_ratio(doc):
    """Percentuale di frasi in forma passiva (approx)."""
    passive = 0
    for sent in doc.sents:
        if any(tok.dep_ in {"nsubjpass", "aux:pass"} for tok in sent):
            passive += 1
    return passive

# ---------------- aggrega articoli --------------------------------------
all_tokens           = []
all_content_tokens   = []
all_function_tokens  = []
letters_total        = 0
sentence_lengths     = []
passive_sentences    = 0
total_sentences      = 0

txt_paths = list(TXT_DIR.glob("*.txt"))
if not txt_paths:
    print("Nessun .txt trovato", file=sys.stderr); sys.exit(1)

for p in txt_paths:
    text = p.read_text(encoding="utf-8", errors="ignore")
    letters_total += sum(ch.isalpha() for ch in text)
    gulpease_val  = gulpease(text)  # usato solo per debug

    doc = nlp(text)
    tokens = [t for t in doc if t.is_alpha]

    all_tokens.extend(tokens)
    all_content_tokens.extend([t for t in tokens if t.pos_ in {"NOUN","PROPN","VERB","ADJ","ADV"}])
    all_function_tokens.extend([t for t in tokens if t.lower_ in stop_words])

    sentence_lengths.extend([len([t for t in s if t.is_alpha]) for s in doc.sents])
    passive_sentences += passive_ratio(doc)
    total_sentences   += len(list(doc.sents))

# ---------------- metriche globali -------------------------------------
total_tokens = len(all_tokens)
type_token_ratio = len({t.lemma_.lower() for t in all_tokens}) / total_tokens
lexical_density  = len(all_content_tokens) / total_tokens
avg_sent_len     = statistics.mean(sentence_lengths)
passive_voice_ratio = passive_sentences / max(1, total_sentences)

# Indice Gulpease sull’intero corpus
corpus_plain = " ".join(t.text for t in all_tokens)
gulpease_index = gulpease(corpus_plain)

# Top-200 parole funzione (frequenza relativa)
fw_counter = collections.Counter(t.lower_ for t in all_function_tokens)
top_200_fw = fw_counter.most_common(200)
function_words_top200 = {w: round(c / total_tokens, 4) for w, c in top_200_fw}

# ---------------- Burrows Δ (opzionale) ---------------------------------
burrows_delta = None
if BASELINE_DIR:
    try:
        from faststylometry import Stylometry
        target_files   = [str(p) for p in txt_paths]
        baseline_files = [str(p) for p in pathlib.Path(BASELINE_DIR).glob("*.txt")]
        if baseline_files:
            stylo = Stylometry(samples=[*target_files, *baseline_files],
                               labels = ["target"]*len(target_files) + ["base"]*len(baseline_files),
                               lang="it", ngram_size=1, features="words")
            # Δ medio tra target e baseline
            dists = stylo.burrows_delta_matrix()
            # distanza tra primi gruppi (semplificazione: media)
            burrows_delta = round(dists[0:len(target_files), len(target_files):].mean(), 3)
    except ImportError:
        pass  # faststylometry non presente (non dovrebbe accadere)

# ---------------- JSON finale -------------------------------------------
profile = {
    "metadata": {
        "author_id": "AUTO_DA_GENERARE",
        "language": "it",
        "created_at": datetime.date.today().isoformat()
    },
    "target_reader": {
        "age_range": "TODO",
        "education_level": "TODO",
        "segment": "TODO"
    },
    "readability": {
        "gulpease_target": [round(gulpease_index, 1)],
        "avg_sentence_length_max": round(avg_sent_len, 1),
        "iso_24495_compliant": False   # da validare manualmente
    },
    "tone_of_voice": {
        "funny_serious":    2,
        "formal_casual":    2,
        "respectful_irreverent": 2,
        "enthusiastic_matter_of_fact": 2,
        "summary": "TODO (valutazione umana)"
    },
    "stylometry": {
        "burrows_delta_vs_collection": burrows_delta,
        "type_token_ratio": round(type_token_ratio, 3),
        "lexical_density":  round(lexical_density, 3),
        "passive_voice_ratio": round(passive_voice_ratio, 3),
        "function_words_top200": function_words_top200,
        "domain_terminology": []  # richiede domain-specific tagging
    },
    "typography_preferences": {
        "quotation_marks": "« »",
        "dash_style": "–",
        "lists": "TODO",
        "emphasis": "corsivo",
        "foreign_words": "corsivo"
    },
    "markup_guidelines": {
        "tei_p5": {
            "rend": {
                "emph": "italic",
                "foreign": "italic",
                "quote": "guillemets"
            }
        }
    }
}

with open(OUT_JSON, "w", encoding="utf-8") as f:
    json.dump(profile, f, ensure_ascii=False, indent=2)

print(f"✅  Profilo creato in {OUT_JSON}")
PY

# ---------- 4. cleanup / info -------------------------------------------
echo "JSON pronto ➜ $OUT_JSON"

# Mantieni l’ambiente virtuale per debug?
# rm -rf "$WORKDIR"
