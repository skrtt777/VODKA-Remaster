from pathlib import Path
import statistics as st, re, csv, html, sys, math, json
root=Path(__file__).resolve().parent
data=root/'resultados'
def trace_data(path):
    """Keep raw whole-session intervals separate from verified gameplay windows."""
    values=[]; counts={}; invalid=0; prev=0
    if path and path.exists():
        with path.open(encoding='utf-8-sig', errors='replace', newline='') as f:
            rows=csv.DictReader(f)
            if rows.fieldnames!=['batch','interval_us']:
                return [],{},1
            for rec in rows:
                try:
                    us=int(rec['interval_us']);b=int(rec['batch'])
                    if None in rec or b < max(1,prev) or not 0<=us<=4294967295:raise ValueError()
                except (KeyError,TypeError,ValueError):
                    invalid+=1
                    continue
                values.append(us); counts[b]=counts.get(b,0)+1;prev=b
    return values,counts,invalid

def batches(file,trace=None,required=False):
    if not file or not file.is_file():return []
    _,counts,invalid=trace_data(trace)
    validate=required or (trace and trace.is_file())
    seen=set()
    rows=[]
    for line in file.open(encoding='utf-8',errors='replace'):
        if 'DIMAS_GPU_V1 ' not in line:continue
        d=dict(pair.split('=',1) for pair in line.split('DIMAS_GPU_V1 ',1)[1].split() if '=' in pair)
        try:
            batch=int(d['batch']);frames=int(d['frames']);n=int(d['intervals'])
            draws=float(d['min_draws']);ms=float(d['window_ms']);fps=float(d['base_fps'])
            p50,p95,p99=(float(d[k]) for k in ('p50_ms','p95_ms','p99_ms'))
            over50,over100=int(d['over50']),int(d['over100'])
            ok=(batch>1 and batch not in seen and frames==n and n>=2 and draws>=3000 and
                int(d['making'])==int(d['dropped'])==0 and 4000<=ms<=6500 and fps>0 and
                0<=over100<=over50<=n and 0<=p50<=p95<=p99 and all(map(math.isfinite,(draws,fps,p99))) and
                (not validate or (not invalid and counts.get(batch)==n)))
            seen.add(batch)
            if not ok:continue
            out=d.get('present_fps','unknown')
            shown=float(out) if re.fullmatch(r'\d{1,8}(\.\d+)?',out) else None
            rows.append(dict(batch=batch,fps=fps,p50=p50,p95=p95,p99=p99,draws=draws,ms=ms,shown=shown,over50=over50,over100=over100))
        except (KeyError,TypeError,ValueError):continue
    return rows

def summarize(file,trace=None,required=False):
    return [(r['fps'],r['p95'],r['p99'],r['p50'],r['draws']) for r in batches(file,trace,required)]

def analyze_csv(path):
    vals,counts,invalid=trace_data(path)
    if not vals:return 'CSV inválido ou vazio' if invalid else 'Aguardando dados'
    vals.sort()
    return ('Sessão inteira, inclusive carregamento • %d intervalos • P99 %.1f ms • %d acima de 33,33 ms • %d acima de 50 ms • %d lotes ausentes • %d linhas inválidas' %
            (len(vals),vals[math.ceil(len(vals)*.99)-1]/1000,sum(x>33333 for x in vals),sum(x>50000 for x in vals),max(counts)-len(counts),invalid))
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
    body=['''<!DOCTYPE html><meta charset="utf-8"><title>Remaster • Desempenho</title>
<style>body{background:#10121c;color:#eef1fa;font:16px/1.55 Segoe UI,sans-serif;margin:5% auto;width:90%;max-width:960px}article{background:#1d2236;padding:18px 26px;margin:18px 0;border-radius:12px}b,h2{color:#82eddb}small,p{color:#bcc7df}strong{font-size:23px;margin-right:24px}</style>
<b>DIMAS VODKA &nbsp; / &nbsp; 0.9.0 beta</b><h1>Comparação de sessões</h1>
<p>0 Referência · 1 CPU local · 2 Automático · 3 Envio antecipado</p>
<p>Medianas de janelas de 4 a 6,5 segundos com pelo menos 3 mil chamadas de desenho em cada amostra por quadro, sem pipelines em construção ou descartes por falta de pipeline. A seleção reduz a influência de menus, mas não identifica a cena. Compare o mesmo trajeto e as mesmas opções. FPS renderizados excluem quadros gerados. Os registros antigos sem janelas sincronizadas ficam fora das medianas.</p>''']
    for tag,path in sorted(files.items(),reverse=True):
        if not re.fullmatch(r'\d{8}-\d{6}-\d{3}-modo[0-3]',tag):continue
        trace=data/(tag+'.csv')
        meta=data/(tag+'.json')
        try:required=json.loads(meta.read_text(encoding='utf-8-sig')).get('record',False)
        except (OSError,ValueError,AttributeError):required=False
        rows=batches(path,trace,required)
        body.append('<article><h2>'+html.escape(tag)+'</h2>')
        body.append('<p>'+stalls(path)+'</p>')
        if rows:
            fps,p50,a,b=[st.median(r[k] for r in rows) for k in ('fps','p50','p95','p99')]
            shown=[r['shown'] for r in rows if r['shown'] is not None]
            rate=sum(r['ms'] for r in rows)/60000
            output=f'{st.median(shown):.1f} FPS de saída' if len(shown)==len(rows) else 'Saída sem confirmação completa'
            print(tag,len(rows),f'janelas · {fps:.1f} FPS base · P99 {b:.1f} ms')
            body.append(f'<strong>{fps:.1f} FPS base</strong><strong>{output}</strong><p>{len(rows)} janelas · P50 {p50:.1f} ms · P95 {a:.1f} ms · P99 {b:.1f} ms</p>')
            body.append('<p>Pausas por minuto · '+ ' · '.join(f'{sum(r[k] for r in rows)/rate:.2f} acima de {k[4:]} ms' for k in ('over50','over100'))+'</p>')
        else:body.append('Sem janelas elegíveis neste registro.')
        trace=data/(tag+'.csv')
        if trace.exists():body.append('<small>'+analyze_csv(trace)+'</small>')
        body.append('</article>')
    (root/'Comparacao.html').write_text(''.join(body),encoding='utf-8')
if __name__=='__main__':main()
