# assets/tools/zim_creator.py
import argparse
import pathlib
import sys
import traceback

try:
    from libzim.writer import Creator, Item, StringProvider, FileProvider, Hint
except ImportError as e:
    print(f"ERRORE: libreria 'libzim' non trovata. Dettaglio: {e}", file=sys.stderr)
    sys.exit(2)


class FileItem(Item):
    """Item basato su un file locale o su una stringa in memoria."""

    def __init__(self, path, title, mimetype, content=None, fpath=None):
        super().__init__()
        self._path = path
        self._title = title
        self._mimetype = mimetype
        self._content = content
        self._fpath = fpath

    def get_path(self):
        return self._path

    def get_title(self):
        return self._title

    def get_mimetype(self):
        return self._mimetype

    def get_contentprovider(self):
        if self._fpath is not None:
            return FileProvider(self._fpath)
        return StringProvider(self._content)

    def get_hints(self):
        if self._mimetype == "text/html":
            return {Hint.FRONT_ARTICLE: True}
        return {}


def _find_mainpath(input_path: pathlib.Path) -> str:
    """Trova il mainpath corretto del ZIM.

    Priorità:
      1. 'index.html' (standard)
      2. '*_index.html' (convenzione HtmlBuilder: {baseName}_index.html)
      3. primo *.html trovato
      4. 'index.html' come fallback (errore visibile in kiwix)
    """
    direct = input_path / "index.html"
    if direct.is_file():
        return "index.html"

    for candidate in sorted(input_path.glob("*_index.html")):
        if candidate.is_file():
            return candidate.relative_to(input_path).as_posix()

    html_files = sorted(input_path.glob("*.html"))
    if html_files:
        return html_files[0].relative_to(input_path).as_posix()

    return "index.html"


def create_zim(input_dir: str, output_path: str, title: str, language: str = "ita"):
    input_path = pathlib.Path(input_dir)
    if not input_path.exists():
        print(f"ERRORE: la cartella di input non esiste: {input_dir}", file=sys.stderr)
        sys.exit(3)

    mainpath = _find_mainpath(input_path)
    print(f"ZIM mainpath: {mainpath}")

    added = 0
    with Creator(pathlib.Path(output_path)).config_indexing(True, language) as creator:
        creator.set_mainpath(mainpath)
        creator.add_metadata("Title", title.encode("utf-8"))
        creator.add_metadata("Language", language.encode("utf-8"))
        creator.add_metadata("Creator", b"Kiwix Scanner MVP")

        for file_path in input_path.rglob("*"):
            if not file_path.is_file():
                continue
            rel_path = file_path.relative_to(input_path).as_posix()
            suffix = file_path.suffix.lower()

            if suffix == ".html":
                content = file_path.read_text(encoding="utf-8")
                creator.add_item(FileItem(
                    path=rel_path,
                    title=file_path.stem,
                    mimetype="text/html",
                    content=content,
                ))
                added += 1
            elif suffix in (".png", ".jpg", ".jpeg", ".gif", ".webp", ".svg"):
                mime = "image/svg+xml" if suffix == ".svg" else f"image/{suffix[1:]}"
                creator.add_item(FileItem(
                    path=rel_path,
                    title=file_path.name,
                    mimetype=mime,
                    fpath=str(file_path),
                ))
                added += 1

    print(f"ZIM creato correttamente: {output_path} ({added} file inclusi)")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", required=True)
    parser.add_argument("--output", required=True)
    parser.add_argument("--title", required=True)
    parser.add_argument("--lang", default="ita")
    args = parser.parse_args()

    try:
        create_zim(args.input, args.output, args.title, args.lang)
    except SystemExit:
        raise
    except Exception:
        print("ERRORE durante la creazione dello ZIM:", file=sys.stderr)
        traceback.print_exc()
        sys.exit(1)