import { useEffect, useRef, useState, type FormEvent } from "react";
import type { Estado, Servidor } from "./ponte.ts";
import { chaveDe, codigoCerto, filtrar, limparCodigo, type Filtro } from "./regras.ts";

const ABAS = [["todos", "Todos"], ["favoritos", "Favoritos"], ["visitados", "Já entrei"]] as const;
const CADEADO = "M7 11V8a5 5 0 0110 0v3M5 11h14v10H5z";
const ESTRELA = "M12 3.5l2.6 5.4 5.9.8-4.3 4.1 1 5.9-5.2-2.8-5.2 2.8 1-5.9L3.5 9.7l5.9-.8z";

export function Servidores(p: {
  estado: Estado;
  favoritos: string[];
  favoritar: (s: Servidor) => void;
  entrar: (s: Servidor) => void;
  buscar: () => void;
  comCodigo: () => void;
  esquecer: (s: Servidor) => void;
}) {
  const [f, setF] = useState<Filtro>({ busca: "", aba: "todos", vaga: false, livre: false });
  const e = p.estado;
  const vistos = filtrar(e.servers, f, p.favoritos);
  const abertos = e.servers.filter((s) => s.open);
  const gente = abertos.reduce((n, s) => n + (s.players ?? 0), 0);
  const filtrado = f.busca || f.aba !== "todos" || f.vaga || f.livre;

  return (
    <>
      <header className="topo">
        <div>
          <h1>Servidores</h1>
          <p aria-live="polite">
            {!e.searched ? "Procurando servidores…" : !e.online ? "A lista não respondeu agora. Entrar com o código continua funcionando." : `${abertos.length} ${abertos.length === 1 ? "aberto" : "abertos"}, ${gente} ${gente === 1 ? "pessoa jogando" : "pessoas jogando"}`}
          </p>
        </div>
        <button onClick={p.comCodigo} className="forte">Entrar com código</button>
      </header>
      <div className="filtros">
        <input type="search" placeholder="Buscar pelo nome" aria-label="Buscar servidor" value={f.busca} maxLength={24} onChange={(x) => setF({ ...f, busca: x.target.value })} />
        <div className="abas" role="group" aria-label="Quais servidores">
          {ABAS.map(([id, nome]) => <button key={id} aria-pressed={f.aba === id} onClick={() => setF({ ...f, aba: id })}>{nome}</button>)}
        </div>
        <label><input type="checkbox" checked={f.vaga} onChange={(x) => setF({ ...f, vaga: x.target.checked })} />Com vaga</label>
        <label><input type="checkbox" checked={f.livre} onChange={(x) => setF({ ...f, livre: x.target.checked })} />Sem código</label>
        <button className="liso" disabled={e.searching} onClick={p.buscar}>{e.searching ? "Buscando…" : "Atualizar"}</button>
      </div>
      <div className="rola">
        {vistos.length > 0 && (
          <table>
            <thead><tr><th className="c-fav"><span className="so-leitor">Favorito</span></th><th>Servidor</th><th className="c-n">Jogadores</th><th className="c-e">Situação</th><th className="c-a"><span className="so-leitor">Ação</span></th></tr></thead>
            <tbody>
              {vistos.map((s) => {
                const cheio = s.open && !!s.seats && (s.players ?? 0) >= s.seats;
                const favorito = p.favoritos.includes(chaveDe(s));
                const detalhes = [s.kind === "own" ? "Seu servidor" : s.kind === "saved" ? "Você já entrou" : "", s.mods ? `${s.mods} ${s.mods === 1 ? "arquivo de mod" : "arquivos de mods"}` : "", s.version && s.version !== "-" ? `versão ${s.version}` : ""].filter(Boolean);
                return (
                  <tr key={s.kind + chaveDe(s)} className={s.open ? "" : "fechado"} onDoubleClick={() => (s.open || s.kind === "own") && p.entrar(s)}>
                    <td><button className="estrela" aria-pressed={favorito} aria-label={`${favorito ? "Tirar dos" : "Pôr nos"} favoritos: ${s.name}`} onClick={() => p.favoritar(s)}><svg viewBox="0 0 24 24"><path d={ESTRELA} /></svg></button></td>
                    <td>
                      <b>{s.name}</b>
                      {(s.kind === "locked" || detalhes.length > 0) && <small>{s.kind === "locked" && <span className="cadeado"><svg viewBox="0 0 24 24" aria-hidden="true"><path d={CADEADO} /></svg>Pede código</span>}{detalhes.join("  ·  ")}</small>}
                    </td>
                    <td className="c-n">{s.open && s.players != null ? <><b className={cheio ? "ambar" : ""}>{s.players}</b><i>/{s.seats}</i></> : <i>–</i>}</td>
                    <td className="c-e"><span className={`selo ${cheio ? "cheio" : s.open ? "aberto" : ""}`}>{cheio ? "Cheio" : s.open ? "Aberto" : e.online || s.kind === "own" ? "Fechado" : "Sem resposta"}</span></td>
                    <td className="c-a">
                      {s.open || s.kind === "own"
                        ? <button className="entrar" disabled={cheio} onClick={() => p.entrar(s)}>{s.kind === "own" && !s.open ? "Abrir" : "Entrar"}</button>
                        : <><button className="liso" onClick={() => p.esquecer(s)}>Tirar</button><button onClick={() => p.entrar(s)}>Tentar</button></>}
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        )}
        {vistos.length === 0 && e.searched && (
          <div className="vazio">
            <h2>{filtrado ? "Nada com esses filtros" : "Nenhum servidor na lista agora"}</h2>
            <p>{filtrado ? "Limpe a busca ou escolha Todos." : "Se um amigo já abriu o dele, peça o código. Servidores que não aparecem na lista também entram por ele."}</p>
            {filtrado ? <button onClick={() => setF({ busca: "", aba: "todos", vaga: false, livre: false })}>Limpar filtros</button> : <button onClick={p.comCodigo}>Entrar com código</button>}
          </div>
        )}
      </div>
    </>
  );
}

export function PedirCodigo(p: { nome: string; fechar: () => void; entrar: (codigo: string) => void }) {
  const [codigo, setCodigo] = useState("");
  const caixa = useRef<HTMLDialogElement>(null);
  useEffect(() => caixa.current?.showModal(), []);
  const enviar = (e: FormEvent) => {
    e.preventDefault();
    if (codigoCerto(codigo)) p.entrar(codigo);
  };
  return (
    <dialog ref={caixa} onClose={p.fechar} aria-labelledby="pedir-codigo">
      <form onSubmit={enviar}>
        <h2 id="pedir-codigo">{p.nome || "Entrar com código"}</h2>
        <p>{p.nome ? "Este servidor pede código. Peça a quem abriu." : "Escreva o código que você recebeu."}</p>
        <input className="codigo" autoFocus spellCheck={false} autoComplete="off" aria-label="Código do servidor" placeholder="XXXX-XXXX-XXXX-XXXX" value={codigo} onChange={(x) => setCodigo(limparCodigo(x.target.value))} />
        <div className="acoes"><button type="button" className="liso" onClick={() => caixa.current?.close()}>Voltar</button><button className="forte" disabled={!codigoCerto(codigo)}>Entrar</button></div>
      </form>
    </dialog>
  );
}
