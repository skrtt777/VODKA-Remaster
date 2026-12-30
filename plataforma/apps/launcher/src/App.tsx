import { useCallback, useEffect, useRef, useState } from "react";
import { Conexao } from "./Conexao.tsx";
import marca from "./marca.webp";
import { Meus } from "./Meus.tsx";
import { Ajustes, Diagnosticos } from "./Outras.tsx";
import { lista, pedir, type Estado, type Ola, type Servidor } from "./ponte.ts";
import { chaveDe } from "./regras.ts";
import { PedirCodigo, Servidores } from "./Servidores.tsx";

const PAGINAS = [
  ["servidores", "Servidores", "M4 5h16v5H4zM4 14h16v5H4zM7 7.5h.01M7 16.5h.01"],
  ["meus", "Meu servidor", "M4 11l8-7 8 7v9H4zM10 20v-6h4v6"],
  ["ajustes", "Personagem", "M12 12a4 4 0 100-8 4 4 0 000 8zM4 21c0-4 4-6 8-6s8 2 8 6"],
  ["diagnostico", "Diagnóstico", "M3 12h4l3-8 4 16 3-8h4"],
] as const;
type Pagina = (typeof PAGINAS)[number][0];

const lerFavoritos = (): string[] => {
  try {
    const x = JSON.parse(localStorage.getItem("favoritos") ?? "[]");
    return Array.isArray(x) ? x.filter((i) => typeof i === "string") : [];
  } catch {
    return [];
  }
};

export function App() {
  const [ola, setOla] = useState<Ola>();
  const [estado, setEstado] = useState<Estado>();
  const [pagina, setPagina] = useState<Pagina>("servidores");
  const [erro, setErro] = useState("");
  const [falha, setFalha] = useState("");
  const [favoritos, setFavoritos] = useState(lerFavoritos);
  const [codigoPara, setCodigoPara] = useState<{ nome: string }>();
  const [entrando, setEntrando] = useState(false);
  const [alvoNome, setAlvoNome] = useState("");
  const automatico = useRef(false);

  const comecar = useCallback(() => {
    setFalha("");
    pedir("hello").then((o) => setOla({ ...o, looks: lista(o.looks) }), (e) => setFalha(String(e)));
  }, []);
  useEffect(comecar, [comecar]);

  const atualizar = useCallback(async () => {
    const e = await pedir("state");
    e.servers = lista(e.servers);
    e.room.people = lista(e.room.people);
    setEstado(e);
    // Quem clicou em Entrar já decidiu: assim que o servidor libera, o jogo abre.
    if (automatico.current && e.room.canReady && !e.room.newer && !e.game) {
      automatico.current = false;
      await pedir("ready", { on: true });
    }
    return e;
  }, []);

  const pronto = !!ola;
  useEffect(() => {
    if (!pronto) return;
    let vivo = true;
    let espera = 0;
    const passo = async () => {
      let e: Estado | undefined;
      try {
        e = await atualizar();
      } catch (x) {
        if (vivo) setErro(String(x));
      }
      if (vivo) espera = window.setTimeout(passo, e?.room.on ? 600 : 1500);
    };
    void passo();
    return () => {
      vivo = false;
      clearTimeout(espera);
    };
  }, [pronto, atualizar]);

  const fazer = useCallback(
    async (acao: () => Promise<unknown>) => {
      setErro("");
      try {
        await acao();
        await atualizar();
        return true;
      } catch (e) {
        setErro(String(e));
        return false;
      }
    },
    [atualizar],
  );

  if (falha)
    return (
      <main className="vazio cheio">
        <img src={marca} alt="" width={112} />
        <h1>Não deu para começar</h1>
        <p>{falha}</p>
        <button className="forte" onClick={comecar}>Tentar de novo</button>
      </main>
    );
  if (!ola || !estado) return <main className="vazio cheio"><img src={marca} alt="" width={112} /><p>Abrindo…</p></main>;

  const entrar = async (alvo: { code?: string; folder?: string; nome: string }) => {
    if (!ola.name) {
      setPagina("ajustes");
      setErro("Escolha o seu nome antes de entrar.");
      return;
    }
    setCodigoPara(undefined);
    setEntrando(true);
    setAlvoNome(alvo.nome);
    automatico.current = true;
    const ok = await fazer(() => pedir("join", { name: ola.name, code: alvo.code, folder: alvo.folder }));
    if (!ok) automatico.current = false;
    setEntrando(false);
  };
  const escolher = (s: Servidor) =>
    s.kind === "locked" ? setCodigoPara({ nome: s.name }) : void entrar({ nome: s.name, ...(s.kind === "own" ? { folder: s.folder } : { code: s.code }) });
  const favoritar = (s: Servidor) => {
    const k = chaveDe(s);
    const novos = favoritos.includes(k) ? favoritos.filter((x) => x !== k) : [...favoritos, k];
    setFavoritos(novos);
    localStorage.setItem("favoritos", JSON.stringify(novos));
  };

  if (estado.room.on || entrando)
    return (
      <Conexao
        estado={estado}
        nome={estado.room.city || alvoNome}
        erro={erro}
        jogar={() => fazer(() => pedir("ready", { on: true }))}
        sair={() => {
          automatico.current = false;
          return fazer(() => pedir("leave"));
        }}
        atualizar={() => fazer(() => pedir("update"))}
      />
    );

  const aviso = erro || estado.room.text;
  return (
    <div className="casca">
      <nav aria-label="Páginas">
        <div className="marca"><img src={marca} alt="" /><div><b>Dimas Vodka</b><span>Online</span></div></div>
        {PAGINAS.map(([id, nome, icone]) => (
          <button key={id} aria-current={pagina === id ? "page" : undefined} onClick={() => { setPagina(id); setErro(""); }}>
            <svg viewBox="0 0 24 24" aria-hidden="true"><path d={icone} /></svg>{nome}
          </button>
        ))}
        <button className="eu" onClick={() => setPagina("ajustes")}>
          <span className="rosto" aria-hidden="true">{(ola.name || "?")[0]}</span>
          <span><b>{ola.name || "Escolha seu nome"}</b><small>Versão {ola.version}</small></span>
        </button>
      </nav>
      <main>
        {aviso && <div className="aviso" role="alert"><span>{aviso}</span>{erro && <button aria-label="Fechar aviso" onClick={() => setErro("")}>×</button>}</div>}
        {pagina === "servidores" && <Servidores estado={estado} favoritos={favoritos} favoritar={favoritar} entrar={escolher} buscar={() => fazer(() => pedir("search"))} comCodigo={() => setCodigoPara({ nome: "" })} esquecer={(s) => fazer(() => pedir("forget", { code: s.code }))} />}
        {pagina === "meus" && <Meus estado={estado} fazer={fazer} abrir={escolher} />}
        {pagina === "ajustes" && <Ajustes ola={ola} mudou={(o) => { setOla({ ...ola, ...o }); setErro(""); }} fazer={fazer} />}
        {pagina === "diagnostico" && <Diagnosticos />}
      </main>
      {codigoPara && <PedirCodigo nome={codigoPara.nome} fechar={() => setCodigoPara(undefined)} entrar={(code) => entrar({ code, nome: codigoPara.nome || "Servidor" })} />}
    </div>
  );
}
