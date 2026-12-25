// Testes do leitor local. Execute na raiz da beta com node tests/leitor.js.
"use strict";
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const page = fs.readFileSync(path.join(__dirname,"..","Ler-resumos.html"),"utf8");
const scripts = Array.from(page.matchAll(/<script>([\s\S]*?)<\/script>/g),m=>m[1]);
assert.equal(scripts.length,2);
assert.match(page,/default-src 'none'; connect-src 'none'/);
assert.doesNotMatch(page,/<(?:img|iframe|form|link|object|embed)\b|<script[^>]+\bsrc=|\b(?:fetch|sendBeacon|WebSocket|XMLHttpRequest|localStorage|sessionStorage|indexedDB|innerHTML|outerHTML|insertAdjacentHTML|eval)\b/i);
new vm.Script(scripts[1]);
const read = vm.runInNewContext(scripts[0]+"\nreadReport",Object.create(null),{timeout:1200});
const report = {schema:1,versao:"1.0.0",gpu:"AMD Radeon RX 7600",driver:"32.0.1.2",janelas:12,
  duracaoSegundos:60, medianaFPS:33.5, medianaApresentados:63.2, medianaP99ms:42,
  pausas50PorMinuto:0, janelasComGeracao:11, quadrosGeradosConfirmados:1554,
  geracaoMedida:{tecnologia:"fsr"}, ultimaEmJogo:{render:"1280x720",output:"1920x1080",fg:"fsr",scale:"fsr"},
  pcAtual:{processador:"AMD Ryzen 5",ramGiB:16,vramGiB:8,monitorHz:120,usuario:"naoExibir"},
  usoDeCPU:{total:70,jogo:51,outros:19}, pasta:"naoExibir"};
const decode = d => read(JSON.stringify(d),"json");
const omitted = {...report,gpu:"Desconhecida",driver:"—",adaptador:"desconhecido"};
const hidden = decode(omitted)[0];
assert.equal(hidden.gpu,"Placa não identificada");
assert.equal(hidden.driver,null);
assert.equal(hidden.base,33.5);
assert.match(hidden.warnings.join(" "),/Confirme o PC/);
assert.throws(()=>decode({...omitted,driver:"pasta"}));
assert.throws(()=>decode({...omitted,adaptador:"placa"}));
const initial = decode(report)[0];
assert.equal(initial.base,33.5);
assert.equal(initial.output,63.2);
assert.match(initial.caption,/FSR/);
assert.match(JSON.stringify(initial),/AMD Ryzen 5/);
assert.doesNotMatch(JSON.stringify(initial),/naoExibir/);
assert.equal(initial.stats[1][1],"0\/min");
const simulated = {...report,gpu:"NVIDIA GeForce RTX 4090",versao:"1.0.1",cenario:"sim3060",limiteVramMiB:12288,limiteConfirmadoMiB:12288,
  medianaFPS:52,medianaApresentados:52,quadrosGeradosConfirmados:0,janelasComGeracao:0,solicitado:{frame_generation:"off"},
  cargaAlta:{janelas:12,fpsUmPorCento:31,meta3060:{nativos60:0,escalaNativa:11}}};
const sim = decode(simulated)[0];
assert.match(sim.profile,/3060/);
assert.match(sim.gpu,/4090/);
assert.match(sim.warnings[0],/Simulação/);
assert.match(JSON.stringify(sim.details),/0 de 12.*11 com resolução/);
assert.match(JSON.stringify(sim.details),/12[.]288 MiB confirmados/);
assert.equal(decode({...report,medianaApresentados:null})[0].output,null);
assert.equal(decode({...report,janelas:0,medianaFPS:null})[0].base,null);
const heavy={janelas:24,intervalos:5400,segundos:120,acimaDe33ms:140,acimaDe50ms:3,acimaDe100ms:1,
  janelasMaisDensas:5,desenhosMinimos:9601.2,fpsBaseDensos:44.3,maiorIntervaloMs:154.23,
  desenhosDescartados:24,janelasEmCompilacao:2,meta3060:{escalaNativa:24,nativos60:0,acimaDe16ms:4500,foraDaResolucaoAlvo:2}};
const city={...simulated,cenario:"native",solicitado:{frame_generation:"off",texture_detail:"full",draw_scale:"100%",crowd_density:"100%",traffic_density:"100%"},cargaAlta:heavy};
const full={...city,cenario:"nativefull",mods:false,perfilAlteradoDuranteJogo:false,limiteVramMiB:0,
  solicitado:{...city.solicitado,upscaler:"dlss",upscaler_mode:"native",frame_rate:"default"}};
assert.match(decode(full)[0].profile,/Cidade a 100%/);
assert.match(decode({...full,solicitado:{...full.solicitado,upscaler:"fsr"}})[0].profile,/Cidade a 100%/);
for (const key of Object.keys(full.solicitado)){
  const changed={...full.solicitado};
  delete changed[key];
  assert.doesNotMatch(decode({...full,solicitado:changed})[0].profile,/Cidade a 100%/);
}
for (const diff of [{mods:true},{perfilAlteradoDuranteJogo:true},{solicitado:{...full.solicitado,draw_scale:"60%"}}])
  assert.doesNotMatch(decode({...full,...diff})[0].profile,/Cidade a 100%/);
assert.match(decode({...city,solicitado:{...city.solicitado,draw_scale:"60%",crowd_density:"50%",traffic_density:"45%"}})[0].profile,/Cidade leve/);
const pick=(s,key)=>decode(s)[0].details.find(([k])=>k===key)?.[1];
assert.equal(pick(city,"Média em carga alta"),"45 FPS reais · 22,22 ms por quadro");
assert.match(pick(city,"Mundo solicitado"),/distância 100%.*população 100%.*trânsito 100%.*texturas completas/);
assert.equal(pick(city,"Até 16,67 ms"),"900 de 5.400 quadros reais · 16,7%");
assert.match(pick(city,"Pior intervalo"),/154,23 ms/);
assert.match(pick(city,"Trechos mais densos"),/44,3 FPS.*5 janelas.*9.601/);
assert.match(pick(city,"Desenhos e compilação"),/24 descartes.*2 de 24/);
assert.match(decode(city)[0].warnings.join(" "),/fora da resolução solicitada/);
assert.equal(pick(simulated,"Até 16,67 ms"),undefined);
for(const extra of [{intervalos:0},{segundos:10},{intervalos:"5400"},{acimaDe33ms:4501},{acimaDe100ms:5},
    {meta3060:{acimaDe16ms:5401}},{meta3060:{acimaDe16ms:"dois"}},{meta3060:{acimaDe16ms:-1}}]){
  assert.equal(pick({...city,cargaAlta:{...heavy,...extra}},"Até 16,67 ms"),undefined);
}
const thresholds=(x)=>pick({...city,cargaAlta:{...heavy,acimaDe33ms:null,acimaDe50ms:0,acimaDe100ms:0,meta3060:{acimaDe16ms:x}}},"Até 16,67 ms");
assert.match(thresholds(0),/· 100%$/);
assert.match(thresholds(1),/· > 99,9%$/);
assert.match(thresholds(5399),/· < 0,1%$/);
assert.match(thresholds(5400),/· 0%$/);
assert.equal(pick({...city,solicitado:{texture_detail:"<segredo>",traffic_density:"1% segredo",draw_scale:"80%\ntexto"}},"Mundo solicitado"),undefined);
assert.match(decode({...report,codigoDeSaida:-2005270523,encerramento:"erro"})[0].warnings.join(" "),/DirectX/);
assert.doesNotMatch(decode({...report,codigoDeSaida:-1,encerramento:"erro"})[0].warnings.join(" "),/DirectX/);
assert.match(decode({...report,codigoDeSaida:-2005270522,encerramento:"gravacao"})[0].warnings.join(" "),/gravação/);
assert.doesNotMatch(decode({...report,codigoDeSaida:-2005270522,encerramento:"gravacao"})[0].warnings.join(" "),/DirectX/);
for(const janelas of [0,2]){
  for(const fim of [{encerramento:"gravacao"},{codigoDeSaida:-2005270523},{encerramento:"erro"},{encerramentoConfirmado:false}]){
    assert.doesNotMatch(decode({...report,janelas,duracaoSegundos:janelas*5,...fim})[0].warnings.join(" "),/Jogue|Use um trecho/);
  }
}
assert.match(decode({...report,janelas:0,medianaFPS:null})[0].warnings.join(" "),/Jogue com a campanha/);
const base={teste:"base",imagem:"off",geracao:"off",janelas:20,segundos:100,
  fpsBase:32,fpsSaidaMotor:32,p50ms:30,p95ms:35,p99ms:42,pausas50PorMinuto:1,pausas100PorMinuto:0};
const quality={...base,teste:"quality",imagem:"fsr"};
const fg={...quality,teste:"fg",geracao:"fsr",fpsSaidaMotor:57};
const rows=decode({...report,testes:[base,quality,fg]});
assert.equal(rows.map(r=>r.group).join(","),"session,base,quality,fg");
assert.equal(rows[3].output,57);
const stable={tipo:"Dimas-Vodka-estabilidade-1",gpu:report.gpu,driver:report.driver,versao:"1.0.1",aberturasSeguidas:10,melhorSequencia:10,
  maiorSemModsSegundos:7201,maiorComModsSegundos:90,falhas:0,naoConfirmadas:0,sessoes:Array(10).fill({})};
assert.equal(decode(stable)[0].stats[1][1],"120 min");
const txt = ["Dimas Vodka 0.5.9 | 20261201-123456-101-modo1","Xbox Series X","upscaler = fsr",
  "FSR FG | contextos criados: 4 | falhas com retorno aos quadros originais: 0",
  "Pausas registradas de pelo menos 1 s (inclui carregamento): 3",
  "FPS base medianos em 28 janelas com pelo menos 1000 desenhos/quadro: 36,75"].join("\r\n");
const legacy=read("\ufeff"+txt,"txt")[0];
assert.equal(legacy.output,null);
assert.equal(legacy.base,36.75);
assert.equal(legacy.stats[1][1],"3");
assert.doesNotMatch(JSON.stringify(legacy),/20261201/);
assert.equal(read(txt.split("FPS base")[0],"txt")[0].base,null);
for(const bad of [null,{},[],{...report,gpu:"AMD <script>"},{...report,driver:"pasta"},{...report,schema:2},
    {...report,janelas:"12"},{...report,duracaoSegundos:500},{...report,medianaFPS:-4},
    {...report,testes:[base,base]},{...report,testes:[{...base,janelas:4}]},
    {...report,testes:[{...fg,geracao:"off"}]},{...report,testes:[{...fg,p99ms:30}]},
    {...report,testes:[{...base,fpsSaidaMotor:64}]},{...stable,falhas:3}]){
  assert.throws(()=>decode(bad));
}
assert.throws(()=>read('{"schema":2,"\\u0073chema":1}',"json"),/repete uma chave/);
assert.throws(()=>read("arquivo particular","txt"),/TXT/);
assert.throws(()=>read("[".repeat(40)+"]".repeat(40),"json"));
assert.equal(decode({...report,pcAtual:{processador:"Intel <img src=x>"}})[0].details.some(d=>d[0]==="Processador"),false);
const tester={schema:1,tipo:"Dimas-Vodka-teste-1",versao:"1.0.10",modo:"GTA6 RP",encerrou:"abertura",resposta:"problema",problemas:["Fechou ou travou"],comentario:"Tela\u202e preta <b>",minutos:1.4,motor:["ERROR a"],rp:[],partida:null};
const told=decode(tester)[0];
assert.match(told.profile,/GTA6 RP.*Teve problema/);
assert.match(told.warnings.join(" "),/Fechou ou travou.*Tela preta <b>.*não abriu/);
assert.equal(told.details[0][1],"ERROR a");
assert.equal(decode({...tester,resposta:"bem",encerrou:"normal",partida:report})[0].base,33.5);
assert.throws(()=>decode({...tester,modo:"outro"}));
assert.throws(()=>decode({...tester,schema:2}));
console.log("Leitor local OK · desempenho, histórico 01–03, simulação, estabilidade, TXT, privacidade e rejeições");
