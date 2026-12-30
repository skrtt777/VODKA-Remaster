import type { Estado, Sala, Servidor } from "./ponte.ts";

export const chaveDe = (s: Servidor) => (s.kind === "own" ? s.folder : s.show || s.code);

export function limparCodigo(t: string): string {
  const c = t.toUpperCase().replace(/[^A-HJ-NP-Z2-9]/g, "").slice(0, 16);
  return c.replace(/(.{4})(?=.)/g, "$1-");
}
export const codigoCerto = (t: string) => t.replace(/-/g, "").length === 16;

export interface Filtro { busca: string; aba: "todos" | "favoritos" | "visitados"; vaga: boolean; livre: boolean }

export function filtrar(todos: Servidor[], f: Filtro, favoritos: string[]): Servidor[] {
  const limpo = (t: string) => t.normalize("NFD").replace(/\p{Mn}/gu, "").toLowerCase();
  const busca = limpo(f.busca.trim());
  return todos
    .filter((s) => !busca || limpo(s.name).includes(busca))
    .filter((s) => f.aba === "todos" || (f.aba === "favoritos" ? favoritos.includes(chaveDe(s)) : s.kind === "saved"))
    .filter((s) => !f.vaga || (s.open && (s.players ?? 0) < (s.seats ?? 0)))
    .filter((s) => !f.livre || s.kind !== "locked")
    .sort((a, b) => Number(b.open) - Number(a.open) || (b.players ?? 0) - (a.players ?? 0) || a.name.localeCompare(b.name, "pt-BR"));
}

export type Etapa = "procurar" | "ligar" | "preparar" | "entrar" | "jogar";
// A etapa sai do que a ligação informou, nunca de um relógio.
export function etapaDe(e: Estado): Etapa {
  const r: Sala = e.room;
  if (e.playing || e.game) return "jogar";
  if (e.ready) return "entrar";
  if (r.canReady) return "entrar";
  if (r.city) return "preparar";
  if (/encontrada/i.test(r.text)) return "ligar";
  return "procurar";
}

export const tamanho = (n: number) => (n < 1048576 ? `${Math.ceil(n / 1024)} KB` : `${(n / 1048576).toLocaleString("pt-BR", { maximumFractionDigits: 1, minimumFractionDigits: 1 })} MB`);
