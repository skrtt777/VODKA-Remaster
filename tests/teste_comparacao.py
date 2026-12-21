"""Exercita as regras da triagem sem usar dados locais do jogo."""
from contextlib import redirect_stdout, redirect_stderr
import io
import json
from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import comparar_resumos as app


def result(kind="quality", *, scale="fsr", fg="off", fps=40, out=None, p99=30):
    return dict(teste=kind, imagem=scale, geracao=fg, janelas=30, segundos=150.75,
                fpsBase=fps, fpsSaidaMotor=out if out is not None else fps,
                p50ms=16, p95ms=24, p99ms=p99, pausas50PorMinuto=1, pausas100PorMinuto=0)


def document(*cases, **more):
    return json.dumps(dict(schema=1, versao="0.9.0", gpu="AMD Radeon RX 7600",
                           driver="32.0.1.0", testes=cases) | more).encode()


def report(*cases, **more):
    return app.parse(document(*cases, **more))


class TestSummaries(unittest.TestCase):
    def test_trio(self):
        data = document(result("base", scale="off"), result(),
                        result("fg", fg="fsr", fps=38, out=70),
                        pcAtual={"cpu": "só local"}, nome="NOME-PRIVADO", pasta="C:\\privado")
        lines = "\n".join(app.describe(app.parse(b"\xef\xbb\xbf" + data)))
        self.assertNotIn("pendente", lines)
        for secret in ("só local", "NOME-PRIVADO", "privado"):
            self.assertNotIn(secret, lines)
        self.assertIn("base -5,00%  ·  saída +75,00%", lines)

    def test_optional_cpu(self):
        sample = dict(amostras=30, segundos=150.75, total=80.1, jogo=51.0, outros=29.0, nome="PRIVADO")
        first = report(result() | {"usoDeCPU": sample})
        shown = "\n".join(app.describe(first))
        self.assertIn("jogo 51,00%", shown)
        self.assertNotIn("PRIVADO", shown)
        second = report(result() | {"usoDeCPU": sample | dict(total=87.2, outros=36.2)})
        self.assertIn("+7,20 pontos percentuais", "\n".join(app.compare(first,second)))
        for change in (dict(amostras=31),dict(amostras=True),dict(segundos=170),dict(jogo=99),
                       dict(total=90),dict(outros=-1),dict(jogo="PRIVADO")):
            with self.subTest(change=change), self.assertRaises(app.Invalid):
                report(result() | {"usoDeCPU": sample | change})

    def test_optional_memory(self):
        self.assertIsNone(report(result()).cases["quality"].video)
        case = result()
        sample = dict(amostras=30, picoMiB=7600, orcamentoNoPicoMiB=8100,
                      menorOrcamentoMiB=5800, menorFolgaMiB=-300, acimaDoLimite=2,
                      pertoDoLimite=3, nome="NOME-PRIVADO")
        case["memoriaDeVideo"] = sample
        shown = "\n".join(app.describe(report(case)))
        self.assertIn("Pico de VRAM 7600 MiB", shown)
        self.assertIn("margem mínima -300 MiB", shown)
        self.assertIn("2/30 leituras", shown)
        self.assertNotIn("NOME-PRIVADO", shown)
        for change in (dict(amostras=31), dict(picoMiB=True), dict(orcamentoNoPicoMiB=0),
                       dict(menorFolgaMiB=-1801), dict(acimaDoLimite=0), dict(pertoDoLimite=29)):
            with self.subTest(change=change), self.assertRaises(app.Invalid):
                report(case | {"memoriaDeVideo": sample | change})

    def test_different_providers(self):
        mixed = report(result(), result("fg", scale="dlss", fg="fsr", out=76))
        lines = "\n".join(app.describe(mixed))
        self.assertIn("DLSS + FSR", lines)
        self.assertNotIn("03 em relação", lines)
        self.assertIn("01 Comum  ·  pendente", lines)
        with self.assertRaises(app.Invalid):
            app.compare(report(result()), report(result(scale="dlss")))

    def test_different_hardware(self):
        for key in (dict(gpu="NVIDIA GeForce RTX 4090"), dict(driver="32.0.1.1")):
            with self.assertRaises(app.Invalid):
                app.compare(report(result()), report(result(), **key))

    def test_thresholds(self):
        old = report(result())
        for base, p99, flag in ((38, 33, False), (37.99, 33, True), (38, 33.01, True)):
            new = report(result(fps=base, p99=p99), versao="0.9.1")
            lines = "\n".join(app.compare(old, new))
            self.assertEqual(flag, "Investigar" in lines)
        self.assertIn("idênticas", "\n".join(app.compare(old, old)))

    def test_short(self):
        one = result() | dict(janelas=6, segundos=26)
        self.assertIn("curta", "\n".join(app.describe(report(one))))

    def test_bad_inputs(self):
        for data in (b"", b"\xff", b"{" * 100000, b"[" * 10000, b"0" * (app.LIMIT + 1),
                     b'{"schema":1,"schema":1}', b'{"a":1e99999999999999999999999999999999}',
                     document(result(), gpu="AMD\ntexto"), document(result(), schema=True),
                     document(result(), driver="—"), document(result(), versao="1.0\n"),
                     document(), document(result(), result()), document(None),
                     document(result("fg", fg="off")), document(result("base")),
                     document(result() | {"fpsBase": 1e-70}), document(result(fps=float("nan"))),
                     document(result(out=42)), document(result(fps=False)),
                     document(result(p99=15)), document(result() | {"janelas": 4}),
                     document(result() | {"pausas100PorMinuto": 2})):
            with self.subTest(size=len(data)), self.assertRaises(app.Invalid):
                app.parse(data)

    def test_no_access_to_unrelated_fields(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "dados.json"
            path.write_bytes(document(result(), pcAtual={"nome": "PRIVADO"}))
            with redirect_stdout(io.StringIO()) as out, redirect_stderr(io.StringIO()) as err:
                self.assertEqual(0, app.main([str(path)]))
                self.assertEqual(0, app.main([str(path), str(path)]))
                self.assertEqual(2, app.main([str(path) + "-PRIVADO"]))
            self.assertNotIn("PRIVADO", out.getvalue() + err.getvalue())
            self.assertNotIn(folder, out.getvalue() + err.getvalue())


if __name__ == "__main__":
    unittest.main()
