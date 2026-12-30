import { useState, type FormEvent } from "react";
import { Copiar } from "./Conexao.tsx";
import { pedir, type Estado, type Formulario, type Servidor, type Visibilidade } from "./ponte.ts";

const VER: Record<Visibilidade, [string, string]> = {
  convite: ["Na lista, com código", "Todos veem o nome. Só entra quem receber o código, e o endereço deste PC não aparece."],
  nao: ["Fora da lista", "Ninguém vê o servidor. Só entra quem receber o código."],
  sim: ["Aberto a todos", "Qualquer pessoa entra e pode descobrir o endereço de internet deste PC."],
};
const NOVO: Formulario = { name: "", seats: "8", look: "convite", street: "vazia", pvp: "sim" };

export function Meus(p: { estado: Estado; fazer: (f: () => Promise<unknown>) => Promise<boolean>; abrir: (s: Servidor) => void }) {
  const [form, setForm] = useState<{ de?: Servidor }>();
  const meus = p.estado.servers.filter((s) => s.kind === "own");
  if (form) return <Form de={form.de} fechar={() => setForm(undefined)} fazer={p.fazer} />;
  return (
    <>
      <header className="topo"><div><h1>Meu servidor</h1><p>Ele roda neste PC e guarda os personagens de todos.</p></div><button className="forte" onClick={() => setForm({})}>Criar servidor</button></header>
      <div className="rola">
        {meus.map((s) => {
          const ver = VER[s.look ?? "nao"];
          return (
            <article key={s.folder}>
              <div className="linha">
                <div><h2>{s.name}</h2><p><span className={`selo ${s.open ? "aberto" : ""}`}>{s.open ? "Aberto" : "Fechado"}</span>{s.open && s.players != null ? `${s.players} de ${s.seats} jogando` : `até ${s.seats} jogadores`}</p></div>
                <div className="acoes">
                  {s.open && <button onClick={() => confirm("Fechar o servidor tira todos que estão nele. O progresso já está salvo. Fechar?") && p.fazer(() => pedir("close"))}>Fechar</button>}
                  <button onClick={() => setForm({ de: s })}>Configurar</button>
                  <button className="entrar" onClick={() => p.abrir(s)}>{s.open ? "Entrar" : "Abrir e entrar"}</button>
                </div>
              </div>
              <dl>
                <div><dt>Quem vê</dt><dd><b className={s.look === "nao" ? "ambar" : ""}>{ver[0]}</b><span>{ver[1]}</span>
                  {s.look === "nao" && <button onClick={() => p.fazer(() => pedir("configure", { folder: s.folder, look: "convite" }))}>Mostrar na lista, com código</button>}</dd></div>
                <div><dt>Código</dt><dd>{s.code ? <><b className="codigo">{s.code}</b><Copiar texto={s.code} nome="Copiar código" /></> : <span>Aparece quando você abrir pela primeira vez.</span>}</dd></div>
              </dl>
            </article>
          );
        })}
        {meus.length === 0 && <div className="vazio"><h2>Você ainda não tem um servidor</h2><p>Crie um, escolha quem vê e mande o código aos amigos.</p></div>}
      </div>
    </>
  );
}

function Escolha<T extends string>(p: { nome: string; valor: T | undefined; opcoes: readonly (readonly [T, string])[]; mudar: (v: T) => void }) {
  return (
    <fieldset><legend>{p.nome}</legend><div className="abas">
      {p.opcoes.map(([v, t]) => <button type="button" key={v} aria-pressed={p.valor === v} onClick={() => p.mudar(v)}>{t}</button>)}
    </div></fieldset>
  );
}

function Form(p: { de?: Servidor; fechar: () => void; fazer: (f: () => Promise<unknown>) => Promise<boolean> }) {
  // Ao configurar, vai só o que a pessoa mudar: o resto do arquivo fica como está.
  const [v, setV] = useState<Partial<Formulario>>(p.de ? { name: p.de.name, seats: String(p.de.seats ?? 8), look: p.de.look } : NOVO);
  const [mudou, setMudou] = useState<Partial<Formulario>>({});
  const por = (x: Partial<Formulario>) => { setV({ ...v, ...x }); setMudou({ ...mudou, ...x }); };
  const salvar = async (e: FormEvent) => {
    e.preventDefault();
    const ok = await p.fazer(() => (p.de ? pedir("configure", { folder: p.de.folder, ...mudou }) : pedir("create", { ...NOVO, ...v })));
    if (ok) p.fechar();
  };
  return (
    <form className="rola formulario" onSubmit={salvar}>
      <header className="topo"><div><h1>{p.de ? `Configurar ${p.de.name}` : "Criar servidor"}</h1>{p.de?.open && <p className="ambar">As mudanças valem na próxima vez que o servidor abrir.</p>}</div></header>
      <label className="campo">Nome do servidor<input required maxLength={24} value={v.name ?? ""} onChange={(x) => por({ name: x.target.value })} /></label>
      <Escolha nome="Quem vê na lista" valor={v.look} opcoes={[["convite", "Todos, com código"], ["nao", "Ninguém"], ["sim", "Aberto a todos"]]} mudar={(look) => por({ look })} />
      <p className={v.look === "sim" ? "dica ambar" : "dica"}>{VER[v.look ?? "convite"][1]}</p>
      <Escolha nome="Vagas" valor={v.seats} opcoes={[["4", "4"], ["8", "8"], ["12", "12"]]} mudar={(seats) => por({ seats })} />
      <Escolha nome="Rua" valor={v.street} opcoes={[["vazia", "Vazia"], ["viva", "Com movimento"]]} mudar={(street) => por({ street })} />
      <Escolha nome="Jogadores podem se ferir" valor={v.pvp} opcoes={[["sim", "Sim"], ["nao", "Não"]]} mudar={(pvp) => por({ pvp })} />
      {p.de && <p className="dica">Rua e ferimentos sem marcação ficam como já estão.</p>}
      <div className="acoes"><button type="button" onClick={p.fechar}>Voltar</button><button className="forte" disabled={!v.name?.trim()}>{p.de ? "Salvar" : "Criar servidor"}</button></div>
    </form>
  );
}
