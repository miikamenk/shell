#!/usr/bin/env python3
"""Generates assets/emoji.json for the picker's emoji tab.

Inputs:
  emoji-test.txt from https://unicode.org/Public/emoji/latest/emoji-test.txt
  an optional keyword list, one "<emoji> <name and keywords...>" per line
  (the format used by fuzzel emoji scripts), merged into the search terms

Output is a compact JSON object:
  { "groups": [name, ...],
    "emojis": [[emoji, name, keywords, groupIndex, [5 skin tone variants]?], ...],
    "kaomoji": [[text, keywords], ...],
    "symbols": [[text, name], ...] }

Usage: gen-emoji.py emoji-test.txt [keywords.txt] [--max-version 16.0]
"""

import argparse
import json
import re
from pathlib import Path

TONES = ["light skin tone", "medium-light skin tone", "medium skin tone", "medium-dark skin tone", "dark skin tone"]
SKIPPED_GROUPS = {"Component"}

KAOMOJI = [
    ("¯\\_(ツ)_/¯", "shrug whatever"),
    ("(╯°□°)╯︵ ┻━┻", "table flip angry rage"),
    ("┬─┬ノ( º _ ºノ)", "table unflip calm"),
    ("( ͡° ͜ʖ ͡°)", "lenny face smirk"),
    ("ಠ_ಠ", "disapproval look stare"),
    ("(ง'̀-'́)ง", "fight ready"),
    ("ʕ•ᴥ•ʔ", "bear cute"),
    ("(づ｡◕‿‿◕｡)づ", "hug cuddle"),
    ("(っ˘ڡ˘ς)", "yummy delicious"),
    ("(◕‿◕✿)", "flower happy cute"),
    ("(＾▽＾)", "happy smile"),
    ("(≧◡≦)", "happy blush"),
    ("(^_^;)", "nervous sweat"),
    ("(；一_一)", "annoyed"),
    ("(T_T)", "cry sad tears"),
    ("(ಥ﹏ಥ)", "cry sob"),
    ("(°ロ°) !", "surprised shock"),
    ("(⊙_⊙)", "stare wide eyes"),
    ("(¬‿¬)", "smug sly"),
    ("(•_•) ( •_•)>⌐■-■ (⌐■_■)", "deal with it sunglasses cool"),
    ("ヽ(°〇°)ﾉ", "panic excited"),
    ("ヾ(⌐■_■)ノ♪", "dance music cool"),
    ("(ﾉ◕ヮ◕)ﾉ*:･ﾟ✧", "sparkle magic excited"),
    ("(*^‿^*)", "blush happy"),
    ("(￣ー￣)", "smug satisfied"),
    ("(╥_╥)", "sad cry"),
    ("( ˘▽˘)っ♨", "tea coffee warm"),
    ("(ᵔᴥᵔ)", "dog cute"),
    ("ฅ^•ﻌ•^ฅ", "cat paws cute"),
    ("(=^･ω･^=)", "cat"),
    ("(ㆆ _ ㆆ)", "suspicious"),
    ("(＃`Д´)", "angry mad"),
    ("(ノಠ益ಠ)ノ", "rage furious"),
    ("(¬_¬\")", "side eye unimpressed"),
    ("(・_・ヾ", "confused scratch"),
    ("(⁄ ⁄•⁄ω⁄•⁄ ⁄)", "embarrassed shy"),
    ("(￢_￢)", "doubt"),
    ("(o^▽^o)", "cheerful"),
    ("٩(◕‿◕)۶", "yay celebrate"),
    ("\\(^o^)/", "yay cheer hooray"),
    ("(´・ω・`)", "sad worried"),
    ("(￣o￣) zzZZ", "sleep tired"),
    ("(っ◔◡◔)っ ♥", "love heart give"),
    ("♥‿♥", "love eyes"),
    ("(◠‿◠✿)", "content"),
    ("(°ー°〃)", "hmm thinking"),
    ("(⌐■_■)", "cool sunglasses"),
    ("(☞ﾟヮﾟ)☞", "point finger guns"),
    ("☜(ﾟヮﾟ☜)", "point finger guns"),
    ("ᕕ( ᐛ )ᕗ", "walk happy go"),
    ("ᕦ(ò_óˇ)ᕤ", "strong flex muscle"),
    ("(ʘ‿ʘ)", "creepy smile"),
    ("༼ つ ◕_◕ ༽つ", "give gimme"),
    ("(ﾉ´ヮ`)ﾉ*: ･ﾟ", "joy magic"),
]

SYMBOLS = [
    ("→", "rightwards arrow"), ("←", "leftwards arrow"), ("↑", "upwards arrow"), ("↓", "downwards arrow"),
    ("↔", "left right arrow"), ("↕", "up down arrow"), ("⇒", "rightwards double arrow implies"), ("⇐", "leftwards double arrow"),
    ("⇔", "left right double arrow iff"), ("↵", "return enter"), ("⏎", "return symbol"), ("⌘", "command key"),
    ("⌥", "option key alt"), ("⇧", "shift key"), ("⌃", "control key ctrl"), ("⌫", "backspace erase"),
    ("⎋", "escape key"), ("⇥", "tab key"), ("✓", "check mark tick"), ("✗", "ballot x cross"),
    ("•", "bullet"), ("·", "middle dot interpunct"), ("…", "ellipsis"), ("—", "em dash"),
    ("–", "en dash"), ("°", "degree"), ("±", "plus minus"), ("×", "multiplication times"),
    ("÷", "division"), ("≈", "approximately equal"), ("≠", "not equal"), ("≤", "less than or equal"),
    ("≥", "greater than or equal"), ("∞", "infinity"), ("√", "square root"), ("∑", "summation sigma"),
    ("∏", "product pi"), ("∫", "integral"), ("∂", "partial derivative"), ("∆", "delta increment"),
    ("∇", "nabla"), ("∈", "element of"), ("∉", "not element of"), ("∀", "for all"),
    ("∃", "there exists"), ("∅", "empty set"), ("∩", "intersection"), ("∪", "union"),
    ("⊂", "subset"), ("⊃", "superset"), ("¬", "not negation"), ("∧", "logical and"),
    ("∨", "logical or"), ("⊕", "xor circled plus"), ("π", "pi"), ("α", "alpha"),
    ("β", "beta"), ("γ", "gamma"), ("δ", "delta"), ("ε", "epsilon"),
    ("θ", "theta"), ("λ", "lambda"), ("μ", "mu micro"), ("σ", "sigma"),
    ("τ", "tau"), ("φ", "phi"), ("ω", "omega"), ("Ω", "ohm omega capital"),
    ("€", "euro currency"), ("£", "pound sterling currency"), ("¥", "yen yuan currency"), ("₹", "rupee currency"),
    ("₽", "ruble currency"), ("₿", "bitcoin currency"), ("¢", "cent currency"), ("©", "copyright"),
    ("®", "registered"), ("™", "trademark"), ("§", "section"), ("¶", "pilcrow paragraph"),
    ("†", "dagger"), ("‡", "double dagger"), ("※", "reference mark"), ("‰", "per mille"),
    ("½", "one half"), ("⅓", "one third"), ("¼", "one quarter"), ("¾", "three quarters"),
    ("²", "superscript two squared"), ("³", "superscript three cubed"), ("¹", "superscript one"), ("ⁿ", "superscript n"),
    ("«", "left guillemet quote"), ("»", "right guillemet quote"), ("„", "low double quote"), ("“", "left double quote"),
    ("”", "right double quote"), ("‘", "left single quote"), ("’", "right single quote apostrophe"), ("‽", "interrobang"),
    ("★", "black star"), ("☆", "white star"), ("♠", "spade suit"), ("♣", "club suit"),
    ("♥", "heart suit"), ("♦", "diamond suit"), ("♪", "eighth note music"), ("♫", "beamed notes music"),
    ("☀", "sun"), ("☁", "cloud"), ("☂", "umbrella"), ("☃", "snowman"),
    ("⚡", "high voltage lightning"), ("☎", "telephone"), ("✉", "envelope mail"), ("✎", "pencil"),
    ("✂", "scissors"), ("⌛", "hourglass"), ("⌚", "watch"), ("⚙", "gear settings"),
    ("■", "black square"), ("□", "white square"), ("▲", "black up triangle"), ("▼", "black down triangle"),
    ("◆", "black diamond"), ("◇", "white diamond"), ("●", "black circle"), ("○", "white circle"),
    ("─", "box horizontal"), ("│", "box vertical"), ("┌", "box down right"), ("┐", "box down left"),
    ("└", "box up right"), ("┘", "box up left"), ("├", "box vertical right"), ("┤", "box vertical left"),
    ("┬", "box down horizontal"), ("┴", "box up horizontal"), ("┼", "box cross"), ("█", "full block"),
    ("░", "light shade"), ("▒", "medium shade"), ("▓", "dark shade"), ("⠿", "braille all dots"),
]


def parse_tests(path: Path, max_version: float):
    groups, emojis, by_name = [], [], {}
    group = None
    line_re = re.compile(r"^([0-9A-F ]+?)\s*; fully-qualified\s*# (\S+) E(\d+\.\d+) (.+)$")

    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith("# group: "):
            group = line[len("# group: "):]
            if group not in SKIPPED_GROUPS:
                groups.append(group)
            continue
        m = line_re.match(line)
        if not m or group in SKIPPED_GROUPS or float(m.group(3)) > max_version:
            continue

        emoji, name = m.group(2), m.group(4)
        base, _, tone = name.partition(": ")
        if tone in TONES:
            entry = by_name.get(base)
            if entry is not None:
                entry.setdefault("tones", [None] * 5)[TONES.index(tone)] = emoji
            continue
        if tone:
            continue  # Mixed tones for multi-person emojis

        entry = {"e": emoji, "n": name, "g": groups.index(group)}
        by_name[name] = entry
        emojis.append(entry)

    return groups, emojis


def parse_keywords(path: Path):
    keywords = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        emoji, _, words = line.partition(" ")
        if emoji and words:
            keywords[emoji.replace("\ufe0f", "")] = words
    return keywords


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("tests", type=Path)
    parser.add_argument("keywords", type=Path, nargs="?")
    parser.add_argument("--max-version", type=float, default=16.0)
    parser.add_argument("-o", "--output", type=Path, default=Path(__file__).parent.parent / "assets" / "emoji.json")
    args = parser.parse_args()

    groups, emojis = parse_tests(args.tests, args.max_version)
    keywords = parse_keywords(args.keywords) if args.keywords else {}

    out = []
    for e in emojis:
        extra = keywords.get(e["e"].replace("\ufe0f", ""), "")
        # The keyword list starts with the name, so drop words already in it
        name_words = set(e["n"].lower().split())
        kw = " ".join(w for w in extra.split() if w.lower() not in name_words)
        row = [e["e"], e["n"], kw, e["g"]]
        tones = e.get("tones")
        if tones and all(tones):
            row.append(tones)
        out.append(row)

    data = {
        "groups": groups,
        "emojis": out,
        "kaomoji": [list(k) for k in KAOMOJI],
        "symbols": [list(s) for s in SYMBOLS],
    }
    args.output.write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")) + "\n", encoding="utf-8")
    print(f"Wrote {len(out)} emojis in {len(groups)} groups to {args.output}")


if __name__ == "__main__":
    main()
