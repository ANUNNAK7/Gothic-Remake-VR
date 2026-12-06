"""Messages shared by the Windows setup and installed launcher."""
import os
from pathlib import Path


LANGUAGES = ("en", "ru", "de", "pl", "es")
with Path(__file__).with_name("player_languages.tsv").open(encoding="utf-8") as catalog:
    _messages = {}
    for row in catalog:
        key, *translations = row.rstrip("\r\n").split("\t")
        _messages[key] = translations


def text(key, *args):
    language = os.environ.get("GOTHICVR_UI_LANGUAGE", "en")
    index = LANGUAGES.index(language) if language in LANGUAGES else 0
    return _messages[key][index].format(*args)
