"""Triagem offline dos testes 01, 02 e 03 exportados pelo Dimas Vodka.

Usa apenas a seleção "testes", o modelo da placa, o driver e a versão.
Uma exportação pode conter medições de partidas diferentes. Não infere
repetições a partir de várias exportações do mesmo resultado.
"""
from __future__ import annotations

import argparse
from dataclasses import dataclass
from decimal import Decimal, DecimalException
import json
from pathlib import Path
import re
import sys

ORDER = {"base": "01 Comum", "quality": "02 Qualidade", "fg": "03 Geração 2×"}
LIMIT = 512 * 1024


class Invalid(ValueError):
    """Erro em dados recebidos. A mensagem não deve ecoar texto do arquivo."""


@dataclass(frozen=True)
class VideoMemory:
    samples: int
    peak: int
    budget_at_peak: int
    min_headroom: int
    over_budget: int


@dataclass(frozen=True)
class CpuLoad:
    samples: int
    total: Decimal
    game: Decimal
    other: Decimal


@dataclass(frozen=True)
class Result:
    kind: str
    scale: str
    generator: str
    windows: int
    seconds: Decimal
    base: Decimal
    output: Decimal
    p99: Decimal
    stops: Decimal
    long_stops: Decimal
    video: VideoMemory | None = None
    cpu: CpuLoad | None = None


@dataclass(frozen=True)
class Report:
    version: str
    gpu: str
    driver: str
    cases: dict[str, Result]


def fields(pairs):
    record = {}
    for key, value in pairs:
        if key in record:
            raise Invalid("O JSON tem uma chave repetida.")
        record[key] = value
    return record


def reject_constant(_):
    raise Invalid("O JSON contém um número não finito.")


def string(row, key, pattern):
    value = row.get(key)
    if not isinstance(value, str) or not re.fullmatch(pattern, value):
        raise Invalid(f"Campo inválido ou ausente em {key}.")
    return value


def number(row, key, maximum=10000, *, zeros=False):
    value = row.get(key)
    if type(value) not in (Decimal, int):
        raise Invalid(f"Falta um número válido em {key}.")
    value = Decimal(value)
    if not value.is_finite() or not 0 <= value <= maximum or (not zeros and value == 0):
        raise Invalid(f"Valor fora de faixa em {key}.")
    if abs(value.as_tuple().exponent) > 8 or len(value.as_tuple().digits) > 18:
        raise Invalid(f"Precisão excessiva em {key}.")
    return value


def parse_video(data, windows):
    if data is None:
        return None
    if not isinstance(data, dict):
        raise Invalid("Leituras de memória de vídeo inválidas.")

    def integer(key, low, high):
        value = data.get(key)
        if type(value) is not int or not low <= value <= high:
            raise Invalid("Valor inválido no resumo de memória de vídeo.")
        return value

    n = integer("amostras", 1, windows)
    peak = integer("picoMiB", 1, 999999999)
    budget = integer("orcamentoNoPicoMiB", 1, 999999999)
    smallest = integer("menorOrcamentoMiB", 1, budget)
    margin = integer("menorFolgaMiB", smallest - peak, min(budget - peak, smallest - 1))
    over = integer("acimaDoLimite", 0, n)
    integer("pertoDoLimite", 0, n - over)
    if (margin < 0) != bool(over):
        raise Invalid("Margem de memória incompatível com as leituras.")
    return VideoMemory(n, peak, budget, margin, over)


def parse_cpu(data, windows, seconds):
    if data is None:
        return None
    if not isinstance(data, dict):
        raise Invalid("Leituras de CPU inválidas.")
    n = data.get("amostras")
    if type(n) is not int or not 1 <= n <= windows:
        raise Invalid("Quantidade de leituras de CPU inválida.")
    span = number(data, "segundos", 6500000)
    if not 4*n <= span <= min(seconds, Decimal("6.5")*n):
        raise Invalid("Duração incompatível com as leituras de CPU.")
    total, game, other = (number(data, k, 100, zeros=True) for k in ("total","jogo","outros"))
    if max(game, other)>total or abs(total-game-other)>Decimal("0.16"):
        raise Invalid("Tempo de CPU inconsistente.")
    return CpuLoad(n, total, game, other)


def parse_case(row) -> Result:
    if not isinstance(row, dict):
        raise Invalid("Teste inválido.")
    kind = string(row, "teste", "base|quality|fg")
    scale = string(row, "imagem", "off" if kind == "base" else "fsr|dlss")
    generator = string(row, "geracao", "fsr|dlss" if kind == "fg" else "off")
    windows = row.get("janelas")
    if type(windows) is not int or not 6 <= windows <= 1000000:
        raise Invalid("O teste requer ao menos seis janelas válidas.")
    seconds = number(row, "segundos", 6500000)
    if not 4 * windows <= seconds <= Decimal("6.5") * windows:
        raise Invalid("Duração incompatível com o número de janelas.")
    base = number(row, "fpsBase")
    output = number(row, "fpsSaidaMotor")
    if output < base or (kind != "fg" and output != base):
        raise Invalid("Contagem de saída incompatível com o tipo de teste.")
    p50, p95, p99 = (number(row, key, 60000) for key in ("p50ms", "p95ms", "p99ms"))
    if not p50 <= p95 <= p99:
        raise Invalid("Percentis em ordem inválida.")
    stops = number(row, "pausas50PorMinuto", zeros=True)
    long_stops = number(row, "pausas100PorMinuto", zeros=True)
    if long_stops > stops:
        raise Invalid("As pausas acima de 100 ms excedem as acima de 50 ms.")
    return Result(kind, scale, generator, windows, seconds, base, output, p99, stops, long_stops,
                  parse_video(row.get("memoriaDeVideo"), windows),
                  parse_cpu(row.get("usoDeCPU"), windows, seconds))


def parse(raw: bytes) -> Report:
    if len(raw) > LIMIT:
        raise Invalid("Resumo maior que 512 KiB.")
    try:
        data = json.loads(raw.decode("utf-8-sig"), object_pairs_hook=fields,
                          parse_float=Decimal, parse_constant=reject_constant)
    except Invalid:
        raise
    except (ValueError, RecursionError, OverflowError, DecimalException):
        raise Invalid("Escolha o JSON original de Exportar resumo.") from None
    if not isinstance(data, dict) or type(data.get("schema")) is not int or data["schema"] != 1:
        raise Invalid("Formato de relatório incompatível.")
    version = string(data, "versao", r"[0-9]{1,4}\.[0-9]{1,4}\.[0-9]{1,4}")
    gpu = string(data, "gpu", r"(?:NVIDIA|AMD|Intel)[a-zA-Z0-9 .()_-]{1,82}")
    driver = string(data, "driver", r"[0-9]{1,8}(?:\.[0-9]{1,8}){1,4}")
    tests = data.get("testes")
    if not isinstance(tests, list) or not 1 <= len(tests) <= 3:
        raise Invalid("Sem testes comparáveis. Use Perfis → 01, 02 e 03 e exporte de novo.")
    cases = {}
    for row in tests:
        case = parse_case(row)
        if case.kind in cases:
            raise Invalid("O mesmo tipo de teste aparece mais de uma vez.")
        cases[case.kind] = case
    return Report(version, gpu, driver, cases)


def read_report(path: Path) -> Report:
    try:
        if path.is_file():
            with path.open("rb") as src:
                return parse(src.read(LIMIT + 1))
    except OSError:
        pass
    raise Invalid("Não foi possível ler o arquivo indicado.")


def fmt(value, signed=False):
    return format(value, "+.2f" if signed else ".2f").replace(".", ",")


def delta(now, old):
    return (now / old - 1) * 100


def describe(report: Report):
    lines = [f"Dimas Vodka {report.version}  ·  {report.gpu}  ·  driver {report.driver}",
             "Testes do painel em Series S, 1080p e sem limite de FPS"]
    for kind, name in ORDER.items():
        r = report.cases.get(kind)
        if not r:
            lines.append(f"{name}  ·  pendente")
            continue
        source = "padrão" if r.scale == "off" else r.scale.upper()
        extra = "" if r.generator == "off" else " + " + r.generator.upper() + " 2×"
        lines.append(f"{name}  ·  {source}{extra}  ·  {r.windows} janelas em {fmt(r.seconds)} s")
        lines.append(f"  {fmt(r.base)} FPS base  /  {fmt(r.output)} FPS de saída do motor"
                     f"  ·  P99 {fmt(r.p99)} ms  ·  pausas por minuto acima de 50 e 100 ms"
                     f"  {fmt(r.stops)} e {fmt(r.long_stops)}")
        if r.cpu:
            c = r.cpu
            lines.append(f"  CPU média {fmt(c.total)}%  ·  jogo {fmt(c.game)}%"
                         f"  ·  outros {fmt(c.other)}% em {c.samples}/{r.windows} janelas")
        if r.video:
            m = r.video
            lines.append(f"  Pico de VRAM {m.peak} MiB com orçamento de {m.budget_at_peak} MiB"
                         f"  ·  margem mínima {m.min_headroom} MiB"
                         f"  ·  acima do orçamento em {m.over_budget}/{m.samples} leituras")
        if r.seconds < 120:
            lines.append("  Amostra curta. Procure registrar pelo menos dois minutos válidos.")
    q, g = report.cases.get("quality"), report.cases.get("fg")
    if q and g and q.scale == g.scale:
        lines.append(f"03 em relação a 02  ·  base {fmt(delta(g.base, q.base), True)}%"
                     f"  ·  saída {fmt(delta(g.output, q.output), True)}%"
                     f"  ·  P99 {fmt(delta(g.p99, q.p99), True)}%")
    elif q and g:
        lines.append("02 e 03 têm ampliadores diferentes. Repita com a mesma qualidade de imagem.")
    return lines


def compare(old: Report, new: Report):
    if (old.gpu, old.driver) != (new.gpu, new.driver):
        raise Invalid("A GPU ou o driver mudou. Analise os relatórios separadamente.")
    lines = [f"Variação da segunda coleta em relação à primeira ({old.version} → {new.version})"]
    count = 0
    for kind, name in ORDER.items():
        a, b = old.cases.get(kind), new.cases.get(kind)
        if not a or not b:
            continue
        if (a.scale, a.generator) != (b.scale, b.generator):
            lines.append(f"{name}  ·  provedores diferentes, fora da comparação")
            continue
        count += 1
        db, do, dp = delta(b.base, a.base), delta(b.output, a.output), delta(b.p99, a.p99)
        lines.append(f"{name}  ·  base {fmt(db, True)}%  ·  saída {fmt(do, True)}%"
                     f"  ·  P99 {fmt(dp, True)}%")
        if b.base * 100 < a.base * 95 or b.p99 * 100 > a.p99 * 110:
            lines.append("  Investigar e repetir. Queda da base acima de 5% ou alta do P99 acima de 10%.")
        if a.cpu and b.cpu:
            diff = b.cpu.other - a.cpu.other
            lines.append(f"  CPU fora do jogo {fmt(diff, True)} pontos percentuais entre coletas.")
        if min(a.seconds, b.seconds) < 120:
            lines.append("  Ao menos uma amostra tem menos de dois minutos válidos.")
        if a == b:
            lines.append("  Leituras idênticas. Verifique se a segunda exportação repetiu o histórico.")
    if not count:
        raise Invalid("Nenhum teste em comum com os mesmos provedores.")
    return lines


def main(argv=None):
    parser = argparse.ArgumentParser(description="Lê localmente os testes de Meu PC → Exportar resumo.")
    parser.add_argument("original", type=Path, help="primeira coleta em JSON")
    parser.add_argument("nova", nargs="?", type=Path, help="segunda coleta opcional do mesmo PC")
    args = parser.parse_args(argv)
    try:
        first = read_report(args.original)
        lines = describe(first)
        if args.nova is not None:
            last = read_report(args.nova)
            lines.extend(["", *describe(last), "", *compare(first, last)])
    except Invalid as error:
        print(f"Não foi possível analisar. {error}", file=sys.stderr)
        return 2
    lines.extend(["", "Confirme o mesmo PC, trajeto, clima e horário. Os testes podem vir de sessões diferentes.",
                  "A saída do motor inclui extras. A apresentação no monitor e a latência exigem medição própria."])
    print("\n".join(lines))
    return 0


if __name__ == "__main__":
    if not sys.stdout.isatty():
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
