from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess, os
from relatorio import analyze_csv,batches,timed_sections
host=Path('upstream/crates/larp-gpu/src/host.rs').read_text()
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
 subprocess.run([str(Path.home()/'.cargo/bin/rustc.exe'),'--edition=2024',str(p/'test.rs'),'-o',str(p/'test.exe')],check=True,cwd='upstream')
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
 assert x['fpsBase']==40 and x['janelas']==1 and x['extrasConfirmados']==2
 assert y['janelas']==1 and y['p99ms']==50 and y['quadrosBase']==2
 assert z['janelas']==1 and z['fpsSaidaMotor'] is None and z['janelasComSaida']==0
 assert not timed_sections(log,trace,35,10,1)['trechos'][0]['intervaloEncerrado']
 log.write_text('\n'.join(stages+['game save: operation failed',stages[2]]),encoding='utf-8')
 assert len(timed_sections(log,trace,0,10,1)['avisos'])==2
 print('Trechos em primeiro plano, limites, avisos e quadros adicionais OK')
 print('Janelas sincronizadas, lotes incompletos e filtros OK')
