from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess, os
from relatorio import analyze_csv,batches,timed_sections
root=Path(os.environ.get('REMASTER_COMPILATION_ROOT',Path(__file__).resolve().parent/'upstream')).resolve(strict=True)
host=(root/'crates/larp-gpu/src/host.rs').read_text(encoding='utf-8')
fn=host[host.index('fn remaster_capture()'):host.index("/// The frame rate, shown in the window")]
with TemporaryDirectory() as d:
 p=Path(d)
 (p/'test.rs').write_text(fn+"""
fn main(){
 let tx=remaster_capture().unwrap();
 assert!(remaster_capture().is_none());
 tx.try_send((1,vec![16_666,33_333,33_334,50_000,50_001])).unwrap();
 tx.try_send((3,vec![12_000])).unwrap();
 drop(tx);
 for _ in 0..200{
    let path=std::env::var("REMASTER_FRAME_CSV").unwrap();
    if std::fs::read_to_string(path).unwrap().contains("3,12000"){return;}
    std::thread::sleep(std::time::Duration::from_millis(10));
 }
 panic!("timeout");
}""")
 subprocess.run([str(Path.home()/'.cargo/bin/rustc.exe'),'--edition=2024',str(p/'test.rs'),'-o',str(p/'test.exe')],check=True,cwd=root)
 trace=p/'test.csv'
 subprocess.run([str(p/'test.exe')],env=dict(os.environ,REMASTER_FRAME_CSV=str(trace)),check=True)
 report=analyze_csv(trace)
 print(report)
 assert '3 acima de 33' in report and '1 acima de 50' in report and '1 lotes ausentes' in report

 # A truncated trace, missing log or first window cannot calibrate the estimates.
 log=p/'game.log'
 assert not batches(log)
 line='DIMAS_GPU_V1 frames=2 intervals=2 window_ms=5000 min_draws=3000 dropped=0 making=0 base_fps=40 present_fps=79.7 p50_ms=25 p95_ms=30 p99_ms=50 over50=1 over100=0 batch='
 log.write_text(line+'1\n'+line+'2\n')
 assert len(batches(log))==1 and batches(log)[0]['shown']==79.7
 assert not batches(log,trace,True)
 trace.write_text('batch,interval_us\n2,15200\n2,15655\n')
 assert len(batches(log,trace,True))==1
 for state in ('inactive','mixed','unknown','invalid','playing'):
    log.write_text(line.replace('min_draws=3000','min_draws=3659')+'2 gameplay='+state+'\n')
    assert bool(batches(log,trace,True))==(state=='playing')
 for old,new in [('min_draws=3000','min_draws=2999'),('dropped=0','dropped=1'),('making=0','making=1'),('window_ms=5000','window_ms=6501'),('p99_ms=50','p99_ms=nan')]:
    log.write_text(line.replace(old,new)+'2\n')
    assert not batches(log,trace,True)
 # Only windows contained in a single section count. Exclude background batches.
 trace.write_text('batch,interval_us\n'+''.join(f'{i},15200\n{i},15655\n' for i in range(2,7)))
 stages=['2026-12-21T00:00:00.000000Z INFO início']
 for i,t in enumerate([5,10,15,22,30],2):
    fg='unknown' if i==6 else '2'
    status='background' if i==3 else 'active'
    row=line+str(i)+f' generated={fg} focus={status}'
    if i==6:row=row.replace('present_fps=79.7','present_fps=unknown')
    stages.append(f'2026-12-21T00:00:{t:02d}.000000Z INFO {row}')
 stages.append('2026-12-21T00:00:31Z INFO title: ending (suspended)')
 log.write_text('\n'.join(stages),encoding='utf-8')
 assert len(batches(log,trace,True))==4
 raw=timed_sections(log,trace,0,10,3)
 x,y,z=raw['trechos']
 assert raw['encerramentoRegistrado'] and not raw['avisos']
 for failure in ('larp: host GPU failure: device removed while checking relay fences',
                 'ERROR larp_gpu::host: device removed: erro do dispositivo (0x887A0006)'):
  log.write_text(failure+'\n'+'\n'.join(stages),encoding='utf-8')
  assert timed_sections(log,trace,0,10,3)['avisos']==['falha do motor']
 log.write_text('INFO gameinput: device removed: mouse\n'+'\n'.join(stages),encoding='utf-8')
 assert not timed_sections(log,trace,0,10,3)['avisos']
 log.write_text('\n'.join(stages),encoding='utf-8')
 assert x['fpsBase']==40 and x['janelas']==1 and x['extrasConfirmados']==2
 assert y['janelas']==1 and y['p99ms']==50 and y['quadrosBase']==2
 assert z['janelas']==1 and z['fpsSaidaMotor'] is None and z['janelasComSaida']==0
 assert not timed_sections(log,trace,35,10,1)['trechos'][0]['intervaloEncerrado']
 from relatorio import video_report, video_reading
 assert not x['memoriaDeVideo']
 # Novas versões exigem estado explícito de campanha e foco.
 marker=trace.with_suffix('.json')
 marker.write_text('{"tracking":2}')
 assert not batches(log,trace,True)
 game='\n'.join(stages).replace('focus=','gameplay=playing vram_mib=6673 budget_mib=21840 focus=')
 log.write_text(game,encoding='utf-8')
 sample=timed_sections(log,trace,0,10,3)['trechos'][0]['memoriaDeVideo']
 assert sample['amostras']==1 and sample['maiorPercentual']==30.6 and sample['picoMiB']==6673
 log.write_text(game.replace('focus=active',''),encoding='utf-8')
 assert not batches(log,trace,True)
 marker.write_text('{')
 assert not batches(log,trace,True)
 marker.unlink()
 assert not video_reading(dict(focus='active',gameplay='inactive',vram_mib='7600',budget_mib='8500'))
 assert not video_reading(dict(focus='active',gameplay='playing',vram_mib='7600',budget_mib='0'))
 assert not video_reading(dict(focus='background',gameplay='playing',vram_mib='7600',budget_mib='8000'))
 assert video_report([None,(7600,8100),(6300,7000),(6500,6500),(6000,5800),(7300,7000)])=={
   'amostras':5,'picoMiB':7600,'orcamentoNoPicoMiB':8100,'menorOrcamentoMiB':5800,
   'menorFolgaMiB':-300,'maiorPercentual':104.3,'pertoDoLimite':3,'acimaDoLimite':2}
 print('VRAM por trecho, foco e metadados obrigatórios na campanha atual OK')
 log.write_text('\n'.join(stages+['game save: operation failed',stages[2]]),encoding='utf-8')
 assert len(timed_sections(log,trace,0,10,1)['avisos'])==2
 with log.open('a',encoding='utf-8') as f:f.write('\nDIMAS_SETTINGS_V1 live_profile_changed=1\n')
 assert 'perfil alterado durante a partida' in timed_sections(log,trace,0,10,1)['avisos']
 print('Trechos em primeiro plano, limites, avisos e quadros adicionais OK')
 print('Janelas sincronizadas, lotes incompletos e filtros OK')

 # Conjunto independente com a mesma distribuição usada no leitor do painel.
 from relatorio import heavy_report,cpu_reading,cpu_report
 focus=dict(focus='active',gameplay='playing')
 nums=dict(cpu_total='80',cpu_game='50',cpu_other='30')
 assert cpu_reading(focus|nums)==(80,50,30)
 assert not cpu_reading(focus|nums|dict(focus='background'))
 assert not cpu_reading(focus|nums|dict(cpu_game='60'))
 assert not cpu_reading(focus|nums|dict(cpu_other='nan'))
 assert not cpu_reading(focus|nums|dict(gameplay='mixed'))
 assert not cpu_reading(focus|nums|dict(cpu_total='110'))
 assert cpu_report([dict(ms=4000,cpu=(80,50,30)),dict(ms=6000,cpu=(90,40,50))])==dict(amostras=2,segundos=10,total=86,jogo=44,outros=42)
 samples=[]; raw=['batch,interval_us']
 for b,draw,fps in zip(range(1,12),[8001,3900,5000,7000,7400,4500,5000,6000,4010,8000,9200],[1,41,30,15,2,40,39,35,40,5,3]):
    fg='background' if b==3 else 'mixed' if b==11 else 'active'
    scene='inactive' if b==5 else 'mixed' if b==10 else 'playing'
    samples.append(f'DIMAS_GPU_V1 batch={b} frames=200 intervals=200 base_fps={fps} present_fps=80 window_ms=5000 p50_ms=25 p95_ms=32 p99_ms=41 draws={draw} min_draws=3000 making={2 if b==4 else 0} dropped={int(b==4)} focus={fg} gameplay={scene} over50={int(b==4)} over100=0')
    for i in range(1,201):
        us=100000 if b==4 and i==1 else 40000 if b==4 and i<=12 else 500000 if b in (1,3,5,10,11) else 25000
        raw.append(f'{b},{us}')
 log.write_text('\n'.join(samples),encoding='utf8')
 trace.write_text('\n'.join(raw),encoding='utf8')
 heavy=heavy_report(log,trace)
 assert heavy==dict(janelas=6,segundos=30,intervalos=1200,janelasMaisDensas=2,
                    desenhosMinimos=6000,desenhosNoPico=7000,fpsBaseDensos=25,fpsBaseMinimo=15,
                    loteMaisLento=4,segundosDoLote=5,fpsUmPorCento=22.22,maiorIntervaloMs=100,
                    acimaDe50ms=1,acimaDe100ms=0,janelasEmCompilacao=1,janelasComDescartes=1,
                    picoEmCompilacao=2,desenhosDescartados=1,pipelines=None)
 assert 4 not in [r['batch'] for r in batches(log,trace,True)]
 assert heavy_report(log,None,required=False)['fpsUmPorCento'] is None
 extended=[line+f" indirect_drops={int(i==4)} early_pso=3 unfinished_pso={int(i==4)}" for i,line in enumerate(samples,1)]
 log.write_text('\n'.join(extended),encoding='utf8')
 assert heavy_report(log,trace)['pipelines']==dict(descartesDiretos=0,descartesIndiretos=1,pedidosAntecipados=18,pedidosSemRespostaImediata=1)
 for bad in ['indirect_drops=5','indirect_drops=bad','indirect_drops=0.1','unknown=0']:
    log.write_text('\n'.join(extended).replace('indirect_drops=1',bad),encoding='utf8')
    assert heavy_report(log,trace)['pipelines'] is None
 log.write_text('\n'.join(samples),encoding='utf8')
 raw.pop(601)
 trace.write_text('\n'.join(raw),encoding='utf8')
 assert heavy_report(log,trace)['janelas']==5
 trace.write_text('\n'.join(raw+['inválido']),encoding='utf8')
 assert not heavy_report(log,trace)
 print('CPU ponderada e carga em primeiro plano com os descartes e o 1% low OK')
