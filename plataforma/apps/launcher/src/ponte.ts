import { invoke, isTauri } from "@tauri-apps/api/core";

export type Visibilidade = "convite" | "nao" | "sim";
export interface Servidor {
  kind: "own" | "saved" | "public" | "locked";
  name: string;
  code: string;
  show?: string;
  folder: string;
  public: boolean;
  look?: Visibilidade;
  open: boolean;
  players: number | null;
  seats: number | null;
  mods: number;
  version: string;
}
export interface Sala {
  on: boolean;
  own: boolean;
  city: string;
  code: string;
  text: string;
  people: { state: number; name: string; me: boolean }[];
  canReady: boolean;
  newer: string;
  loading: boolean;
  got: number;
  total: number;
}
export interface Estado {
  room: Sala;
  ready: boolean;
  playing: boolean;
  game: boolean;
  searching: boolean;
  searched: boolean;
  online: boolean;
  hosting: boolean;
  servers: Servidor[];
}
export interface Ola { version: string; name: string; looks: string[]; look: number; base: string }
export interface Diagnostico { version: string; engine: boolean; parts: boolean; note: string; list: boolean; host: boolean; game: boolean; log: string }
export interface Formulario { name: string; seats: string; look: Visibilidade; street: "vazia" | "viva"; pvp: "sim" | "nao" }

type Pedidos = {
  hello: [object, Ola];
  state: [object, Estado];
  search: [object, object];
  name: [{ name: string }, { name: string }];
  look: [{ look: number }, { look: number }];
  join: [{ name: string; code?: string; folder?: string }, object];
  leave: [object, object];
  ready: [{ on: boolean }, object];
  create: [Formulario, { folder: string }];
  configure: [{ folder: string } & Partial<Formulario>, { open: boolean }];
  close: [object, object];
  forget: [{ folder?: string; code?: string }, object];
  update: [object, object];
  diagnose: [object, Diagnostico];
};

export async function pedir<K extends keyof Pedidos>(fazer: K, dados: Pedidos[K][0] = {}): Promise<Pedidos[K][1]> {
  const pedido = { ...dados, do: fazer };
  if (isTauri()) return invoke("pedir", { pedido });
  const r = await (await fetch("/ponte", { method: "POST", body: JSON.stringify(pedido) })).json();
  if (!r.ok) throw r.error;
  return r.data;
}

// O PowerShell devolve um objeto solto quando a lista tem um item só.
export const lista = <T,>(x: T[] | T | null | undefined): T[] => (x == null ? [] : Array.isArray(x) ? x : [x]);
