import assert from "node:assert/strict";
import test from "node:test";
import type { Estado, Servidor } from "../src/ponte.ts";
import { codigoCerto, etapaDe, filtrar, limparCodigo } from "../src/regras.ts";

const s = (x: Partial<Servidor>): Servidor => ({ kind: "public", name: "A", code: "", folder: "", public: true, open: true, players: 0, seats: 8, mods: 0, version: "", ...x });

test("código colado de qualquer jeito vira o formato certo", () => {
  assert.equal(limparCodigo(" abcd efgh-jklm npqr zz"), "ABCD-EFGH-JKLM-NPQR");
  assert.equal(limparCodigo("abcde"), "ABCD-E");
  assert.ok(codigoCerto("ABCD-EFGH-JKLM-NPQR") && !codigoCerto("ABCD-EFGH"));
});

test("lista: abertos e cheios de gente primeiro, busca sem acento, com cadeado some em Sem código", () => {
  const todos = [s({ name: "Vazio", code: "1" }), s({ name: "São João", code: "2", players: 5 }), s({ name: "Fechado", code: "3", open: false, kind: "saved" }), s({ name: "Trancado", show: "4", kind: "locked", players: 8 })];
  const f = { busca: "", aba: "todos", vaga: false, livre: false } as const;
  const nomes = (x: object, fav: string[] = []) => filtrar(todos, { ...f, ...x }, fav).map((i) => i.name);
  assert.deepEqual(nomes({}), ["Trancado", "São João", "Vazio", "Fechado"]);
  assert.deepEqual(nomes({ busca: "sao" }), ["São João"]);
  assert.deepEqual(nomes({ vaga: true }), ["São João", "Vazio"]);
  assert.ok(!nomes({ livre: true }).includes("Trancado"));
  assert.deepEqual(nomes({ aba: "favoritos" }, ["4"]), ["Trancado"]);
  assert.deepEqual(nomes({ aba: "visitados" }), ["Fechado"]);
});

test("a etapa sai do que a ligação informou", () => {
  const e = (room: object, x: object = {}) => ({ room: { on: true, city: "", text: "", canReady: false, ...room }, ready: false, playing: false, game: false, ...x }) as Estado;
  assert.equal(etapaDe(e({ text: "Procurando a cidade..." })), "procurar");
  assert.equal(etapaDe(e({ text: "Cidade encontrada. Ligando os PCs..." })), "ligar");
  assert.equal(etapaDe(e({ city: "Vice" })), "preparar");
  assert.equal(etapaDe(e({ city: "Vice", canReady: true })), "entrar");
  assert.equal(etapaDe(e({}, { playing: true })), "jogar");
});
