#!/usr/bin/env python3
"""
Riassunto testo offline via sumy (LexRank).
Uso: python summarize.py --text "..." --lang it --sentences 3
"""
import argparse
import sys


def ensure_nltk_data():
    """Scarica punkt_tab se mancante. Silenzioso se offline."""
    try:
        import nltk
        nltk.data.find("tokenizers/punkt_tab")
        return True
    except LookupError:
        pass
    except ImportError:
        print("nltk non installato: pip install nltk", file=sys.stderr)
        return False
    try:
        import nltk
        ok = nltk.download("punkt_tab", quiet=True)
        return bool(ok)
    except Exception:
        return False


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--text", required=True)
    parser.add_argument("--lang", default="it")
    parser.add_argument("--sentences", type=int, default=3)
    args = parser.parse_args()

    try:
        from sumy.parsers.plaintext import PlaintextParser
        from sumy.nlp.tokenizers import Tokenizer
        from sumy.summarizers.lex_rank import LexRankSummarizer
        from sumy.nlp.stemmers import Stemmer
        from sumy.utils import get_stop_words
    except ImportError:
        print("sumy non installato: pip install sumy", file=sys.stderr)
        sys.exit(2)

    if not ensure_nltk_data():
        print(
            "NLTK punkt_tab mancante. Esegui una volta:\n"
            "  python -c \"import nltk; nltk.download('punkt_tab')\"",
            file=sys.stderr,
        )
        sys.exit(3)

    text = args.text.strip()
    if len(text) < 100:
        sys.exit(0)

    lang = args.lang
    supported = {"english", "italian", "french", "german", "spanish",
                 "portuguese", "czech", "slovak", "japanese", "korean"}
    lang_map = {"it": "italian", "en": "english", "fr": "french",
                "de": "german", "es": "spanish", "pt": "portuguese"}
    sumy_lang = lang_map.get(lang.lower(), "english")
    if sumy_lang not in supported:
        sumy_lang = "english"

    try:
        parser_obj = PlaintextParser.from_string(text, Tokenizer(sumy_lang))
        stemmer = Stemmer(sumy_lang)
        summarizer = LexRankSummarizer(stemmer)
        try:
            summarizer.stop_words = get_stop_words(sumy_lang)
        except Exception:
            pass

        summary_sentences = summarizer(parser_obj.document, args.sentences)
        out = " ".join(str(s) for s in summary_sentences).strip()
        print(out)
    except Exception as e:
        print(f"sumy errore: {e}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()