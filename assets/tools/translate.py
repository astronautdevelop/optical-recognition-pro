# assets/tools/translate.py
import argparse
import os
import pathlib
import sys
import traceback

# Forza UTF-8 su stdout/stderr (necessario su Windows)
try:
    sys.stdout.reconfigure(encoding='utf-8')
    sys.stderr.reconfigure(encoding='utf-8')
except Exception:
    pass

_home = pathlib.Path.home()
_packages_dir = _home / ".local" / "share" / "argos-translate" / "packages"
os.environ.setdefault("ARGOS_PACKAGES_DIR", str(_packages_dir))
os.environ.setdefault("XDG_DATA_HOME", str(_home / ".local" / "share"))
os.environ.setdefault("XDG_CACHE_HOME", str(_home / ".local" / "cache"))
os.environ.setdefault("XDG_CONFIG_HOME", str(_home / ".config"))

try:
    import argostranslate.package
    import argostranslate.translate
except ImportError as e:
    print(f"ERRORE: libreria 'argostranslate' non trovata. Dettaglio: {e}", file=sys.stderr)
    sys.exit(2)


def translate_text(text: str, from_code: str, to_code: str) -> str:
    installed_languages = argostranslate.translate.get_installed_languages()
    from_lang = next((l for l in installed_languages if l.code == from_code), None)
    to_lang = next((l for l in installed_languages if l.code == to_code), None)

    if from_lang is None or to_lang is None:
        available = ", ".join(sorted(l.code for l in installed_languages)) or "(nessuna)"
        raise Exception(
            f"Coppia di lingue non installata: {from_code} -> {to_code}. "
            f"Lingue viste da Python: {available}. "
            f"Esegui: argospm install translate-{from_code}_{to_code}"
        )

    # Tenta la coppia diretta
    try:
        translation = from_lang.get_translation(to_lang)
        if translation is not None:
            return translation.translate(text)
    except Exception:
        pass

    # Fallback: pivot via inglese
    en_lang = next((l for l in installed_languages if l.code == 'en'), None)
    if en_lang is None or from_code == 'en' or to_code == 'en':
        raise Exception(
            f"Coppia di lingue non disponibile e pivot via inglese non possibile: "
            f"{from_code} -> {to_code}"
        )

    t1 = from_lang.get_translation(en_lang)
    t2 = en_lang.get_translation(to_lang)
    if t1 is None or t2 is None:
        raise Exception(
            f"Pivot via inglese incompleto: serve translate-{from_code}_en e translate-en_{to_code}"
        )
    intermediate = t1.translate(text)
    return t2.translate(intermediate)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--text", required=True)
    parser.add_argument("--from", dest="from_code", required=True)
    parser.add_argument("--to", dest="to_code", required=True)
    args = parser.parse_args()

    try:
        result = translate_text(args.text, args.from_code, args.to_code)
        print(result)
    except Exception as e:
        print(f"ERRORE: {e}", file=sys.stderr)
        traceback.print_exc()
        sys.exit(1)