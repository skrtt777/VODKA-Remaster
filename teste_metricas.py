from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess, os
from relatorio import analyze_csv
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
