from pathlib import Path
from datetime import datetime
import argparse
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

def video_reading(fields):
    # Same DXGI samples as the Windows report. Never mix different instants.
    if fields.get('focus')!='active' or fields.get('gameplay')!='playing':
        return None
    raw=fields.get('vram_mib',''),fields.get('budget_mib','')
    if not all(re.fullmatch(r'[0-9]{1,9}',x) for x in raw):
        return None
    pair=tuple(map(int,raw))
    return pair if all(pair) else None

def video_report(pairs):
    valid=[pair for pair in pairs if pair]
    if not valid:
        return None
    peak,budget=max(valid,key=lambda p:p[0])
    return {
        'amostras':len(valid),
        'picoMiB':peak,
        'orcamentoNoPicoMiB':budget,
        'menorOrcamentoMiB':min(b for u,b in valid),
        'menorFolgaMiB':min(b-u for u,b in valid),
        'maiorPercentual':round(max(100.0*u/b for u,b in valid),1),
        'pertoDoLimite':sum(9*b<=10*u<=10*b for u,b in valid),
        'acimaDoLimite':sum(u>b for u,b in valid),
    }

def cpu_reading(fields):
    if fields.get('focus')!='active' or fields.get('gameplay')!='playing':
        return None
    raw=[fields.get('cpu_'+k,'') for k in ('total','game','other')]
    if not all(re.fullmatch(r'[0-9]{1,3}(?:\.[0-9]{1,6})?',x) for x in raw):
        return None
    total,game,other=map(float,raw)
    if not 0<=max(game,other)<=total<=100 or abs(total-game-other)>.011:
        return None
    return total,game,other


def cpu_report(rows):
    valid=[r for r in rows if r['cpu']]
    span=sum(r['ms'] for r in valid)
    if not span:
        return None
    data=dict(amostras=len(valid),segundos=round(span/1000,2))
    for i,key in enumerate(('total','jogo','outros')):
        data[key]=round(sum(r['cpu'][i]*r['ms'] for r in valid)/span,1)
    return data


def heavy_report(file,trace,required=True):
    """Separate from calibration. Count stalls and draws that had no pipeline."""
    rows=batches(file,trace,required,stress=True)
    if len(rows)<5:
        return None
    busy=sorted(rows,key=lambda r:(-r['avg_draws'],r['batch']))[:math.ceil(len(rows)/5)]
    worst=min(rows,key=lambda r:r['fps'])
    desired={r['batch']:r['frames'] for r in rows}
    total=sum(desired.values())
    low=peak=None
    if trace and trace.is_file() and 100<=total<=5000000:
        values,counts,invalid=trace_data(trace)
        if not invalid and all(counts.get(k)==n for k,n in desired.items()):
            selected=[]
            offset=0
            for b,n in counts.items():
                if b in desired:
                    selected.extend(values[offset:offset+n])
                offset+=n
            if len(selected)==total and all(selected):
                top=math.ceil(total/100)
                selected.sort(reverse=True)
                low=round(1e6*top/sum(selected[:top]),2)
                peak=selected[0]/1000
    flow=None
    if all(r['pipeline'] is not None for r in rows):
        indirect,early,unfinished=(sum(v) for v in zip(*(r['pipeline'] for r in rows)))
        flow=dict(descartesDiretos=sum(r['dropped'] for r in rows)-indirect,
                  descartesIndiretos=indirect,pedidosAntecipados=early,
                  pedidosSemRespostaImediata=unfinished)
    return dict(janelas=len(rows),segundos=round(sum(r['ms'] for r in rows)/1000,2),
                intervalos=total,janelasMaisDensas=len(busy),
                desenhosMinimos=round(busy[-1]['avg_draws'],2),desenhosNoPico=round(busy[0]['avg_draws'],2),
                fpsBaseDensos=round(st.median(r['fps'] for r in busy),2),
                fpsBaseMinimo=worst['fps'],loteMaisLento=worst['batch'],segundosDoLote=round(worst['ms']/1000,2),
                fpsUmPorCento=low,maiorIntervaloMs=peak,
                acimaDe50ms=sum(r['over50'] for r in rows),acimaDe100ms=sum(r['over100'] for r in rows),
                janelasEmCompilacao=sum(r['making']>0 for r in rows),
                janelasComDescartes=sum(r['dropped']>0 for r in rows),
                picoEmCompilacao=max(r['making'] for r in rows),
                desenhosDescartados=sum(r['dropped'] for r in rows),pipelines=flow)

def tracked_campaign(trace):
    if not trace:
        return False
    path=trace.with_suffix('.json')
    if not path.is_file():
        return False
    try:
        if path.stat().st_size>65536:
            return True
        info=json.loads(path.read_text(encoding='utf-8-sig'))
        return not isinstance(info,dict) or info.get('tracking',0) not in (0,1)
    except (OSError,ValueError,RecursionError):
        # Damaged metadata must never downgrade a tracked game to legacy mode.
        return True

def batches(file,trace=None,required=False,*,foreground=True,stress=False):
    if not file or not file.is_file():return []
    _,counts,invalid=trace_data(trace)
    validate=required or (trace and trace.is_file())
    tracked=tracked_campaign(trace)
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
            playing=d.get('gameplay',None if tracked else 'playing')=='playing'
            active=d.get('focus',None if tracked else 'active')=='active'
            making=int(d['making']);dropped=int(d['dropped'])
            avg_draws=float(d['draws']) if stress else draws
            if stress:
                allow=(d.get('gameplay')=='playing' and d.get('focus')=='active' and
                       0<=draws and 3000<=avg_draws<=999999999 and 0<=making<=999999999 and 0<=dropped<=999999999)
            else:
                allow=draws>=3000 and making==dropped==0
            ok=(playing and (not foreground or active) and allow and
                batch>1 and batch not in seen and frames==n and n>=2 and 4000<=ms<=6500 and fps>0 and
                0<=over100<=over50<=n and 0<=p50<=p95<=p99 and all(map(math.isfinite,(draws,fps,p99))) and
                (not validate or (not invalid and counts.get(batch)==n)))
            seen.add(batch)
            if not ok:continue
            out=d.get('present_fps','unknown')
            shown=float(out) if re.fullmatch(r'\d{1,8}(\.\d+)?',out) else None
            extra=d.get('generated','')
            parts=[d.get(key,'') for key in ('indirect_drops','early_pso','unfinished_pso')]
            pipeline=None
            if all(re.fullmatch(r'[0-9]{1,9}',value) for value in parts) and int(parts[0])<=dropped:
                pipeline=tuple(map(int,parts))
            rows.append(dict(batch=batch,fps=fps,p50=p50,p95=p95,p99=p99,draws=draws,ms=ms,
                             shown=shown,over50=over50,over100=over100,frames=frames,
                             memory=video_reading(d),cpu=cpu_reading(d),
                             avg_draws=avg_draws,making=making,dropped=dropped,pipeline=pipeline,
                             generated=int(extra) if re.fullmatch(r'[0-9]{1,9}',extra) else None))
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

def clock_value(line):
    if not re.match(r'^\d{4}-\d\d-\d\dT',line):
        return None
    try:
        t=datetime.fromisoformat(line.split(' ',1)[0].replace('Z','+00:00'))
    except ValueError:
        return None
    return t.timestamp() if t.tzinfo is not None else None

def timed_sections(log, trace, start, length, count):
    """Use complete, time-aligned foreground batches only. Return no raw log data."""
    if not (0 <= start <= 86400 and 5 <= length <= 86400 and 1 <= count <= 100):
        raise ValueError('Revise o início, a duração e a quantidade de trechos.')
    measurements={r['batch']:r for r in batches(log,trace,required=True)}
    sections=[[] for _ in range(count)]
    origin=latest=None
    seen=set()
    warnings=set()
    closed=False
    with log.open(encoding='utf-8',errors='replace') as f:
        for line in f:
            if re.search(r'panicked|fatal error|DXGI_ERROR_DEVICE|\bhost GPU failure:|\bdevice removed while checking relay fences\b|\bERROR\s+larp_gpu::host:\s+device removed:',line,re.I):
                warnings.add('falha do motor')
            if re.search('game save: (shutdown grace expired|console close timed out|operation failed)',line,re.I):
                warnings.add('falha de save')
            if 'DIMAS_SETTINGS_V1 live_profile_changed=1' in line:
                warnings.add('perfil alterado durante a partida')
            if 'title: ending (' in line:
                closed=True
            t=clock_value(line)
            if t is None:
                continue
            if origin is None:
                origin=t
            latest=t if latest is None else max(latest,t)
            if 'DIMAS_GPU_V1 ' not in line:
                continue
            match=re.search(r'\bbatch=(\d{1,9})\b',line)
            if not match:
                continue
            b=int(match.group(1))
            if b in seen:
                warnings.add('lote repetido')
                continue
            seen.add(b)
            row=measurements.get(b)
            if not row:
                continue
            end=t-origin
            begin=end-row['ms']/1000
            i=math.floor((begin-start)/length)
            if 0 <= i < count and end <= start+(i+1)*length:
                sections[i].append(row)
    if origin is None:
        raise ValueError('Registro sem horário UTC reconhecido.')
    elapsed=latest-origin
    result={'segundos':round(elapsed,2),'encerramentoRegistrado':closed,
            'avisos':sorted(warnings),'trechos':[],
            'cargaAltaNaSessao':heavy_report(log,trace)}
    for i,rows in enumerate(sections):
        begin=start+i*length
        seconds=sum(r['ms'] for r in rows)/1000
        def median(k):
            if not rows or any(r[k] is None for r in rows):
                return None
            return round(st.median(r[k] for r in rows),2)
        result['trechos'].append({
            'inicio':begin,'fim':begin+length,'intervaloEncerrado':elapsed>=begin+length,
            'janelas':len(rows),'segundosAceitos':round(seconds,2),
            'fpsBase':median('fps'),'fpsSaidaMotor':median('shown'),
            'p50ms':median('p50'),'p95ms':median('p95'),'p99ms':median('p99'),
            'pausas50':sum(r['over50'] for r in rows),'pausas100':sum(r['over100'] for r in rows),
            'quadrosBase':sum(r['frames'] for r in rows),
            'memoriaDeVideo':video_report(r['memory'] for r in rows),
            'usoDeCPU':cpu_report(rows),
            'extrasConfirmados':sum(r['generated'] or 0 for r in rows),
            'janelasComSaida':sum(r['shown'] is not None for r in rows),
            'janelasComGeracao':sum(bool(r['generated']) for r in rows),
        })
    return result

def section_command(args):
    folder=Path(args.instalacao)
    latest=(folder/'ultima.txt').read_text(encoding='utf-8-sig').strip()
    tag=args.sessao or latest
    if not re.fullmatch(r'[0-9]{8}-[0-9]{6}-[0-9]{3}-modo[0-3]',tag):
        raise ValueError('Identificador de sessão inválido.')
    archive=folder/'resultados'
    log=folder/'jogo.log' if tag==latest else archive/(tag+'.log')
    trace=archive/(tag+'.csv')
    if not log.is_file() or not trace.is_file():
        raise ValueError('Selecione uma sessão gravada com registro de tempos de quadro.')
    result=timed_sections(log,trace,args.inicio,args.duracao,args.quantidade)
    print(json.dumps(result,ensure_ascii=False,indent=2))

def main():
    files={p.stem:p for p in data.glob('*-modo?.log')}
    if (root/'ultima.txt').exists() and (root/'jogo.log').exists():files[(root/'ultima.txt').read_text().strip()]=root/'jogo.log'
    body=['''<!DOCTYPE html><meta charset="utf-8"><title>Remaster • Desempenho</title>
<style>body{background:#10121c;color:#eef1fa;font:16px/1.55 Segoe UI,sans-serif;margin:5% auto;width:90%;max-width:960px}article{background:#1d2236;padding:18px 26px;margin:18px 0;border-radius:12px}b,h2{color:#82eddb}small,p{color:#bcc7df}strong{font-size:23px;margin-right:24px}</style>
<b>DIMAS VODKA &nbsp; / &nbsp; 1.0.11 RC</b><h1>Comparação de sessões</h1>
<p>0 Referência · 1 CPU local · 2 Automático · 3 Envio antecipado</p>
<p>Medianas de janelas de 4 a 6,5 segundos com pelo menos 3 mil chamadas de desenho em cada amostra por quadro, sem pipelines em construção ou chamadas descartadas. A seleção reduz a influência de menus, mas não identifica a cena. Compare o mesmo trajeto e as mesmas opções. FPS renderizados excluem quadros gerados. Quando o motor informa o foco, só usamos janelas inteiras em primeiro plano. Os registros antigos sem janelas sincronizadas ficam fora das medianas.</p>''']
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
if __name__=='__main__':
    parser=argparse.ArgumentParser(description='Relatório local do Dimas Vodka')
    parser.add_argument('--instalacao', help='Pasta da instalação para medir trechos da última sessão com CSV. Sem esta opção, gera o HTML local.')
    parser.add_argument('--sessao',help='Identificador de sessão arquivada, sem extensão.')
    parser.add_argument('--inicio',type=int,default=210,help='Segundos a ignorar desde o primeiro registro do motor.')
    parser.add_argument('--duracao',type=int,default=300,help='Segundos em cada trecho.')
    parser.add_argument('--quantidade',type=int,default=3,help='Quantidade de trechos consecutivos.')
    args=parser.parse_args()
    if args.instalacao:
        try:
            section_command(args)
        except (ValueError,OSError) as e:
            parser.error(str(e))
    elif args.sessao:
        parser.error('Informe também --instalacao.')
    else:
        main()
