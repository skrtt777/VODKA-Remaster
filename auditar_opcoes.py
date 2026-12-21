"""Conferência offline do catálogo do Dimas Vodka (Python 3.10+, biblioteca padrão).

Lê apenas o modelo de fábrica, o JSON e, quando presente, o código do motor.
Reconhece a sintaxe das tabelas deste fork. Uma estrutura desconhecida gera
erro em vez de passar como opção compatível. Não executa o jogo.
"""
from __future__ import annotations

import argparse
import csv
from collections import Counter
import json
import re
import sys
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parent
GENERAL = {"display_mode", "frame_rate", "upscaler", "upscaler_mode", "frame_generation", "frame_generator"}
GROUPS = ("Imagem", "Tecnologia gráfica", "Mundo", "Controles e painel", "Experimentais")
GAME = Path("crates/larp-game/src/settings.rs")
HLE = Path("crates/larp-hle/src/settings.rs")
BEGIN = "<!-- inicio-opcoes-geradas -->"
END = "<!-- fim-opcoes-geradas -->"


@dataclass(frozen=True)
class Entry:
    values: list[str]
    when: str
    untested: bool
    target: str = ""
    initial: str = ""
    about: str = ""

    def restart(self, key: str) -> bool:
        # Opt::when in this fork defers all frame resets and texture_detail.
        return self.when in {"Start", "Reset"} or key == "texture_detail"


def require(condition, message: str):
    if not condition:
        raise ValueError(message)


def read(path: Path) -> str:
    return path.read_text(encoding="utf-8-sig")


def unique(pairs):
    result = {}
    for key, value in pairs:
        require(key not in result, f"Chave repetida: {key}")
        result[key] = value
    return result


def expand_values(text: str) -> list[str]:
    values = []
    for item in text.split(", "):
        number_range = re.fullmatch(r"(\d+) to (\d+)", item)
        if number_range:
            start, end = map(int, number_range.groups())
            require(start <= end <= start + 1000, f"Intervalo inválido no INI: {item}")
            values.extend(str(n) for n in range(start, end + 1))
        else:
            values.append(item)
    require(values[0] == "default" and len(values) > 1 and len(set(values)) == len(values),
            f"Valores ausentes ou repetidos no INI: {text}")
    return values


def parse_ini(text: str) -> dict[str, Entry]:
    rows = []
    section = None
    lines = text.splitlines()
    for i, line in enumerate(lines):
        line = line.strip()
        if not line or line.startswith(";"):
            continue
        if line in {"[picture]", "[untested]"}:
            section = line
            continue
        assignment = re.fullmatch(r"(\w+)\s*=\s*(.+)", line)
        require(assignment and section and i > 0, f"Entrada inesperada no INI, linha {i+1}")
        key, initial = assignment.groups()
        rule = re.fullmatch(r"; Values: (.+?)\. Takes effect at (once|the next start)(.*)", lines[i - 1].strip())
        require(rule, f"{key}: declaração de valores ausente ou inválida no INI")
        when = "Start" if rule[2] == "the next start" else "Reset" if "resources again" in rule[3] else "Now"
        values = expand_values(rule[1])
        require(initial in values, f"{key}: valor de fábrica inválido no INI ({initial})")
        rows.append((key, Entry(values, when, section == "[untested]", initial=initial)))
    return unique(rows)


def rust_values(expr: str, constants: dict[str, list[str]]) -> list[str]:
    expr = expr.strip()
    if expr in constants:
        return constants[expr]
    if expr.startswith(("numbers![", "percentages!(")):
        suffix = "%" if expr.startswith("percentages!") else ""
        numbers = expr[expr.index("!") + 2:-1].strip().rstrip(",").strip()
        require(re.fullmatch(r"\d+(?:\s*,\s*\d+)*", numbers), f"Lista Rust desconhecida: {expr[:70]}")
        values = [n.strip() + suffix for n in numbers.split(",")]
    else:
        values = re.findall(r'(?:\bc\(|Choice\s*\{\s*text:\s*)"([^"]+)"', expr)
        require(expr.startswith("&[") and len(values) == len(re.findall(r"\bc\(|\bChoice\s*\{", expr)),
                f"Formato de lista Rust desconhecido: {expr[:70]}")
    require(values and len(set(values)) == len(values), f"Lista Rust vazia ou duplicada: {expr[:70]}")
    return values


def rust_rows(source: str, table: str):
    constants = {}
    for name, expr in re.findall(r"const (\w+): &\[Choice\] = (.*?);", source, re.S):
        constants[name] = rust_values(expr, constants)
    section = re.search(rf"const {table}: &\[Setting\] = &\[(.*?)\n\];", source, re.S)
    require(section, f"Tabela Rust ausente: {table}")
    body = re.sub(r"(?m)^\s*//[^\n]*$", "", section[1])
    entries = re.findall(r"(?ms)^    Setting \{\s*(.*?)\n    \},", body)
    require(len(entries) == body.count("Setting {"), f"Revisar formato de Setting em {table}")
    for item in entries:
        key = re.search(r'key:\s*"(\w+)"', item)
        target = re.search(r"target:\s*(?:Target::(\w+)|(field)\()", item)
        page = re.search(r"page:\s*Page::(Picture|Untested)", item)
        choices = re.search(r"choices:\s*(.*?),\s*when:\s*When::(Now|Start|Reset)\b", item, re.S)
        about = re.search(r'about:\s*"([^"]*)"', item)
        require(key and target and page and choices and about, f"Declaração Rust incompleta: {item[:70]}")
        values = rust_values(choices[1], constants)
        dest = target[1] or "Field"
        if dest != "OutputSize":
            values = ["default", *values]
        yield key[1], Entry(values, choices[2], page[1] == "Untested", dest, about=about[1])
    untested = re.findall(
        r'untested\("(\w+)",\s*"[^"]*",\s*"([^"]*)",\s*0x[\da-fA-F]+,\s*Kind::\w+,\s*'
        r'(.+?),\s*When::(Now|Start|Reset)\b', body,
    )
    require(len(untested) == body.count("untested("), "Revisar sintaxe da tabela untested")
    for key, about, choices, when in untested:
        yield key, Entry(["default", *rust_values(choices, constants)], when, True, "Field", about=about)


def read_runtime(upstream: Path) -> dict[str, Entry]:
    game = read(upstream / GAME)
    hle = read(upstream / HLE)
    settings = (upstream / HLE).with_suffix("")
    panels = read(settings / "panels.rs")
    bridge = read(settings / "menu/remaster.rs")
    change = read(settings / "menu/change.rs")
    # Require the Dimas patch. An untouched upstream checkout has different restart semantics.
    for source, patterns in (
        (game, ["Target::Field { .. } | Target::OutputSize { .. } | Target::DrawScale => true",
                "matches!(self.target, Target::OutputSize { .. })"]),
        (hle, ["SETTINGS.iter().chain(panels::EXTRA)", "fn parse(s: &Setting",
               "match parse(o.def, e.value)", "c.text.eq_ignore_ascii_case(value)",
               "ours(o.def, o.written())", "menu::remaster::start(path.clone())",
               'matches!(self.def.when, When::Reset) || self.def.key == "texture_detail"',
               "return When::Start(", "!live && self.def.target.in_block()",
               "put(block, o.def.target, v)", "apply_draw_scale(block, &s.opts, Some(scale))"]),
        (bridge, ["parse(opt.def, &text)", "change::dispatch(", "opt.env.is_some()", "opt.def.at_launch()"]),
        (change, ["let when = opt.when(s.live);", "if dimas_profile_change(def.target, when)",
                  "DIMAS_SETTINGS_V1 live_profile_changed=1", "match when {", "ours(def,",
                  "opt.queued = Some(to)", "When::Start(why)"]),
    ):
        for pattern in patterns:
            require(pattern in source, f"Revisar a aplicação das opções no motor com remaster.patch: {pattern}")
    rows = unique([*rust_rows(game, "SETTINGS"), *rust_rows(panels, "EXTRA")])
    apply = hle.split("fn ours(def:", 1)[-1].split("fn ours_status", 1)[0]
    for key, option in rows.items():
        if option.target == "OutputSize":
            require(key == "resolution" and option.when == "Start", f"{key}: resolução inesperada")
        elif option.target == "PanelScale":
            require(f'"{key}" => overlay::ask_' in panels, f"{key}: destino de painel ausente")
        elif option.target not in {"Field", "DrawScale"}:
            require(re.search(rf"Target::{option.target}\b(?:\([^)]*\))? =>", apply),
                    f"{key}: aplicação de Target::{option.target} ausente")
    require("resolution" in rows and rows["resolution"].target == "OutputSize",
            "Falta a resolução de inicialização no motor")
    return rows


def compare_keys(expected, observed, area: str):
    missing = sorted(set(expected) - set(observed))
    extra = sorted(set(observed) - set(expected))
    require(not missing and not extra, f"{area} • ausentes {missing} • extras {extra}")


def audit(options: dict, ini: dict[str, Entry], runtime: dict[str, Entry] | None) -> list[str]:
    require(isinstance(options, dict), "O catálogo precisa ser um objeto JSON")
    compare_keys(set(options) | GENERAL, ini, "Modelo INI em relação ao painel")
    require(not set(options).intersection(GENERAL), "Opção geral repetida no catálogo avançado")
    require(len(options) == 122, f"Esperadas 122 opções, encontradas {len(options)}")
    if runtime is not None:
        compare_keys(set(ini) | {"resolution"}, runtime, "Motor em relação ao INI")
    errors = []
    for key, model in ini.items():
        if runtime is not None:
            rust = runtime[key]
            if model.values != rust.values:
                errors.append(f"{key}: valores do INI divergem do motor")
            if model.when != rust.when:
                errors.append(f"{key}: aplicação do INI ({model.when}) diverge do motor ({rust.when})")
            if model.untested != rust.untested:
                errors.append(f"{key}: classificação experimental do INI diverge do motor")
        if key in GENERAL:
            continue
        opt = options[key]
        require(isinstance(opt, dict), f"{key}: definição JSON inválida")
        if not isinstance(opt.get("label"), str) or not opt["label"].strip() or opt.get("group") not in GROUPS:
            errors.append(f"{key}: grupo ou nome ausente ou inválido")
        if (opt.get("group") == "Experimentais") != model.untested:
            errors.append(f"{key}: classificação experimental divergente")
        if opt.get("items") != model.values:
            errors.append(f"{key}: valores do painel divergem do INI expandido ({len(model.values)} escolhas)")
        if opt.get("restart") is not model.restart(key):
            errors.append(f"{key}: sinalizador de reinício incorreto")
    return errors


CONDITIONS = {
    "hdr": "Monitor e Windows em HDR",
    "hdr_peak_brightness": "HDR ativo",
    "hdr_black_level": "HDR ativo",
    "hdr_brightness": "HDR ativo",
    "hdr_paper_white": "HDR ativo",
    "gamma": "SDR • 0–30",
    "first_person_fov": "Primeira pessoa • 70–120°",
    "scaling_mode": "Com o upscaler do jogo",
    "motion_blur_limit": "Desfoque ativo",
    "motion_blur_scale": "Desfoque ativo",
    "upscaler_sharpening": "Com upscaling",
    "upscaler_sharpener": "Nitidez ativa • CAS requer DLSS",
    "ray_reconstruction": "Requer DLL de reconstrução",
    "neural_rendering": "Experimental • conferir GPU e DLL",
    "neural_rendering_scale": "Renderização neural ativa",
    "frame_warp_reach": "Frame Warp ativo",
    "reflex": "NVIDIA compatível",
    "draw_scale": "Ajustes individuais têm prioridade",
    "reflection_quality": "Histórico de falha ao alterar em jogo",
    "lens_flares_screen_res_div_exponent": "0–4",
    "panel_scale": "F9",
    "panel_position": "F9",
    "menu_scale": "F10",
    "overlay_opacity": "F9, F10 e avisos",
}


def application(key: str, option: Entry) -> str:
    if option.restart(key):
        return "Reinício" if option.when == "Start" else "Reinício no Dimas"
    return "Fila do jogo" if option.target in {"Field", "DrawScale"} else "Camada"


def matrix(options, ini, runtime) -> str:
    counts = Counter(application(key, runtime[key]) for key in options)
    lines = [BEGIN, "", "| Aplicação | Quantidade | O que verificar |", "|---|---:|---|"]
    for mode, note in (
        ("Camada", "O motor encaminha o pedido ao recurso. Confira a disponibilidade e o efeito."),
        ("Fila do jogo", "Aguarde a aplicação. Se a atualização ao vivo estiver indisponível, reinicie."),
        ("Reinício", "A definição original exige uma nova abertura."),
        ("Reinício no Dimas", "O Dimas adia a recriação de recursos e o ajuste de texturas."),
    ):
        lines.append(f"| {mode} | {counts[mode]} | {note} |")
    for group in GROUPS:
        lines += ["", f"### {group}", "",
                  "| Ajuste e chave | Valores | Fábrica | Aplicação | Destino Rust | Observação |",
                  "|---|---:|---|---|---|---|"]
        for key, opt in options.items():
            if opt["group"] != group:
                continue
            row = runtime[key]
            note = CONDITIONS.get(key, "—")
            if row.about.startswith("Experimental"):
                note = "Experimental"
            if "no reader" in row.about:
                note = "**Sem leitor identificado**"
            lines.append(
                f"| {opt['label']}<br>`{key}` | {len(row.values)} | `{ini[key].initial}` "
                f"| {application(key, row)} | `{row.target}` | {note} |"
            )
    return "\n".join([*lines, "", END])


def sheet(path: Path, options: dict, ini: dict[str, Entry]):
    # Never replace results from a previous test.
    with path.open("x", newline="", encoding="utf-8-sig") as stream:
        writer = csv.writer(stream, delimiter=";")
        writer.writerow(["GPU", "Perfil", "Chave", "Fábrica", "Reinício", "Versão", "Driver", "Cena",
                         "Solicitado", "Efetivo", "F4", "Efeito observado", "Restaurado", "Resultado", "Evidência"])
        for gpu in ("RX 7600", "RTX 4090"):
            for profile in ("S", "X"):
                for key, opt in options.items():
                    writer.writerow([gpu, profile, key, ini[key].initial, "Sim" if opt["restart"] else "Não",
                                     "", "", "", "", "", "", "", "", "Pendente", ""])


def main() -> int:
    args = argparse.ArgumentParser(description=__doc__)
    motor = args.add_mutually_exclusive_group()
    motor.add_argument("--upstream", type=Path, help="Raiz dos fontes Rust com o patch Dimas aplicado")
    motor.add_argument("--sem-motor", action="store_true", help="Conferir apenas JSON e INI")
    docs = args.add_mutually_exclusive_group()
    docs.add_argument("--atualizar-matriz", action="store_true", help="Regerar apenas as tabelas em OPCOES.md")
    docs.add_argument("--conferir-matriz", action="store_true", help="Falhar se as tabelas estiverem desatualizadas")
    args.add_argument("--ficha", type=Path, help="Criar um novo CSV para testes físicos das duas GPUs e perfis")
    cli = args.parse_args()
    upstream = cli.upstream
    if not upstream and not cli.sem_motor:
        upstream = next((d for d in (ROOT / "upstream", ROOT.parent / "upstream") if (d / GAME).is_file()), None)
    runtime = read_runtime(upstream) if upstream else None
    options = json.loads(read(ROOT / "opcoes.json"), object_pairs_hook=unique)
    ini = parse_ini(read(ROOT / "Padrao/settings.ini"))
    problems = audit(options, ini, runtime)
    if problems:
        print("\n".join(problems), file=sys.stderr)
        return 1
    print(f"Catálogo válido • {len(options)} opções • {sum(len(x['items']) for x in options.values())} escolhas "
          f"• {sum(x['restart'] for x in options.values())} com reinício "
          f"• {sum(x['group'] == 'Experimentais' for x in options.values())} no grupo experimental")
    if runtime:
        print(f"{len(ini)} entradas INI compatíveis com os fontes Rust • "
              f"{len(runtime['resolution'].values)} resoluções de inicialização no motor")
        print("Sem leitor identificado pelo motor • " + ", ".join(k for k in options if "no reader" in runtime[k].about))
    else:
        print("Somente JSON e INI. O código Rust não foi conferido.")
    if cli.atualizar_matriz or cli.conferir_matriz:
        require(runtime, "Use --upstream com os fontes do motor para conferir ou atualizar as tabelas")
        doc = ROOT / "OPCOES.md"
        original = read(doc)
        require(original.count(BEGIN) == original.count(END) == 1 and original.index(BEGIN) < original.index(END),
                "Marcadores das tabelas ausentes ou inválidos em OPCOES.md")
        expected = original.split(BEGIN)[0] + matrix(options, ini, runtime) + original.split(END)[1]
        if cli.conferir_matriz:
            require(expected == original, "Tabelas desatualizadas. Execute com --atualizar-matriz.")
        elif expected != original:
            doc.write_text(expected, encoding="utf-8")
    if cli.ficha:
        sheet(cli.ficha, options, ini)
    print("Verificação estática concluída. O comportamento na partida requer testes físicos.")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, ValueError) as exc:
        print(f"Erro de auditoria • {exc}", file=sys.stderr)
        raise SystemExit(1)
