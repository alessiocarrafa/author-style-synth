# Style Synth - Style Profile Builder

Analyzes Italian Markdown articles and generates a stylistic profile with readability metrics, stylometry, and vocabulary analysis.

## 🚀 Quick Start

```bash
./docker-build-run.sh
```

Results in `./output/profile.json`

**Custom directories:**
```bash
./docker-build-run.sh my_articles my_output
```

---

## 📁 Project Structure

```
style-synth/
├── docker-build-run.sh     # Main entry point (builds & runs container)
├── Dockerfile              # Container configuration
├── articles/               # Input markdown files
├── output/                 # Generated profile.json
├── scripts/
│   ├── build_style_profile.sh    # Core analysis logic (runs in container)
│   └── entrypoint.sh             # Container entrypoint (runs in container)
└── README.md
```



```
articles/
├── article_1.md
├── article_2.md
└── ...
```

Files must be `.md`, UTF-8 encoded, with Italian text.

### Example

```markdown
# Article Title

This is the introduction paragraph.

## Section

- Point 1
- Point 2

Conclusion.
```

---

## 📤 Output: profile.json

Complete JSON profile with style analysis.

```json
{
  "metadata": {
    "author_id": "string",
    "language": "it",
    "created_at": "YYYY-MM-DD",
    "total_articles": "number",
    "total_tokens": "number",
    "total_words": "number"
  },
  
  "target_reader": {
    "age_range": "string",
    "education_level": "string",
    "segment": "string"
  },
  
  "readability": {
    "gulpease_target": [number],
    "avg_sentence_length_max": number,
    "iso_24495_compliant": boolean,
    "flesch_kincaid": number
  },
  
  "tone_of_voice": {
    "funny_serious": number (1-5),
    "formal_casual": number (1-5),
    "respectful_irreverent": number (1-5),
    "enthusiastic_matter_of_fact": number (1-5),
    "summary": "string"
  },
  
  "stylometry": {
    "burrows_delta_vs_collection": number | null,
    "type_token_ratio": number,
    "lexical_density": number,
    "passive_voice_ratio": number,
    "function_words_top200": {
      "word_1": number,
      "word_2": number,
      "...": "..."
    }
  },
  
  "vocabulary": {
    "unique_words": number,
    "avg_word_length": number,
    "word_frequency_distribution": {
      "frequent_word": number,
      "...": "..."
    }
  },
  
  "syntax_patterns": {
    "avg_sentence_length": number,
    "sentence_length_distribution": {
      "very_short (0-10)": number,
      "short (11-20)": number,
      "medium (21-35)": number,
      "long (36+)": number
    },
    "avg_clause_length": number
  }
}
```

### Field Descriptions

**Metadata**: author_id, language (it), created_at, total_articles, total_words

**Target Reader**: age_range, education_level, segment

**Readability**: 
- `gulpease_target`: 0-100 (0-10=graduates, 11-20=middle school, 21+=elementary)
- `flesch_kincaid`: US grade level
- `avg_sentence_length_max`: max avg sentence length

**Tone of Voice** (1-5 scale):
- `funny_serious`: 1=serious, 5=funny
- `formal_casual`: 1=formal, 5=casual
- `respectful_irreverent`: 1=respectful, 5=irreverent
- `enthusiastic_matter_of_fact`: 1=enthusiastic, 5=neutral
- `summary`: text description

**Stylometry**:
- `type_token_ratio`: vocabulary variety (>0.6=rich, <0.4=repetitive)
- `lexical_density`: % content words (>0.65=formal, <0.5=narrative)
- `passive_voice_ratio`: % passive sentences (<0.1=active, >0.2=passive)
- `function_words_top200`: frequencies of 200 most common words

**Vocabulary**:
- `unique_words`: distinct word count
- `avg_word_length`: average word length (chars)
- `word_frequency_distribution`: most common words

**Syntax**:
- `avg_sentence_length`: average sentence length (words)
- `sentence_length_distribution`: % by length category
- `avg_clause_length`: average clause length

---

## � Interpretation Guide

| Metric | Low | Medium | High |
|--------|-----|--------|------|
| **Passive Voice** | <0.1 (active) | 0.1-0.2 (balanced) | >0.2 (passive) |
| **TTR** | <0.4 (repetitive) | 0.4-0.6 (moderate) | >0.6 (rich) |
| **Lexical Density** | <0.5 (narrative) | 0.5-0.65 (balanced) | >0.65 (formal) |

---

## 🐳 Docker

Everything runs in container - no local dependencies needed.

**Requirements**: Docker installed

**Performance**: 
- First run: ~2-3 min (builds image)
- Subsequent runs: ~30-60 sec (uses cache)

**Troubleshooting**:
- Docker not found: `curl -fsSL https://get.docker.com | sh`
- Permission denied: `chmod +x docker-build-run.sh`
- Files not found: Verify files in `./articles/` with `.md` extension

---

**Language**: Italian | **Updated**: 2025-01-28