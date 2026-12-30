import { useState } from "react";
import fundo from "./fundo.webp";
import type { Estado } from "./ponte.ts";
import { etapaDe, tamanho } from "./regras.ts";

const ETAPAS = [["procurar", "Procurar o servidor"], ["ligar", "Ligar os PCs"], ["preparar", "Baixar personagem e mods"], ["entrar", "Abrir o jogo"]] as const;

export function Conexao(p: { estado: Estado; nome: string; erro: string; jogar: () => void; sair: () => void; atualizar: () => void }) {
  const r = p.estado.room;
  const etapa = etapaDe(p.estado);
  const jogando = etapa === "jogar";
  const em = jogando ? ETAPAS.length : ETAPAS.findIndex(([id]) => id === etapa);
  const texto = p.erro || (r.newer ? `Este servidor usa a versão ${r.newer}. O seu Dimas Vodka precisa atualizar antes de entrar.` : jogando ? (p.estado.game ? "Bom jogo. Para trocar de servidor, saia do jogo primeiro." : "Abrindo o jogo. Isso pode levar um minuto.") : p.estado.ready ? "O servidor já liberou. Abrindo o jogo…" : r.text || "Procurando o servidor…");
  return (
    <main className="conexao" style={{ backgroundImage: `linear-gradient(90deg,#07080cf5 38%,#07080c66),url(${fundo})` }}>
      <section>
        <p className="miudo">{jogando ? "Você está em" : "Entrando em"}</p>
        <h1>{p.nome || "Servidor"}</h1>
        <p className={p.erro || r.newer ? "ambar texto" : "texto"} role="status">{texto}</p>
        {!jogando && !r.newer && (
          <ol className="etapas">
            {ETAPAS.map(([id, nome], i) => (
              <li key={id} className={i < em ? "feita" : i === em ? "atual" : ""} aria-current={i === em ? "step" : undefined}>
                <span>{nome}</span>
                {id === "preparar" && i === em && r.total > 0 && <><progress max={r.total} value={r.got} /><small>{tamanho(r.got)} de {tamanho(r.total)}</small></>}
              </li>
            ))}
          </ol>
        )}
        {r.people.length > 0 && (
          <div className="pessoas"><h2>{r.people.length} {r.people.length === 1 ? "pessoa" : "pessoas"} no servidor</h2>
            <ul>{r.people.map((x, i) => <li key={i}><b>{x.name}{x.me ? " (você)" : ""}</b><small>{["No menu", "Entrando", "Jogando"][x.state]}</small></li>)}</ul>
          </div>
        )}
        {r.own && r.code && <div className="convite"><div><small>Código para os amigos</small><b className="codigo">{r.code}</b></div><Copiar texto={r.code} /></div>}
        <div className="acoes">
          {r.newer && <button className="forte" onClick={p.atualizar}>Atualizar e voltar</button>}
          {!r.newer && !jogando && !p.estado.ready && r.canReady && <button className="forte" onClick={p.jogar}>Jogar</button>}
          <button disabled={p.estado.game} onClick={p.sair}>{jogando ? "Sair do servidor" : "Cancelar"}</button>
        </div>
      </section>
    </main>
  );
}

export function Copiar({ texto, nome = "Copiar" }: { texto: string; nome?: string }) {
  const [feito, setFeito] = useState(false);
  return <button onClick={() => void navigator.clipboard.writeText(texto).then(() => { setFeito(true); setTimeout(() => setFeito(false), 1800); })}>{feito ? "Copiado" : nome}</button>;
}
