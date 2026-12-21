from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess, os
from relatorio import analyze_csv,batches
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
 for old,new in [('min_draws=3000','min_draws=2999'),('dropped=0','dropped=1'),('making=0','making=1'),('window_ms=5000','window_ms=6501'),('p99_ms=50','p99_ms=nan')]:
    log.write_text(line.replace(old,new)+'2\n')
    assert not batches(log,trace,True)
 print('Janelas sincronizadas, lotes incompletos e filtros OK')
