from pathlib import Path
import statistics as st, re, csv, html, sys, math
root=Path(__file__).resolve().parent
data=root/'resultados'
frame=re.compile(r'host: ([\d.]+) fps, ([\d.]+) ms/frame .*?, (\d+) draws/frame; dropped per frame: (\d+) without a host pipeline \((\d+) being made\)')
window=re.compile(r'times between presents over (\d+) frames: .*?95th percentile ([\d.]+), 99th ([\d.]+), longest ([\d.]+);.*total interval (\d+) us')
def summarize(file):
    rows=[]; last=None
    for line in file.read_text(errors='replace').splitlines():
        match=window.search(line)
        if match:
            last=match.groups()
            continue
        m=frame.search(line)
        if not m or not last:continue
        f,ms,n,drop,building=m.groups()
        count,p95,p99,peak,total=last;last=None
        if int(n)<1000 or int(drop)>0 or int(building)>0 or not 4000000<=int(total)<=6500000:continue
        rows.append((float(f),float(p95),float(p99),float(peak),int(n)))
    return rows
def analyze_csv(path):
    vals=[];seen=set()
    with path.open() as f:
        for rec in csv.DictReader(f):
            try: us=int(rec['interval_us']);b=int(rec['batch'])
            except (KeyError,TypeError,ValueError):continue
            seen.add(b);vals.append(us)
    if not vals:return 'Aguardando dados'
    vals.sort()
    return ('Sessão inteira, inclusive carregamento • %d intervalos • P99 %.1f ms • %d acima de 33,33 ms • %d acima de 50 ms • %d lotes ausentes' %
            (len(vals),vals[math.ceil(len(vals)*.99)-1]/1000,sum(x>33333 for x in vals),sum(x>50000 for x in vals),max(seen)-len(seen)))
def stalls(path):
    pauses=[]
    free=[]
    for line in path.open(encoding='utf-8',errors='replace'):
        if 'hitch: frame interval' in line:
            fields=dict(re.findall(r'(\w+_ms)=([0-9]+(?:\.[0-9]+)?)',line))
            dt=float(fields.get('dt_ms',0))
            if dt>=1000:
                pauses.append((dt,float(fields.get('thin_wait_ms',0)),float(fields.get('gpu_wait_ms',0))))
        mem=re.search(r'pc_ram_free_mb=(\d+)',line)
        if mem:free.append(int(mem[1]))
    info=f'Sessão completa, incluindo carregamento · Pausas ≥ 1 s registradas: {len(pauses)}'
    if pauses:
        duration,queue,gpu=[sum(col)/1000 for col in zip(*pauses)]
        info+=f' · Total {duration:.1f} s · Maior {max(pauses)[0]/1000:.1f} s · Espera na fila {queue:.1f} s · Espera de GPU {gpu:.1f} s'
    if free:info+=f' · RAM livre mínima amostrada {min(free)} MiB'
    return info

def main():
    files={p.stem:p for p in data.glob('*-modo?.log')}
    if (root/'ultima.txt').exists() and (root/'jogo.log').exists():files[(root/'ultima.txt').read_text().strip()]=root/'jogo.log'
    hist=root.parent/'GTAVI-Launcher'/'jogo.log'
    if hist.exists():files['Histórico do launcher anterior']=hist
    body=['''<!DOCTYPE html><meta charset="utf-8"><title>Remaster • Desempenho</title>
<style>body{background:#10121c;color:#eef1fa;font:16px/1.55 Segoe UI,sans-serif;margin:5% auto;width:90%;max-width:960px}article{background:#1d2236;padding:18px 26px;margin:18px 0;border-radius:12px}b,h2{color:#82eddb}small,p{color:#bcc7df}strong{font-size:23px;margin-right:24px}</style>
<b>VODKA REMASTER &nbsp; / &nbsp; 0.4.1</b><h1>Comparação de sessões</h1>
<p>0 Referência · 1 CPU local · 2 Automático · 3 Envio antecipado</p>
<p>Medianas de janelas de 4 a 6,5 segundos com pelo menos mil chamadas de desenho por quadro, sem pipelines em construção ou descartes por falta de pipeline. A seleção reduz a influência de menus, mas não identifica a cena. Compare o mesmo trajeto e as mesmas opções. FPS renderizados excluem quadros gerados.</p>''']
    for tag,path in sorted(files.items(),reverse=True):
        rows=summarize(path)
        body.append('<article><h2>'+html.escape(tag)+'</h2>')
        body.append('<p>'+stalls(path)+'</p>')
        if rows:
            fps,a,b,peak,draw=[st.median(col) for col in zip(*rows)]
            summary=f'{len(rows)} janelas · {fps:.1f} FPS · P95 {a:.1f} ms · P99 {b:.1f} ms · {draw:.0f} desenhos/quadro'
            print(tag,summary)
            body.append(f'<strong>{fps:.1f} FPS</strong><strong>P95 {a:.1f} ms</strong><strong>P99 {b:.1f} ms</strong><p>{len(rows)} janelas · {draw:.0f} desenhos por quadro</p>')
        else:body.append('Sem janelas elegíveis neste registro.')
        trace=data/(tag+'.csv')
        if trace.exists():body.append('<small>'+analyze_csv(trace)+'</small>')
        body.append('</article>')
    (root/'Comparacao.html').write_text(''.join(body),encoding='utf-8')
if __name__=='__main__':main()
