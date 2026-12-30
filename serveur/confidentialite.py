"""Makes the privacy page from docs/textes/confidentialite.md: python3 serveur/confidentialite.py BASE
Reads BASE/site_prive.json, {"nom", "mail"}, never in the repository; writes BASE/site/confidentialite.html. Without them, the page says that they are coming."""
import datetime
import html
import json
import re
import sys
from pathlib import Path

SOURCE = Path(__file__).resolve().parents[1] / "docs/textes/confidentialite.md"
START = "# LA PAGE : tout ce qui suit, et rien d'autre"
MONTHS = "janvier février mars avril mai juin juillet août septembre octobre novembre décembre".split()
PAGE = """<!doctype html>
<html lang="fr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>Confidentialité, Uraviton</title>
<style>
	@font-face { font-family: Vegur; src: url(/compte/vegur_gras.woff2) format("woff2"); font-weight: 700; }
	body { margin: 0; background: #f7edd6; color: #0d1f38; font: 17px/1.55 system-ui, sans-serif; overflow-wrap: break-word; }
	main { max-width: 640px; margin: 0 auto; padding: 24px 20px calc(48px + env(safe-area-inset-bottom)); }
	h1, h2, .retour { font-family: Vegur, system-ui, sans-serif; font-weight: 700; line-height: 1.25; }
	h1 { font-size: 34px; margin: 20px 0 16px; }
	h2 { font-size: 23px; margin: 36px 0 8px; }
	p, ul { margin: 0 0 14px; }
	ul { padding-left: 22px; }
	li { margin-bottom: 8px; }
	a { color: inherit; text-underline-offset: 3px; }
	.retour { display: inline-flex; align-items: center; min-height: 48px; padding: 0 22px; border-radius: 26px; background: #0d1f38; color: #f7edd6; text-decoration: none; }
</style>
</head>
<body><main>
<a class="retour" href="/">Aller au jeu</a>
BODY
</main></body>
</html>
"""


def write_line(text: str) -> str:
    text = re.sub(r" (?=[;:?!»])|(?<=«) ", "\u00a0", html.escape(text, quote=False))  # no sign alone at the start of a line
    text = re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", text)
    return re.sub(r"\[([^\]]+)\]\((https://[^)\s\"]+)\)", r'<a href="\2" rel="noopener">\1</a>', text)


def write_body(text: str) -> str:
    lines, is_list = [], False
    for line in text.splitlines():
        if is_list != line.startswith("- "):
            is_list = not is_list
            lines.append("<ul>" if is_list else "</ul>")
        if is_list:
            lines.append(f"<li>{write_line(line[2:])}</li>")
        elif line.startswith("#"):
            marks, title = line.split(" ", 1)
            lines.append(f"<h{len(marks)}>{write_line(title)}</h{len(marks)}>")
        elif line.strip():
            lines.append(f"<p>{write_line(line)}</p>")
    return "\n".join(lines + ["</ul>"] * is_list)


def fill(text: str, owner: dict[str, str], today: datetime.date) -> str:
    if not owner.get("mail"):
        text = text.replace("Pour une question ou une demande : [MAIL DU JEU].", "L'adresse mail du jeu arrive bientôt, avant l'ouverture aux joueurs.").replace("Écris à [MAIL DU JEU] pour", "Écris-nous pour")
    filled = text.replace("[NOM]", owner.get("nom") or "Le créateur d'Uraviton").replace("[MAIL DU JEU]", owner.get("mail", "")).replace("[DATE]", f"{today.day} {MONTHS[today.month - 1]} {today.year}")
    if left := re.findall(r"\[[A-ZÉ ]{3,}\](?!\()", filled):
        raise ValueError(f"not filled: {left}")
    return filled


def main() -> None:
    base = Path(sys.argv[1])
    private = base / "site_prive.json"
    owner = json.loads(private.read_text()) if private.is_file() else {}
    _, found, text = SOURCE.read_text().partition(START)
    if not found:
        raise ValueError("start of the page not found")
    (base / "site/confidentialite.html").write_text(PAGE.replace("BODY", write_body(fill(text, owner, datetime.date.today()))))


if __name__ == "__main__":
    main()
