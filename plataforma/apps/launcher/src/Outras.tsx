import { useEffect, useState, type FormEvent } from "react";
import { Copiar } from "./Conexao.tsx";
import { pedir, type Diagnostico, type Ola } from "./ponte.ts";

export function Ajustes(p: { ola: Ola; mudou: (o: Partial<Ola>) => void; fazer: (f: () => Promise<unknown>) => Promise<boolean> }) {
  const [nome, setNome] = useState(p.ola.name);
  const [salvo, setSalvo] = useState(false);
  const salvar = async (e: FormEvent) => {
    e.preventDefault();
    if (await p.fazer(async () => p.mudou(await pedir("name", { name: nome })))) setSalvo(true);
  };
  return (
    <div className="rola">
      <header className="topo"><div><h1>Personagem</h1><p>O usuário e a senha de cada cidade você cria dentro do jogo.</p></div></header>
      <form className="nome" onSubmit={salvar}>
        <label className="campo">Seu nome nos servidores<input value={nome} maxLength={24} onChange={(e) => { setNome(e.target.value); setSalvo(false); }} /></label>
        <button className="forte" disabled={!nome.trim() || nome.trim() === p.ola.name}>{salvo ? "Salvo" : "Salvar"}</button>
      </form>
      <h2>Aparência inicial</h2>
      <p className="dica">Vale só até você criar o seu personagem na cidade.</p>
      <div className="visuais">{p.ola.looks.map((l, i) => <button key={l} aria-pressed={i === p.ola.look} onClick={() => p.fazer(async () => p.mudou(await pedir("look", { look: i })))}>{l}</button>)}</div>
    </div>
  );
}

export function Diagnosticos() {
  const [d, setD] = useState<Diagnostico>();
  const [erro, setErro] = useState("");
  const ler = () => pedir("diagnose").then(setD, (e) => setErro(String(e)));
  useEffect(() => void ler(), []);
  if (!d) return <div className="vazio"><p>{erro || "Conferindo…"}</p></div>;
  const linhas: [string, boolean, string][] = [
    ["Dimas Vodka", true, `Versão ${d.version}`],
    ["Motor do jogo", d.engine, d.engine ? "Instalado" : "Falta. Reinstale a beta."],
    ["Peças do RP", d.parts, d.parts ? "Instaladas" : d.note || "Faltam. Reinstale a beta."],
    ["Lista de servidores", d.list, d.list ? "Respondendo" : "Sem resposta. O código continua funcionando."],
    ["Meu servidor", true, d.host ? "Aberto neste PC" : "Fechado"],
    ["Jogo", true, d.game ? "Aberto" : "Fechado"],
  ];
  const texto = linhas.map(([n, , t]) => `${n}: ${t}`).join("\n") + (d.log ? `\n\nRegistro do servidor\n${d.log}` : "");
  return (
    <div className="rola">
      <header className="topo"><div><h1>Diagnóstico</h1><p>Sem senha, código ou endereço: pode copiar e mandar.</p></div><div className="acoes"><button onClick={ler}>Conferir de novo</button><Copiar texto={texto} /></div></header>
      <dl className="confere">{linhas.map(([n, ok, t]) => <div key={n}><dt>{n}</dt><dd className={ok ? "" : "ambar"}>{t}</dd></div>)}</dl>
      {d.log && <><h2>Registro do servidor</h2><pre>{d.log}</pre></>}
    </div>
  );
}
