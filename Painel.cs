using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Text;
using System.IO;
using System.Text;
using System.Text.RegularExpressions;
using System.Globalization;
using System.Runtime.InteropServices;
using System.Windows.Forms;
using System.Web.Script.Serialization;
using System.Threading;

sealed class Painel : Form {
 [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
 [DllImport("user32.dll")] static extern bool GetClientRect(IntPtr h,out Rectangle rect);
 [DllImport("user32.dll")] static extern bool ClientToScreen(IntPtr h,ref Point p);
 [DllImport("user32.dll")] static extern bool RegisterHotKey(IntPtr h,int id,uint mods,uint vk);
 [DllImport("user32.dll")] static extern bool UnregisterHotKey(IntPtr h,int id);
 [DllImport("user32.dll")] static extern bool SetProcessDPIAware();
 [DllImport("user32.dll")] static extern bool SetProcessDpiAwarenessContext(IntPtr value);
 static void UsePerMonitorPixels(){
    try{if(SetProcessDpiAwarenessContext(new IntPtr(-4)))return;}
    catch(EntryPointNotFoundException){}
    SetProcessDPIAware();
 }
 [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h,int command);
 readonly Process game;
 readonly string file;
 readonly System.Windows.Forms.Timer timer=new System.Windows.Forms.Timer();
 static readonly string home=AppDomain.CurrentDomain.BaseDirectory;
 static readonly CultureInfo inv=CultureInfo.InvariantCulture;
 static readonly Regex resolutionIndex=new Regex(@"""Resolution""\s*:\s*(\d{1,2})(?=\s*[,}])",RegexOptions.Compiled|RegexOptions.IgnoreCase);
 static readonly string[] outputs={"3840 × 2160","2560 × 1440","1920 × 1080","1280 × 720","1280 × 800","1664 × 936","1680 × 1050","1920 × 1200","2560 × 1600","3440 × 1440","3840 × 2400"};
 static readonly Regex sample=new Regex(@"\b(\d+) fps\s+([0-9]+(?:\.[0-9]+)?) ms/frame",RegexOptions.Compiled);
 // The title reports base FPS only. Driver presentation counters use the same
 // time window on both providers; a recent DLSS multiplier is an estimate.
 sealed class GpuWindow {
    public DateTime stamp;
    public double baseRate,outRate;
    public string scale,scaleVersion,generator,fgVersion,reflex,vram,budget,fallback;
    public string focus,antiLag,gameplay;
    public bool preparing,lightScene,unavailablePipeline,hasCounts;
    public bool Away{get{return focus=="background"||focus=="mixed";}}
    public bool Playable{get{return hasCounts&&focus=="active"&&gameplay=="playing"&&!preparing&&!lightScene&&!unavailablePipeline;}}
    public string SceneLabel{
       get{
          if(Away)return "SEM FOCO";
          if(preparing)return "PREPARANDO";
          if(gameplay=="inactive")return "MENU / PAUSA";
          if(gameplay=="mixed")return "TRANSIÇÃO";
          if(gameplay!="playing")return "CENA INCERTA";
          if(lightScene)return "CENA LEVE";
          if(unavailablePipeline)return "DESCARTES";
          return "";
       }
    }
    public string scaleRequested,fgRequested,p50,p95,p99,render,output,neuralFrames,generated;
    public bool Fresh(DateTime now){return now>=stamp&&(now-stamp).TotalSeconds<=9;}
    static string Token(Dictionary<string,string> fields,string key,string allowed){
       string v;
       return fields.TryGetValue(key,out v)&&Regex.IsMatch(v,"^(?:"+allowed+")\\z",RegexOptions.CultureInvariant)?v:"unknown";
    }
    public static GpuWindow Parse(string raw,DateTime time){
       const string marker="DIMAS_GPU_V1 ";
       int i=raw.IndexOf(marker,StringComparison.Ordinal);
       if(i<0||raw.Length>2048)return null;
       var fields=new Dictionary<string,string>();
       foreach(string part in raw.Substring(i+marker.Length).Trim().Split(' ')){
          int j=part.IndexOf('=');
          if(j<1)continue;
          string k=part.Substring(0,j);
          if(fields.ContainsKey(k))return null;
          fields[k]=part.Substring(j+1);
       }
       const string rate=@"[0-9]{1,4}(?:\.[0-9]{1,6})?";
       const string backend="dlss|fsr|xess|mixed|off";
       const string ver=@"[0-9]{1,5}(?:\.[0-9]{1,5}){1,3}";
       double rendered,shown,draws;
       bool validDraws=double.TryParse(Token(fields,"min_draws",@"[0-9]{1,9}(?:\.[0-9]{1,6})?"),NumberStyles.Float,inv,out draws);
       string making=Token(fields,"making","[0-9]{1,9}"),drops=Token(fields,"dropped","[0-9]{1,9}");
       if(!double.TryParse(Token(fields,"base_fps",rate),NumberStyles.Float,inv,out rendered)||rendered<=0)return null;
       if(!double.TryParse(Token(fields,"present_fps",rate),NumberStyles.Float,inv,out shown)||shown<=0)shown=0;
       return new GpuWindow{
          stamp=time,baseRate=rendered,outRate=shown,
          focus=Token(fields,"focus","active|background|mixed"),
          gameplay=Token(fields,"gameplay","playing|inactive|mixed"),
          antiLag=Token(fields,"antilag","on|off"),
          hasCounts=validDraws&&making!="unknown"&&drops!="unknown",
          preparing=making!="0"&&making!="unknown",lightScene=validDraws&&draws<3000,
          unavailablePipeline=drops!="0"&&drops!="unknown",
          scale=Token(fields,"scale",backend),scaleVersion=Token(fields,"scale_ver",ver),
          generator=Token(fields,"fg",backend),fgVersion=Token(fields,"fg_ver",ver),
          reflex=Token(fields,"reflex","off|on|boost"),
          vram=Token(fields,"vram_mib","[0-9]{1,7}"),budget=Token(fields,"budget_mib","[0-9]{1,7}"),
          fallback=Token(fields,"fallback","yes|no"),
          scaleRequested=Token(fields,"scale_req",backend+"|auto"),fgRequested=Token(fields,"fg_req",backend+"|auto"),
          p50=Milliseconds(fields,"p50_ms"),p95=Milliseconds(fields,"p95_ms"),p99=Milliseconds(fields,"p99_ms"),
          render=Token(fields,"render",@"\d{2,5}x\d{2,5}"),output=Token(fields,"output",@"\d{2,5}x\d{2,5}"),
          neuralFrames=Token(fields,"nr_frames",@"\d{1,6}"),generated=Token(fields,"generated",@"\d{1,6}")
       };
    }
    static string Milliseconds(Dictionary<string,string> fields,string key){
       double t;
       return double.TryParse(Token(fields,key,@"\d{1,6}(?:\.\d{1,6})?"),NumberStyles.Float,inv,out t)?t.ToString("0.0",CultureInfo.GetCultureInfo("pt-BR")):"—";
    }
    public static string Label(string val){
       if(val=="unknown")return "—";
       if(val=="off")return "Desl.";
       if(val=="mixed")return "Misto";
       return val.ToUpperInvariant();
    }
    public string ScaleText(){
       return Label(scale)+(scaleVersion=="unknown"?"":" "+scaleVersion);
    }
    public string FgText(){
       return Label(generator)+(fgVersion=="unknown"?"":" "+fgVersion);
    }
 }
 volatile GpuWindow latestGpu;
 long logOffset=-1,lastGpuCheck=-2000;
 int checkingGpu;
 GpuWindow CurrentGpu(){
    var window=latestGpu;
    return window!=null&&window.Fresh(DateTime.UtcNow)?window:null;
 }
 void ReadGpuLog(){
    // Bound the read cost independently of session length. Only complete new
    // lines can refresh the timestamps so unrelated log writes stay harmless.
    using(var stream=new FileStream(logPath,FileMode.Open,FileAccess.Read,FileShare.ReadWrite|FileShare.Delete)){
       long end=stream.Length;
       if(logOffset>end){latestGpu=null;logOffset=-1;}
       if(logOffset==end)return;
       long start=Math.Max(Math.Max(0,end-65536),logOffset);
       bool clipped=start>0&&start!=logOffset;
       stream.Position=start;
       byte[] bytes=new byte[(int)(end-start)];int n=0,count;
       while(n<bytes.Length&&(count=stream.Read(bytes,n,bytes.Length-n))>0)n+=count;
       if(n==0)return;
       int complete=Array.LastIndexOf(bytes,(byte)'\n',n-1,n);
       if(complete<0)return;
       logOffset=start+complete+1;
       var text=Encoding.UTF8.GetString(bytes,0,complete+1);
       string[] lines=text.Split('\n');
       for(int i=lines.Length-2;i>=(clipped?1:0);i--){
          if(!lines[i].Contains("DIMAS_GPU_V1 "))continue;
          DateTime observed=File.GetLastWriteTimeUtc(logPath),stamp;
          int sep=lines[i].IndexOf(' ');
          if(sep>0&&DateTime.TryParse(lines[i].Substring(0,sep),inv,DateTimeStyles.AdjustToUniversal|DateTimeStyles.AssumeUniversal,out stamp))observed=stamp;
          latestGpu=GpuWindow.Parse(lines[i],observed);
          return;
       }
    }
 }
 void RequestGpu(){
    long now=clock.ElapsedMilliseconds;
    if(now-lastGpuCheck<1400||Interlocked.CompareExchange(ref checkingGpu,1,0)!=0)return;
    lastGpuCheck=now;
    ThreadPool.QueueUserWorkItem(delegate{
       try{ReadGpuLog();}
       catch(IOException){}catch(UnauthorizedAccessException){}
       finally{Interlocked.Exchange(ref checkingGpu,0);}
    });
 }

 const int width=492,top=175,row=40,height=744,visibleRows=8;
 readonly string[] tabs={"Câmera","Vídeo","NVIDIA","AMD","Mundo","Ajustes","Avançado","Otimizar","Mods"};
 readonly string[] menuData={"first_person:Primeira pessoa|first_person_fov:Campo de visão|VehicleAutoCenter:Centralizar ao dirigir|Sensitivity:Sensibilidade da câmera|AimSensitivity:Sensibilidade da mira|InvertY:Inverter eixo vertical|counter:Monitor de FPS|corner:Posição do monitor",
"Resolution:Resolução|display_mode:Modo de exibição|frame_rate:Limite de FPS|sync_interval:Intervalo de sincronização|upscaler_sharpening:Nitidez|upscaler_sharpener:Filtro de nitidez",
"nvQuality:DLSS · Qualidade|nvFG:DLSS · Geração de quadros|reflex:NVIDIA Reflex|ray_reconstruction:Reconstrução de raios|neural_rendering:Renderização neural|neural_rendering_scale:Escala neural|frame_warp:Frame Warp|frame_warp_reach:Alcance do Frame Warp",
"amdQuality:FSR · Qualidade|amdFG:FSR · Geração de quadros|gpu:Perfil Radeon",
"draw_scale:Distância de desenho|crowd_density:Pedestres|traffic_density:Trânsito|texture_detail:Detalhe das texturas|motion_blur:Desfoque de movimento|motion_blur_limit:Limite de desfoque|motion_blur_scale:Intensidade do desfoque|depth_of_field:Profundidade de campo|vignette:Vinheta|aim_vignette:Vinheta de mira|dark_edges:Bordas escuras|heat_haze:Ondulação de calor|scaling_mode:Escala interna|taa:Antisserrilhamento TAA|rain_fix:Correção da chuva",
"gamma:Gama|hdr:HDR|hdr_peak_brightness:Pico de brilho HDR|hdr_black_level:Nível de preto HDR|hdr_brightness:Brilho HDR|hdr_paper_white:Branco do HUD|left_stick_sensitivity:Sensibilidade esquerda|left_stick_curve:Curva esquerda|right_stick_sensitivity:Sensibilidade direita|right_stick_curve:Curva direita|panel_scale:Escala do monitor nativo|perf_alerts:Alertas de desempenho|panel_position:Posição do monitor nativo|menu_scale:Escala do menu nativo|overlay_opacity:Opacidade do menu nativo",
"upscaler:Técnica de imagem|upscaler_mode:Qualidade da imagem|frame_generator:Técnica de geração|frame_generation:Geração de quadros","priority:Prioridade no Windows|refresh:Atualização do painel|plan:Perfil de mundo|bench:Teste de 30 segundos|cpu:CPU do jogo|ram:RAM do jogo|latest:Último · média / menor leitura|previous:Anterior · média / menor leitura"};
 int tab,scroll,hud,corner;
 string[] items,names;
 string video,prefs,monitor;
 // The same declaration drives launcher and F4 labels, value order and restart flags.
 sealed class Definition {
    public string label {get;set;}
    public string group {get;set;}
    public string[] items {get;set;}
    public bool restart {get;set;}
 }
 readonly Dictionary<string,Definition> catalog=new Dictionary<string,Definition>(StringComparer.Ordinal);
 readonly HashSet<string> experimental=new HashSet<string>();
 readonly List<string> advanced=new List<string>();
 readonly string settingsLock;
 readonly Dictionary<string,string> snapshots=new Dictionary<string,string>(StringComparer.OrdinalIgnoreCase);
 string Snapshot(string path,bool required){
    if(File.Exists(path))CheckPath(path);
    string text=required||File.Exists(path)?File.ReadAllText(path):"";
    snapshots[path]=text;return text;
 }
 string Original(string path){
    string read;
    if(!snapshots.TryGetValue(path,out read))throw new IOException("Perfil não lido");
    if(File.Exists(path)){CheckPath(path);if(File.ReadAllText(path)!=read)throw new IOException("Edição simultânea");}
    else if(read!="")throw new IOException("Arquivo removido");
    return read;
 }
 bool ready,legacyCatalog;
 static readonly string themeValue=Environment.GetEnvironmentVariable("REMASTER_HUD_THEME")??"";
 static readonly bool cyan=themeValue=="cyan";
 static readonly bool customTheme=Regex.IsMatch(themeValue,@"\A#[0-9A-F]{6}\z");
 static readonly Color tone=customTheme?ColorTranslator.FromHtml(themeValue):Color.Empty;
 static readonly string themeName=customTheme?"Tema "+themeValue:(cyan?"Tema Ciano":"Tema do F4");
 static readonly bool diagnostics=Environment.GetEnvironmentVariable("REMASTER_DIAGNOSTICS")=="1";
 static readonly bool nrReady=Environment.GetEnvironmentVariable("REMASTER_NR_READY")=="1";
 static readonly bool rrReady=Environment.GetEnvironmentVariable("REMASTER_RR_READY")=="1";
 static readonly bool warpReady=Environment.GetEnvironmentVariable("REMASTER_WARP_READY")=="1";
 static readonly bool antiLag=Environment.GetEnvironmentVariable("REMASTER_ANTILAG2")=="1";
 string adapter="";
 readonly Dictionary<string,string> unsupported=new Dictionary<string,string>();
 static string ActiveAdapter(string line){
    if(!line.Contains("usage=Gameplay"))return null;
    var m=Regex.Match(line,@"host device: selected hardware adapter name=(.{1,200}?) luid=");
    return m.Success?m.Groups[1].Value.Trim():null;
 }
 static bool IsRtx(string model,string series){
    return Regex.IsMatch(model,@"\bNVIDIA\b.*\bRTX\s*"+series,RegexOptions.IgnoreCase|RegexOptions.CultureInvariant);
 }
 bool TrialMulti(){
    return IsRtx(adapter,@"(?:30|40)(?!00)\d{2}(?!\d)");
 }
 bool TrialDlss(){
    return IsRtx(adapter,@"(?:20|30)(?!00)\d\d(?!\d)");
 }
 // The runtime's default tries Streamline first and then FSR. A manual
 // choice in the advanced tab must stay explicit, even if refused in play.
 string NvidiaShortcut(){
    if(!TrialDlss())return "dlss";
    if(Missing("nvFG")!=null)return "fsr";
    return Missing("amdFG")==null?"default":"dlss";
 }
 string RowIssue(string key){
    if(key=="nvFG"&&TrialDlss())return Missing("nvQuality")??Missing(ProviderKey(NvidiaShortcut(),true));
    return Missing(key);
 }
 static string GpuBlock(string model,string key,bool anti,bool nr,bool rr,bool warp){
    if(key=="reflex"&&anti)return "Anti-Lag 2 está selecionado. Mantenha Reflex desligado.";
    if(key=="neural_rendering"||key=="neural_rendering_scale"){
       if(!nr||!IsRtx(model,@"50\d\d"))return "DLSS 5 requer RTX 50 e componente verificado no painel.";
    }
    if(key=="ray_reconstruction"&&!rr)return "Reconstrução de raios requer componente NVIDIA verificado.";
    if((key=="frame_warp"||key=="frame_warp_reach")&&!warp)return "Frame Warp requer componente NVIDIA verificado.";
    if(key=="nvQuality"||key=="nvFG"||key=="reflex"||key=="ray_reconstruction"||key=="frame_warp"||key=="frame_warp_reach"){
       if(model.Length==0)return "GPU ainda sem confirmação. Reabra o F4 após o carregamento.";
       if(key=="reflex"&&model.IndexOf("NVIDIA",StringComparison.OrdinalIgnoreCase)>=0)return null;
       if(!IsRtx(model,""))return "Este recurso requer uma placa NVIDIA compatível.";
       if(key=="nvFG"&&!IsRtx(model,@"(?:(?:20|30)(?!00)|40|50)\d\d(?!\d)"))return "Geração DLSS indisponível nesta placa. Confira FSR 2×.";
    }
    return null;
 }
 void QueryGraphics(){
    unsupported.Clear();
    if(game==null){
       if(!nrReady)unsupported["neural_rendering"]=unsupported["neural_rendering_scale"]="DLSS 5 sem confirmação.";
       return;
    }
    foreach(string key in new[]{"nvQuality","nvFG","reflex","ray_reconstruction","frame_warp","frame_warp_reach","neural_rendering","neural_rendering_scale"}){
       string reason=GpuBlock(adapter,key,antiLag,nrReady,rrReady,warpReady);
       if(reason!=null)unsupported[key]=reason;
    }
    string root=Path.GetDirectoryName(file);
    if(!File.Exists(Path.Combine(root,@"dlss\nvngx_dlss.dll")))unsupported["nvQuality"]="DLSS ausente. Reinstale o pacote ou use FSR.";
    foreach(string n in new[]{"nvngx_dlssg.dll","sl.interposer.dll","sl.dlss_g.dll","sl.common.dll"}){
       if(!File.Exists(Path.Combine(root,"streamline",n)))unsupported["nvFG"]="Componente de geração DLSS ausente. Reinstale o pacote.";
    }
    string amd=Path.Combine(Path.GetDirectoryName(prefs),"AMD");
    if(!File.Exists(Path.Combine(amd,"amd_fidelityfx_loader_dx12.dll")))amd=Path.Combine(root,"fsr");
    foreach(string n in new[]{"loader","upscaler","framegeneration"}){
       if(File.Exists(Path.Combine(amd,"amd_fidelityfx_"+n+"_dx12.dll")))continue;
       unsupported["amdFG"]="Componente FSR ausente. Reinstale o pacote.";
       if(n!="framegeneration")unsupported["amdQuality"]=unsupported["gpu"]=unsupported["amdFG"];
    }
    if(!File.Exists(Path.Combine(root,@"xess\libxess.dll")))unsupported["xessQuality"]="Componentes XeSS ausentes neste perfil.";
    if(!File.Exists(Path.Combine(root,@"xess\libxess_fg.dll"))||!File.Exists(Path.Combine(root,@"xess\libxell.dll")))
       unsupported["xessFG"]="Geração XeSS indisponível neste perfil.";
 }
 void ReadCatalog(string dir){
    try{
       string path=Path.Combine(dir,"opcoes.json");
       if(new FileInfo(path).Length>1024*1024)throw new InvalidDataException("Catálogo extenso");
       string json=File.ReadAllText(path);
       var parsed=new JavaScriptSerializer{MaxJsonLength=1024*1024,RecursionLimit=8}.Deserialize<Dictionary<string,Definition>>(json);
       if(parsed==null||parsed.Count==0||parsed.Count>512)throw new InvalidDataException("Catálogo vazio");
       foreach(var p in parsed){
          var d=p.Value;
          if(!Regex.IsMatch(p.Key,@"^[a-z][a-z0-9_]{0,95}\z")||d==null||string.IsNullOrWhiteSpace(d.label)||
             d.label.Length>128||string.IsNullOrEmpty(d.group)||d.items==null||d.items.Length==0||d.items.Length>512)
             throw new InvalidDataException("Opção incorreta");
          // Legacy 0.5.6 catalogs use "70 to 120" for three integer ranges.
          var expanded=new List<string>();
          foreach(string option in d.items){
             var range=Regex.Match(option??"",@"^(\d{1,5}) to (\d{1,5})$");
             if(!range.Success)expanded.Add(option);
             else{
                int first=int.Parse(range.Groups[1].Value),last=int.Parse(range.Groups[2].Value);
                if(last<first||last-first>511)throw new InvalidDataException("Faixa inválida");
                for(int i=first;i<=last;i++)expanded.Add(i.ToString(inv));
             }
             if(expanded.Count>512)throw new InvalidDataException("Faixa extensa");
          }
          d.items=expanded.ToArray();
          var unique=new HashSet<string>();
          foreach(string v in d.items)
             if(string.IsNullOrEmpty(v)||v.Length>96||v.IndexOfAny(new[]{'\n','\r','\0',';','#','\t','='})>=0||!unique.Add(v))
                throw new InvalidDataException("Item incorreto");
       }
       foreach(var p in parsed)catalog[p.Key]=p.Value;
    }catch(Exception e){
       legacyCatalog=true;
       Log("Catálogo indisponível, usando descrições do INI. "+e.GetType().Name);
    }
 }
 string Caption(string k,string fallback){
    if(k=="nvFG"&&TrialDlss()){
       string route=NvidiaShortcut();
       return route=="default"?"NVIDIA primeiro · 2×":route=="fsr"?"FSR 2× com imagem DLSS":"Só DLSS 2× · teste";
    }
    Definition def;
    return catalog.TryGetValue(k,out def)?def.label:fallback;
 }
 bool HasNoConsumer(string key){
    string k=RealKey(key);
    return k=="desired_fps"||k=="graphics_quality_preset"||k=="texture_quality"||k=="sharpen_intensity";
 }
 bool IsExperimental(string k){return experimental.Contains(RealKey(k));}
 void ReadVideo(string data){
    var known=new HashSet<string>();
    for(int page=0;page<=6;page++)
       foreach(string entry in menuData[page].Split('|'))known.Add(entry.Split(':')[0]);
    var content=new Dictionary<string,string>(StringComparer.OrdinalIgnoreCase);
    foreach(Match m in Regex.Matches(data,@"(?m)^[ \t]*([a-zA-Z][a-zA-Z0-9_]*)[ \t]*=[ \t]*([^;\r\n#]+)")){
       string key=m.Groups[1].Value;
       if(content.ContainsKey(key))throw new InvalidDataException("Chave repetida em settings.ini");
       content.Add(key,m.Groups[2].Value.Trim());
    }
    choices.Clear();values.Clear();restart.Clear();advanced.Clear();experimental.Clear();
    foreach(var p in catalog){
       string raw;
       if(!content.TryGetValue(p.Key,out raw))continue;
       var def=p.Value;
       values[p.Key]=raw;choices[p.Key]=def.items;
       if(def.restart)restart.Add(p.Key);
       if(def.group=="Experimentais")experimental.Add(p.Key);
       if(!known.Contains(p.Key))advanced.Add(p.Key);
    }
    // Only general launcher fields and legacy installations rely on INI descriptors.
    foreach(Match m in Regex.Matches(data,@"(?m)^; Values: (.+?)\. Takes effect ([^\r\n]*)\r?\n[ \t]*([a-z0-9_]+)[ \t]*=")){
       string k=m.Groups[3].Value;
       if(catalog.ContainsKey(k)||!content.ContainsKey(k))continue;
       var vals=new List<string>();
       foreach(string part in m.Groups[1].Value.Split(',')){
          var v=part.Trim();var range=Regex.Match(v,@"^(\d+) to (\d+)$");
          if(range.Success){
             int end=int.Parse(range.Groups[2].Value);
             for(int n=int.Parse(range.Groups[1].Value);n<=end&&vals.Count<200;n++)vals.Add(n.ToString());
          }else vals.Add(v);
       }
       if(k=="frame_generation" && !TrialMulti() && !IsRtx(adapter,@"50\d\d")){vals.Remove("3x");vals.Remove("4x");}
       choices[k]=vals.ToArray();values[k]=content[k];
       if(!known.Contains(k)){experimental.Add(k);advanced.Add(k);}
       if(k=="texture_detail"||m.Groups[2].Value.Contains("next start")||m.Groups[2].Value.Contains("renderer's resources again"))restart.Add(k);
    }
    foreach(var k in gpuKeys)if(!choices.ContainsKey(k))throw new InvalidDataException(k);
    foreach(var k in worldKeys)if(!choices.ContainsKey(k))throw new InvalidDataException(k);
    foreach(var k in new[]{"first_person","rain_fix","display_mode","frame_rate"})if(!choices.ContainsKey(k))throw new InvalidDataException(k);
 }
 readonly Dictionary<string,string[]> choices=new Dictionary<string,string[]>();
 readonly Dictionary<string,string> values=new Dictionary<string,string>();
 readonly HashSet<string> restart=new HashSet<string>();
 readonly Dictionary<string,string> labels=new Dictionary<string,string>{
 {"default","Padrão"},{"off","Desligado"},{"on","Ligado"},{"native","Nativo"},{"auto","Auto"},{"always","Sempre"},{"full","Completo"},{"linear","Linear"},{"quadratic","Quadrática"},{"quality","Qualidade"},{"balanced","Equilibrado"},{"ultra quality","Ultra qualidade"},{"performance","Desempenho"},{"ultra performance","Ultra desempenho"},{"windowed","Janela"},{"borderless","Sem bordas"},{"dlss","DLSS"},{"fsr","AMD FSR"},{"xess","XeSS"},{"rcas","RCAS"},{"nis","NIS"},{"cas","CAS"},{"1 level down","−1 nível"},{"2 levels down","−2 níveis"},{"near priority","Priorizar texturas próximas"},{"low","Baixa"},{"medium","Média"},{"high","Alta"},{"ultra","Ultra"},{"top-left","Superior esq."},{"bottom-left","Inferior esq."},{"top-right","Superior dir."},{"bottom-right","Inferior dir."},{"2x","2×"},{"3x","3×"},{"4x","4×"},{"boost","Boost"}};
 const int perfTab=7;
 static readonly string[] worldKeys={"draw_scale","crowd_density","traffic_density","texture_detail"};
 static readonly string[] plans={"Início da sessão","Equilibrado","Menos CPU","Menos VRAM","Desempenho"};
 string[] Plan(int n){
    string[] a=new string[4];
    for(int i=0;i<4;i++)a[i]=sessionStart[worldKeys[i]];
    if(n==1||n==2||n==4){
       a[0]=n==1?"90%":n==2?"80%":"70%";
       a[1]=n==1?"85%":n==2?"65%":"50%";
       a[2]=n==1?"85%":n==2?"65%":"50%";
    }
    for(int i=0;i<3;i++){
       int baseline,proposed;
       if(int.TryParse(sessionStart[worldKeys[i]].TrimEnd('%'),out baseline)&&int.TryParse(a[i].TrimEnd('%'),out proposed)&&baseline<proposed)a[i]=sessionStart[worldKeys[i]];
    }
    if(n==3||n==4)a[3]=(a[3]=="2 levels down"||a[3]=="near priority")?"2 levels down":"1 level down";
    return a;
 }
 int CurrentPlan(){
    for(int n=0;n<plans.Length;n++){
       var p=Plan(n);int i=0;
       while(i<4&&values[worldKeys[i]]==p[i])i++;
       if(i==4)return n;
    }
    return -1;
 }
 void CyclePlan(int dir){
    int n=CurrentPlan();n=n<0?(dir>0?1:0):(n+dir+plans.Length)%plans.Length;
    for(int skip=0;skip<plans.Length;skip++){
       var candidate=Plan(n);
       bool duplicate=false;
       for(int j=0;j<n;j++)if(string.Join("|",candidate)==string.Join("|",Plan(j))){duplicate=true;break;}
       if(!duplicate)break;
       n=(n+dir+plans.Length)%plans.Length;
    }
    string[] p=Plan(n);
    for(int i=0;i<4;i++)if(Array.IndexOf(choices[worldKeys[i]],p[i])<0)throw new IOException(worldKeys[i]);
    for(int i=0;i<4;i++)values[worldKeys[i]]=p[i];
    Pending();
 }
 string PerfHint(string k){
    if(k=="priority")return "Só nesta sessão. Aumentar a prioridade pode afetar outros apps.";
    if(k=="refresh")return "Econômico reduz a frequência de atualização do painel.";
    if(k=="plan"){
       var p=CurrentPlan();
       if(p<0)return "Personalizado em Mundo. Use − para voltar ao início da sessão.";
       if(p==0)return "Ajustes de Mundo ao abrir o painel. Use + para testar perfis.";
       var a=Plan(p);
       return "Distância "+a[0]+"  ·  Densidades "+a[1]+" / "+a[2]+"  ·  Texturas "+Pretty("texture_detail");
    }
    if(k=="bench")return "Feche o painel e repita o trajeto. Alt+Tab cancela o teste.";
    if(k=="cpu"||k=="ram")return "Uso do processo do jogo no Windows, atualizado a cada segundo.";
    return "Amostras de FPS base · média e menor leitura do teste.";
 }
 Process statsProcess;
 readonly Stopwatch clock=Stopwatch.StartNew();
 long lastRead=-1,started=-1,lastSample=-1;
 double cpuBefore,sum;
 int samples;
 float low;
 string cpuText="—",ramText="—",latest="—",previous="—";
 bool cheap;
 string Priority(){
    try{
       if(statsProcess==null)return "Indisponível";
       var level=statsProcess.PriorityClass;
       return level==ProcessPriorityClass.AboveNormal?"Acima do normal":level==ProcessPriorityClass.Normal?"Normal":level.ToString();
    }catch{return "Indisponível";}
 }
 void ReadExternal(){
    choices["priority"]=new[]{"Normal","Acima do normal"};
    values["priority"]=Priority();
    choices["refresh"]=new[]{"Normal","Econômico"};
    values["refresh"]=choices["refresh"][cheap?1:0];
 }
 void SampleWindows(long now){
    if(lastRead>=0&&now-lastRead<1000)return;
    try{
       statsProcess.Refresh();
       double cpu=statsProcess.TotalProcessorTime.TotalMilliseconds;
       if(lastRead>=0)cpuText=Math.Min(100,Math.Max(0,(cpu-cpuBefore)*100/(now-lastRead)/Environment.ProcessorCount)).ToString("0.0")+" %";
       cpuBefore=cpu;lastRead=now;
       ramText=(statsProcess.WorkingSet64/1073741824.0).ToString("0.00")+" GiB";
    }catch{cpuText=ramText="—";}
 }
 string ReadPerf(string k){
    switch(k){
       case "cpu":return cpuText;
       case "ram":return ramText;
       case "latest":return latest;
       case "previous":return previous;
       case "bench":return started<0?"Iniciar":("Cancelar · "+Math.Max(0,30-(clock.ElapsedMilliseconds-started)/1000)+" s");
       case "plan":int i=CurrentPlan();return i<0?"Personalizado":plans[i];
    }
    return Pretty(k);
 }
 void StartBench(long now){
    if(started>=0){started=-1;Feedback("Teste cancelado.");return;}
    if(Changes().Count>0){Feedback("Aplique ou descarte as edições antes do teste.");return;}
    started=now;lastSample=-1;samples=0;sum=0;low=float.MaxValue;
    if(game!=null)ReturnGame();
 }
 void Bench(long now){
    if(started<0)return;
    if(game!=null&&opened){started=-1;Status("Teste cancelado","Feche o F4 durante os 30 segundos.","FFD790");return;}
    var window=CurrentGpu();
    bool valid=game==null||(window!=null&&window.Playable);
    float n;
    if(valid&&(lastSample<0||now-lastSample>=900)&&float.TryParse(fps,NumberStyles.Float,inv,out n)&&n>0){
       sum+=n;low=Math.Min(low,n);samples++;lastSample=now;
    }
    if(now-started<30000)return;
    started=-1;
    if(samples<20){Status("Teste incompleto","Poucas leituras. Aguarde os shaders, feche o F4 e jogue em primeiro plano.","FFD790");return;}
    previous=latest;latest=(sum/samples).ToString("0.0")+" / "+low.ToString("0")+" FPS";
    Log("Teste 30 s: "+latest+" / "+samples+" amostras / "+Priority());
    if(Changes().Count==0&&!needsRestart&&!unconfirmed)Status("Teste concluído","Média e menor leitura da amostra na aba Otimizar.","56EAF6");
 }

 const int modsTab=8;
 string modFolder,modList,modSnapshot="";
 string trustKey,trustHash;
 bool badList,clearList,modsUnavailable;
 const string themeKey="data:theme",diagKey="data:diagnostics";
 static bool IsPackage(string key){return key==themeKey||key==diagKey;}
 void CancelTrust(){
    trustKey=null;trustHash=null;Invalidate();
 }
 void ConfirmTrust(){
    if(trustKey==null)return;
    string key=trustKey,digest=trustHash;
    CancelTrust();
    try{
       if(!ready||ModHash(key.Substring(4))!=digest){Feedback("O arquivo mudou. Confira antes de confiar.");return;}
       values[key]=digest;Pending();
    }catch(IOException){Feedback("Arquivo alterado ou ausente. Atualize a lista.");}
     catch(UnauthorizedAccessException){Feedback("Sem autorização para ler esse arquivo.");}
 }
 void TrustCard(Graphics g){
    Box(g,"332437",10,500,472,233);Box(g,"FFD790",10,500,4,233);
    TextAt(g,"Confiar neste mod nativo?",24,510,17,"FFD790",true);
    Fitted(g,trustKey.Substring(4),24,540,444,14,"FFFFFF",true);
    TextAt(g,"O arquivo pode executar código no seu PC. Confira a origem.",24,568,13,"E1E8FA");
    TextAt(g,"SHA-256",24,593,11,"FFD790",true);
    using(var f=new Font("Consolas",13,FontStyle.Regular,GraphicsUnit.Pixel))
    using(var b=new SolidBrush(C("E1E8FA")))
       g.DrawString(trustHash.Substring(0,32)+"\n"+trustHash.Substring(32),f,b,24,610);
    Box(g,"3D425C",24,667,170,46);Box(g,"FFD790",206,667,260,46);
    TextAt(g,"Esc   Cancelar",54,679,15,"FFFFFF",true);
    TextAt(g,"Ctrl + T   Confiar e selecionar",221,679,15,"191829",true);
 }
 static void CheckPath(string path){
    if((File.GetAttributes(path)&FileAttributes.ReparsePoint)!=0)throw new IOException("Link inesperado");
 }

 readonly SortedSet<string> modNames=new SortedSet<string>(StringComparer.OrdinalIgnoreCase);
 readonly Dictionary<string,string> loadedMods=new Dictionary<string,string>(StringComparer.OrdinalIgnoreCase);
 static bool IsMod(string k){return k.StartsWith("mod:",StringComparison.Ordinal);}
 static bool ModName(string n){
    return n.Length>4&&n.Length<=255&&n.IndexOfAny(Path.GetInvalidFileNameChars())<0&&Path.GetFileName(n)==n&&
        !Regex.IsMatch(n,@"^(?:con|prn|aux|nul|com[1-9]|lpt[1-9])\.",RegexOptions.IgnoreCase|RegexOptions.CultureInvariant)&&
        (n.EndsWith(".dll",StringComparison.OrdinalIgnoreCase)||n.EndsWith(".asi",StringComparison.OrdinalIgnoreCase));
 }
 string ModHash(string name){
    if(!ModName(name))throw new InvalidDataException();
    string path=Path.Combine(modFolder,name);
    CheckPath(modFolder);CheckPath(path);
    using(var sha=System.Security.Cryptography.SHA256.Create())
    using(var input=File.OpenRead(path))return BitConverter.ToString(sha.ComputeHash(input)).Replace("-","");
 }
 void ReadLoaded(){
    loadedMods.Clear();if(game==null)return;
    try{
       using(var stream=new FileStream(logPath,FileMode.Open,FileAccess.Read,FileShare.ReadWrite|FileShare.Delete))
       using(var reader=new StreamReader(stream)){
          for(int i=0;i<5000;i++){
             string line=reader.ReadLine();if(line==null||line.Contains("draws/frame"))break;
             string label=ActiveAdapter(line);
             if(label!=null){adapter=label;continue;}
             if(!line.Contains("::mods:")&&!line.StartsWith("Mod ",StringComparison.Ordinal))continue;
             var m=Regex.Match(line,@"\bMod (.+?) (loaded \(|did not load \()");
             if(m.Success)loadedMods[m.Groups[1].Value]=m.Groups[2].Value.StartsWith("loaded")?"Carregado":"Falhou";
             var eventPath=Regex.Match(line,@"path=(.+?\.(?:dll|asi))(?=\s|$)",RegexOptions.IgnoreCase);
             if(eventPath.Success){
                string name=Path.GetFileName(eventPath.Groups[1].Value);
                loadedMods[name]=line.Contains("mod loaded")?"Carregado":line.Contains("mod failed")?"Falhou":"Via host";
             }
          }
       }
    }catch(IOException){}catch(UnauthorizedAccessException){}catch(ArgumentException){}
 }
 void ScanMods(){
    modsUnavailable=false;
    try{ScanFiles();}
    catch(IOException){modsUnavailable=true;}
    catch(UnauthorizedAccessException){modsUnavailable=true;}
    if(modsUnavailable){
       modNames.Clear();badList=clearList=false;
       Log("Pasta de mods inacessível. Os ajustes de vídeo continuam disponíveis.");
       if(tab==modsTab)ModRows();
    }
 }
 void ScanFiles(){
    Directory.CreateDirectory(modFolder);CheckPath(modFolder);
    if(File.Exists(modList))CheckPath(modList);
    badList=false;clearList=false;CancelTrust();
    foreach(string n in modNames){values.Remove("mod:"+n);restart.Remove("mod:"+n);}
    modNames.Clear();
    foreach(string path in Directory.GetFiles(modFolder)){
       var name=Path.GetFileName(path);
       if(ModName(name)&&(File.GetAttributes(path)&FileAttributes.ReparsePoint)==0)modNames.Add(name);
    }
    modSnapshot=Snapshot(modList,false);
    var selected=new Dictionary<string,string>(StringComparer.OrdinalIgnoreCase);
    foreach(string line in modSnapshot.Split('\n')){
       var pair=line.TrimEnd('\r').Split('\t');
       if(line.TrimEnd('\r').Length==0)continue;
       if(pair.Length==2&&Regex.IsMatch(pair[0],"^[A-Fa-f0-9]{64}$")&&ModName(pair[1])&&!selected.ContainsKey(pair[1])){
          modNames.Add(pair[1]);selected[pair[1]]=pair[0].ToUpperInvariant();
       }else badList=true;
    }
    foreach(string n in loadedMods.Keys)if(ModName(n))modNames.Add(n);
    foreach(string n in modNames){
       string key="mod:"+n;
       values[key]=selected.ContainsKey(n)?selected[n]:"off";
       restart.Add(key);if(!sessionStart.ContainsKey(key))sessionStart[key]=values[key];
    }
    if(tab==modsTab)ModRows();
 }
 void ModRows(){
    var captions=new List<string>{Caption("first_person","Primeira pessoa"),Caption("rain_fix","Correção da chuva"),"Velocímetro e medidores","Pasta de mods","Verificar arquivos","Desativar mods nativos"};
    var keys=new List<string>{"first_person","rain_fix","speed","folder","scan","disable"};
    foreach(var n in modNames){captions.Add(n.Length>29?n.Substring(0,23)+"…"+Path.GetExtension(n):n);keys.Add("mod:"+n);}
    captions.Add(themeName);keys.Add(themeKey);
    captions.Add("Diagnóstico de quadros");keys.Add(diagKey);
    names=keys.ToArray();items=captions.ToArray();sel=Math.Min(sel,names.Length-1);scroll=Math.Max(0,Math.Min(scroll,names.Length-visibleRows));
 }
 string ModText(string k){
    if(k=="speed")return values[k]=="on"?"Ativado":"Desativado";
    if(modsUnavailable&&(k=="folder"||k=="disable"))return "Indisponível";
    if(k=="folder")return "Abrir pasta";
    if(k=="scan")return "Atualizar";
    if(k=="disable")return badList&&!clearList?"Limpar lista inválida":"Desativar todos";
    if(IsPackage(k))return (k==themeKey?(cyan||customTheme):diagnostics)?"Ativo na sessão":"Inativo";
    if(!IsMod(k))return Pretty(k);
    if(!File.Exists(Path.Combine(modFolder,k.Substring(4))))return values[k]=="off"?"Ausente":"Remover da lista";
    return values[k]=="off"?"Desativado":"Ativado";
 }
 void EditMod(string k){
    try{
       if(k=="speed"){values[k]=values[k]=="on"?"off":"on";Pending();return;}
       if(modsUnavailable&&(k=="folder"||k=="disable"||IsMod(k))){Feedback("Confira as permissões da pasta de mods.");return;}
       if(k=="folder"){CheckPath(modFolder);Directory.CreateDirectory(modFolder);Process.Start("explorer.exe","\""+modFolder+"\"");ReturnGame();return;}
       if(k=="scan"){
          if(Changes().Count!=0){Feedback("Aplique ou descarte as alterações antes de atualizar.");return;}
          ReadValues();Feedback(modsUnavailable?"Pasta de mods indisponível.":modNames.Count+" arquivo(s) na lista de mods.");return;
       }
       if(IsPackage(k)){Feedback("Altere este pacote em Mods, antes de jogar.");return;}
       if(k=="disable"){foreach(string name in modNames)values["mod:"+name]="off";clearList=badList;}
       else if(badList){Feedback("Lista inválida. Use Desativar mods nativos e aplique.");return;}
       else if(values[k]=="off"){
          trustHash=ModHash(k.Substring(4));trustKey=k;Invalidate();return;
       }else values[k]="off";
       Pending();
    }catch(Exception ex){Log(ex.Message);Feedback("Arquivo ausente ou inacessível. Atualize a lista.");}
 }
 string SelectedMods(){
    var text=new StringBuilder();
    foreach(string name in modNames){
       string hash=values["mod:"+name];if(hash=="off")continue;
       if(hash!=ModHash(name))throw new IOException("Arquivo de mod alterado: "+name);
       text.Append(hash+"\t"+name+"\n");
    }
    return text.ToString();
 }
 void ModDetail(Graphics g,string k){
    string titleText="Mods externos · "+modNames.Count+" na lista";
    string desc="Copie arquivos .asi ou .dll confiáveis para a pasta Mods. Eles podem executar código no seu PC. A seleção vale no próximo início.";
    if(k=="speed"){
       titleText="Velocidade · Gasolina · Motor";
       desc="Gasolina e saúde estimada do motor em %. Dois traços indicam leitura indisponível.";
    }else if(IsPackage(k)){
       titleText=(k==themeKey?themeName:"Diagnóstico de quadros")+" · "+ModText(k);
       desc=(k==themeKey?"Personaliza os cartões e os realces do F4.":"Mostra o ampliador, a geração e a memória de vídeo lidos do motor.")+" Gerencie no painel de abertura, em Mods.";
    }else if(IsMod(k)){
       string n=k.Substring(4),state;
       if(!loadedMods.TryGetValue(n,out state))state="Sem carga confirmada";
       titleText="Nesta sessão · "+state;
       desc=n+"  •  Próxima abertura: "+(values[k]=="off"?"desativado":"ativado")+". Use apenas arquivos confiáveis.";
    }else if(k=="disable")desc="Desmarca os arquivos nativos para o próximo início. Use Aplicar para salvar a lista vazia. Os arquivos serão preservados.";
    if(modsUnavailable&&!IsPackage(k)&&k!="speed"){titleText="Mods nativos indisponíveis";desc="Confira a pasta Mods e as permissões. Os outros ajustes continuam disponíveis.";}
    if(badList&&!clearList){titleText="Lista de mods inválida";desc="Confira mods-ativos.txt ou use Desativar mods nativos e aplique apenas se quiser limpar a lista."; }
    Box(g,"1C2538",10,655,472,78);
    TextAt(g,titleText,21,660,14,"56EAF6",true);
    using(var f=new Font("Segoe UI",12,FontStyle.Regular,GraphicsUnit.Pixel))
    using(var brush=new SolidBrush(C("E1E8FA")))
    using(var fmt=new StringFormat(){Trimming=StringTrimming.EllipsisCharacter})
       g.DrawString(desc,f,brush,new RectangleF(21,683,449,46),fmt);
 }

 void SetTab(int i){
   CancelTrust();tab=(i+tabs.Length)%tabs.Length;sel=scroll=0;message="";
   if(tab==modsTab){ModRows();Invalidate();return;}
   var rows=new List<string>(menuData[tab].Split('|'));
   if(tab==6)foreach(string key in advanced)rows.Add(key+":"+key.Replace('_',' '));
   items=new string[rows.Count];names=new string[rows.Count];
   for(int j=0;j<rows.Count;j++){
      string[] p=rows[j].Split(':');items[j]=Caption(p[0],p[1]);names[j]=p[0];
   }
   Invalidate();
 }
 void MoveSelection(int d){
   sel=(sel+d+items.Length)%items.Length;
   scroll=Math.Max(0,Math.Min(sel,Math.Max(scroll,sel-visibleRows+1)));
   message="";Invalidate();
 }
 static string Ini(string s,string k){
    var m=Regex.Match(s,@"(?im)^[ \t]*"+Regex.Escape(k)+@"[ \t]*=[ \t]*([^;\r\n#]+)");
    if(!m.Success)throw new InvalidDataException(k);
    return m.Groups[1].Value.Trim();
 }
 static void SaveFile(string path,string before,string after){
    if(before==after)return;
    var tmp=path+"."+Guid.NewGuid().ToString("N")+".tmp";
    try{
       if(File.Exists(path+".anterior"))CheckPath(path+".anterior");
       using(var stream=new FileStream(tmp,FileMode.CreateNew,FileAccess.Write,FileShare.None)){
          using(var writer=new StreamWriter(stream,new UTF8Encoding(path.EndsWith(".json",StringComparison.OrdinalIgnoreCase)),4096,true)){
             writer.Write(after);
          }
          stream.Flush(true);
       }
       if(File.Exists(path)){
          CheckPath(path);
          if(File.ReadAllText(path)!=before)throw new IOException("Alteração simultânea");
          string backup=path+".anterior";
          File.Replace(tmp,path,backup);
          // A writer outside the launcher lock (e.g. F10) may have saved after
          // the last read. Preserve its version if that race is visible.
          if(File.ReadAllText(backup)!=before){
             if(File.ReadAllText(path)==after)File.Replace(backup,path,null);
             throw new IOException("Outro menu alterou o perfil durante a gravação");
          }
       }else if(before=="") File.Move(tmp,path);
       else throw new IOException("Arquivo ausente");
    }finally{if(File.Exists(tmp))File.Delete(tmp);}
 }
 static readonly string[] gpuKeys={"upscaler","upscaler_mode","frame_generator","frame_generation","reflex","frame_warp","ray_reconstruction","neural_rendering","upscaler_sharpener","upscaler_sharpening"};
 static readonly string[] modes={"Anterior","Radeon base","FSR Qualidade","FSR Equilibrado","FSR Desemp.","FSR + FG 2×"};
 string[] GpuPreset(int n){
    return new[]{n==1?"off":"fsr",n==3?"balanced":n==4?"performance":"quality","fsr",n==5?"2x":"off","off","off","off","off","rcas","0.3"};
 }
 int CurrentPreset(){
    for(int n=1;n<modes.Length;n++){
       var p=GpuPreset(n);int i=0;
       while(i<p.Length&&values[gpuKeys[i]]==p[i])i++;
       if(i==p.Length)return n;
    }
    return 0;
 }
 void SetPreset(int dir){
    int prev=CurrentPreset(),n=(prev+dir+modes.Length)%modes.Length;
    string path=video+".antes-radeon",b=File.ReadAllText(video);
    if(n==0&&backupDraft==null&&!File.Exists(path))n=dir>0?1:modes.Length-1;
    string[] p=GpuPreset(n);
    if(n==0){
       string backup=backupDraft??File.ReadAllText(path);
       for(int i=0;i<p.Length;i++)p[i]=Ini(backup,gpuKeys[i]);
    }
    for(int i=0;i<p.Length;i++){
       string key=gpuKeys[i];
       if(Array.IndexOf(choices[key],p[i])<0)throw new IOException(key);
       b=Regex.Replace(b,@"(?m)^"+key+@" = [^\r\n;]+",key+" = "+values[key]);
    }
    if(prev==0||(!File.Exists(path)&&backupDraft==null))backupDraft=b;
    for(int i=0;i<p.Length;i++)values[gpuKeys[i]]=p[i];
    Pending();
 }

 void BrandEdit(string key,int dir){
    bool amd=key.StartsWith("amd");
    string brand=amd?"fsr":"dlss";
    string generator=amd?"fsr":NvidiaShortcut();
    bool quality=key.EndsWith("Quality");
    
    var changes=new Dictionary<string,string>();
    string[] levels={"native","ultra quality","quality","balanced","performance","ultra performance","default"};
    bool active=values["upscaler"]==brand;
    if(!active){
       changes["upscaler"]=brand;changes["upscaler_mode"]="quality";
       changes["frame_generator"]=generator;changes["frame_generation"]="off";
       changes["reflex"]=amd?"off":"on";
       changes["frame_warp"]="off";changes["ray_reconstruction"]="off";changes["neural_rendering"]="off";
       changes["upscaler_sharpener"]=amd?"rcas":"default";
    }
    if(quality&&active){
       int ix=Array.IndexOf(levels,values["upscaler_mode"]);
       int targetLevel=(ix+levels.Length+dir)%levels.Length;
       if(levels[targetLevel]=="native"&&!NativeAllowed(brand))targetLevel=(targetLevel+dir+levels.Length)%levels.Length;
       changes["upscaler_mode"]=levels[targetLevel];
    }
    if(!quality){
       bool turnOff=active&&values["frame_generation"]=="2x"&&
          (values["frame_generator"]==generator||(!amd&&TrialDlss()&&values["frame_generator"]!="xess"));
       if(!turnOff)changes["frame_generator"]=generator;
       changes["frame_generation"]=turnOff?"off":"2x";
       if(!turnOff&&(generator=="fsr"||generator=="default"))changes["frame_warp"]="off";
    }
    foreach(var e in changes)if(Array.IndexOf(choices[e.Key],e.Value)<0)throw new IOException(e.Key);
    foreach(var e in changes)values[e.Key]=e.Value;
    Pending();
 }
 void ReadBrands(){
    foreach(string b in new[]{"amd","nv"}){
       string vendor=b=="amd"?"fsr":"dlss";
       values[b+"Quality"]=values["upscaler"]==vendor?values["upscaler_mode"]:"Inativo";
       bool selected=values["frame_generator"]==vendor;
       if(b=="nv"&&values["upscaler"]=="dlss"&&(values["frame_generator"]=="default"||
          (TrialDlss()&&values["frame_generator"]=="fsr")))selected=true;
       values[b+"FG"]=selected?values["frame_generation"]:"Inativo";
    }
 }

 void ReadValues(){
   ready=false;
   try{
    snapshots.Clear();
    // Filter frame multipliers against the running adapter on the first open.
    ReadLoaded();
    ReadVideo(Snapshot(video,true));
    Snapshot(video+".antes-radeon",false);
    string meter=Snapshot(monitor,false).Trim();
    if(Regex.IsMatch(meter,@"^[0-2],[0-3]$")){hud=meter[0]-48;corner=meter[2]-48;pinned=hud!=0;}
    ReadBrands();values["gpu"]=CurrentPreset()==0?(values["upscaler"]=="fsr"?"Personalizado":"Inativo"):modes[CurrentPreset()];var j=Snapshot(prefs,true);
    choices["Resolution"]=outputs;
    var matches=resolutionIndex.Matches(j);
    int index;
    if(matches.Count!=1||!int.TryParse(matches[0].Groups[1].Value,out index)||index<0||index>=outputs.Length)
       throw new InvalidDataException("Resolução inválida no perfil");
    values["Resolution"]=outputs[index];
    string b=Snapshot(file,true);
    foreach(string k in new[]{"VehicleAutoCenter","Sensitivity","AimSensitivity","InvertY"})values[k]=Value(b,k);
    choices["VehicleAutoCenter"]=new[]{"off","on"};choices["InvertY"]=new[]{"0","1"};
    choices["counter"]=new[]{"Desligado","Compacto","Com gráfico"};
    choices["corner"]=new[]{"top-left","top-right","bottom-right","bottom-left"};
    values["counter"]=choices["counter"][hud];values["corner"]=choices["corner"][corner];
    values["speed"]=Snapshot(speedFile,false).Trim()=="off"?"off":"on";
    ScanMods();QueryGraphics();ReadExternal();
    if(game!=null&&(IsRtx(adapter,@"50\d\d")||TrialMulti())&&Missing("nvFG")==null)
       choices["frame_generation"]=new[]{"default","off","2x","3x","4x"};
    initial.Clear();foreach(var pair in values)initial[pair.Key]=pair.Value;
    foreach(var pair in values)if(!sessionStart.ContainsKey(pair.Key))sessionStart[pair.Key]=pair.Value;
    ready=true;RecheckRestart();
    if(tab==6){int old=sel;SetTab(6);MoveSelection(Math.Min(old,names.Length-1));}
   }catch(Exception e){
      Log("Erro de leitura "+e.Message);
      Status("Ajustes protegidos","Confira os arquivos e use Descartar para recarregar.","FF909A");
   }
 }
 string Pretty(string k){
    string v;if(!values.TryGetValue(k,out v))return "Indisponível";
    if(k=="InvertY")return v=="1"?"Sim":"Não";
    if(k=="first_person"&&v=="default")return "Padrão";
    if(k=="first_person_fov"&&v!="default")return v+"°";
    if(k=="frame_rate")return v=="default"?(Environment.GetEnvironmentVariable("LARP_FRAME_RATE")=="1000"?"Sem limite":"Padrão"):v+" FPS";
    if(k=="Sensitivity"||k=="AimSensitivity")return v.Replace('.',',');
    return labels.ContainsKey(v)?labels[v]:v;
 }
 bool IsLive(string k){
    return k=="VehicleAutoCenter"||k=="Sensitivity"||k=="AimSensitivity"||k=="InvertY"||k=="counter"||k=="corner";
 }
 string Hint(string k){
    if(!ready)return "Pressione Descartar para ler os ajustes novamente.";
    if(RowIssue(k)!=null)return "Recurso indisponível · confira os detalhes abaixo.";
    if(k=="nvFG"&&TrialDlss()){
       string route=NvidiaShortcut();
       if(route=="fsr")return "Imagem DLSS + FSR 2×. Aplique e reinicie o jogo.";
       return route=="default"?"Tenta DLSS-G e depois FSR. Veja o gerador em Meu PC.":"DLSS-G experimental. Sem suporte, a geração fica desligada.";
    }
    if(k=="speed")return "Aplicar salva o mostrador de condução.";
    if(HasNoConsumer(k))return "Experimental · sem efeito identificado no motor.";
    if(IsExperimental(k))return restart.Contains(k)?"Experimental · requer reinício · efeito sem confirmação.":"Experimental · efeito visual sem confirmação.";
    if(IsPackage(k))return "Somente leitura · escolha em Mods antes de jogar.";
    if(tab==modsTab&&IsMod(k))return "Arquivos externos só mudam ao reiniciar o jogo.";
    if(k=="plan")return PerfHint(k);
    if(k=="amdQuality"||k=="nvQuality")return values[k]=="Inativo"?"− ou + ativa Qualidade sem gerar quadros.":"Altere a qualidade. O motor pode pedir reinício.";
    if(restart.Contains(RealKey(k))||k=="Resolution"||k=="frame_rate")return "Salvo ao aplicar. Entra em vigor ao reiniciar o jogo.";
    if(tab==modsTab&&sel>=2)return "Mods nativos · Aplicar salva para a próxima abertura.";
    if(tab==perfTab)return PerfHint(k);

    if(k=="frame_generation"&&TrialMulti())return "Testes 3× e 4× com DLSS. O driver pode limitar a 2× ou desligar.";
    if(k=="amdFG"||k=="nvFG")return "Ativar 2× também seleciona a tecnologia desta aba.";
    if(k=="gpu")return "Experimental   ·   Base sem FSR e FG. − volta ao anterior.";
    if(k=="Sensitivity")return "Para o mouse nativo, ajuste a sensibilidade da mira.";
    if(IsLive(k))return "Clique em Aplicar para atualizar durante a partida.";
    if(tab==6&&sel<4)return "Manual · use Ctrl + ↓ para avançar oito opções.";
    return "Após aplicar, pode ser necessário reiniciar o jogo.";
 }
 readonly Dictionary<string,string> initial=new Dictionary<string,string>();
 string backupDraft;
 string title="Tudo pronto",detail="Altere uma opção e clique em Aplicar.",accent="56EAF6";
 bool needsRestart,unconfirmed;
 readonly Dictionary<string,string> sessionStart=new Dictionary<string,string>();
 List<string> Changes(){
    var result=new List<string>();
    if(!ready)return result;
    if(clearList)result.Add("mod:");
    foreach(var p in initial){
       string k=p.Key;
       if(k=="gpu"||k=="amdQuality"||k=="nvQuality"||k=="amdFG"||k=="nvFG")continue;
       if(values[k]!=p.Value)result.Add(k);
    }
    return result;
 }
 void Status(string a,string b,string c){
    title=a;detail=b;accent=c;Invalidate();
 }
 void RefreshAliases(){
    ReadBrands();values["gpu"]=CurrentPreset()==0?(values["upscaler"]=="fsr"?"Personalizado":"Inativo"):modes[CurrentPreset()];
 }
 void Pending(){
    RefreshAliases();
    var edits=Changes();
    int n=edits.Count;
    int later=edits.FindAll(k=>restart.Contains(k)||k=="Resolution"||k=="frame_rate").Count;
    if(n==0){backupDraft=null;Result();return;}
    Status(n==1?"1 alteração pendente":n+" alterações pendentes",later>0?later+" para a próxima abertura · "+(n-later)+" a confirmar.":"Aplicar salva as mudanças de todas as abas.","FFD790");
 }
 void RecheckRestart(){
    needsRestart=false;
    foreach(var pair in sessionStart){
       string k=pair.Key,val;
       if(!values.TryGetValue(k,out val)||val==pair.Value||(!restart.Contains(k)&&k!="Resolution"&&k!="frame_rate"))continue;
       string[] at;
       if(HasBridge()&&actual.TryGetValue(k,out at)&&(DateTime.UtcNow-reportTime).TotalSeconds<10&&
          at[3]=="running"&&at[1]==val&&at[2]==val&&!Problem(at[4]))continue;
       needsRestart=true;break;
    }
    if(HasBridge())foreach(var entry in actual.Values)if(entry[3]=="restart"){needsRestart=true;break;}
 }
 void Result(){
    if(needsRestart)Status("Reinício necessário","Os ajustes pendentes serão usados na próxima abertura.","FFD790");
    else if(unconfirmed)Status("Salvo · efeito não confirmado","Se nada mudar no jogo, reinicie a campanha.","FFD790");
    else Status("Tudo pronto","Nenhuma alteração pendente.","56EAF6");
 }
 void Discard(){
    backupDraft=null;ReadValues();if(ready)Result();
 }
 long cursor=-1;
 DateTime deadline;
 string logPath=Path.Combine(home,"jogo.log");
 void CheckControls(){
    if(cursor<0)return;
    if(DateTime.UtcNow>deadline){cursor=-1;return;}
    try{
       using(var stream=new FileStream(logPath,FileMode.Open,FileAccess.Read,FileShare.ReadWrite|FileShare.Delete)){
          if(stream.Length<=cursor)return;
          stream.Position=cursor;
          using(var reader=new StreamReader(stream)){
             if(!reader.ReadToEnd().Contains("reloaded keyboard and mouse bindings file="+file))return;
          }
       }
       cursor=-1;
       if(Changes().Count==0&&!needsRestart&&!unconfirmed)
          Status("Controles recarregados","O Dimas Vodka confirmou a leitura dos controles.","56EAF6");
    }catch(IOException){}
 }
 readonly string bridge=Environment.GetEnvironmentVariable("REMASTER_PANEL_DIR");
 readonly Dictionary<string,string[]> actual=new Dictionary<string,string[]>();
 readonly Dictionary<string,string> requestedValues=new Dictionary<string,string>();
 string token="",lastSummary="";
 DateTime sent,lastReport,reportTime;
 bool waiting;
 bool HasBridge(){return game!=null&&!string.IsNullOrEmpty(bridge);}
 string RealKey(string key){
    if(key=="nvQuality"||key=="amdQuality")return "upscaler_mode";
    if(key=="nvFG"||key=="amdFG")return "frame_generation";
    return key;
 }
 string Missing(string key){
    string reason;
    return unsupported.TryGetValue(key,out reason)?reason:null;
 }
 static string ProviderKey(string provider,bool fg){
    return (provider=="dlss"?"nv":provider=="fsr"?"amd":provider=="xess"?"xess":"auto")+(fg?"FG":"Quality");
 }
 bool NativeAllowed(string backend){
    // Keep this in sync with larp_gpu::dlss::native_allowed.
    int index=Array.IndexOf(outputs,values["Resolution"]);
    return consoleLabel=="Xbox Series X"||(backend=="dlss"&&index>=1&&index<=7);
 }
 bool Compatible(List<string> keys){
    foreach(string k in keys){
       string missing=Missing(k);
       if(missing!=null&&values[k]!="off"&&values[k]!="default"){
          Status("Recurso indisponível",missing,"FF909A");return false;
       }
    }
    string reason=null;
    if(keys.Contains("upscaler")||keys.Contains("upscaler_mode"))reason=Missing(ProviderKey(values["upscaler"],false));
    bool explicitFG=values["frame_generation"]=="2x"||values["frame_generation"]=="3x"||values["frame_generation"]=="4x";
    bool changingFG=keys.Contains("frame_generator")||keys.Contains("frame_generation");
    if(changingFG&&explicitFG&&values["frame_generation"]!="2x"&&(values["frame_generator"]!="dlss"||(!IsRtx(adapter,@"50\d\d")&&(!TrialMulti()||values["upscaler"]!="dlss"))))
       reason="Escolha DLSS para imagem e geração ou use 2×.";
    if(reason==null&&changingFG&&explicitFG){
       if(values["frame_generator"]=="default"){
          reason=Missing("amdFG");
          if(IsRtx(adapter,""))reason=Missing("nvFG")??reason;
       }else reason=Missing(ProviderKey(values["frame_generator"],true));
    }
    if((keys.Contains("upscaler_mode")||keys.Contains("upscaler")||keys.Contains("Resolution"))&&values["upscaler_mode"]=="native"&&values["upscaler"]!="off"&&!NativeAllowed(values["upscaler"]))
       reason="Nativo indisponível neste perfil S. Escolha Qualidade.";
    if((changingFG||keys.Contains("upscaler"))&&explicitFG&&(values["upscaler"]=="off"||values["upscaler"]=="default"))
       reason="Ative DLSS, FSR ou XeSS para gerar quadros.";
    if((keys.Contains("frame_warp")||keys.Contains("frame_generator")||keys.Contains("frame_generation"))&&values["frame_warp"]=="on"&&values["frame_generation"]=="2x"&&(values["frame_generator"]=="fsr"||values["frame_generator"]=="xess"||values["frame_generator"]=="default"))
       reason="Desative Frame Warp para geração automática, FSR ou XeSS.";
    if((keys.Contains("upscaler_sharpener")||keys.Contains("upscaler"))&&values["upscaler_sharpener"]=="cas"&&values["upscaler"]!="dlss")
       reason="CAS exige DLSS. Escolha RCAS ou o filtro padrão.";
    if(reason==null)return true;
    Status("Ajustes incompatíveis",reason,"FF909A");return false;
 }
 void SendEngine(List<string> keys){
    if(!HasBridge())return;
    var next=new Dictionary<string,string>();
    if(keys!=null){
       foreach(string k in keys)if(k!="speed"&&!IsMod(k)&&k!="Resolution"&&k!="priority"&&k!="refresh"&&!IsLive(k))next[k]=values[k];
       if(next.Count==0)return;
    }
    if(waiting)return;
    try{
       string path=Path.Combine(bridge,"apply.txt");
       string id=Guid.NewGuid().ToString("N");
       var body=new StringBuilder(id+"\n");
       foreach(var kv in next)body.Append(kv.Key+"="+kv.Value+"\n");
       string temp=path+"."+id+".tmp";
       File.WriteAllText(temp,body.ToString(),new UTF8Encoding(false));
       if(File.Exists(path))File.Replace(temp,path,null);else File.Move(temp,path);
       token=id;sent=DateTime.UtcNow;waiting=true;lastSummary="";
       requestedValues.Clear();foreach(var kv in next)requestedValues[kv.Key]=kv.Value;
       if(next.Count>0)Status("Salvo · aguardando o motor","Feche o menu nativo se estiver aberto.","FFD790");
    }catch(Exception ex){
       Log(ex.Message);Status("Sem comunicação","O motor não recebeu o pedido. Confira o perfil.","FF909A");
    }
 }
 static bool Problem(string s){
    return Regex.IsMatch(s,@"unavailable|missing|not there|not found|paused|refused|failed|requires|needs|no effect|next present|fell back|not supported|inactive|install |disabled|not ready|waiting|waits for|next frame|next start|not active|not installed|not available|could not|unverified|invalid|^enable ",RegexOptions.IgnoreCase);
 }
 void CheckEngine(){
    if(!HasBridge()||token=="")return;
    var now=DateTime.UtcNow;
    if(waiting&&(now-sent).TotalSeconds>10){
       waiting=false;
       if(requestedValues.Count>0)Status("Sem confirmação","Verifique o menu nativo e o estado do motor.","FFD790");
    }
    if(!waiting&&!opened&&!(pinned&&Visible))return;
    if((now-lastReport).TotalMilliseconds<400)return;
    lastReport=now;
    if(!waiting&&(now-sent).TotalSeconds>10){SendEngine(null);return;}
    try{
       string path=Path.Combine(bridge,"status.txt");
       var stamp=File.GetLastWriteTimeUtc(path);
       if(stamp==reportTime)return;
       if(!File.Exists(path)||new FileInfo(path).Length>1024*1024)return;
       ReceiveEngine(File.ReadAllLines(path),stamp);
    }catch(IOException){}catch(UnauthorizedAccessException){}
 }
 void ReceiveEngine(string[] lines,DateTime stamp){
       if(lines.Length<2||lines[0]!=token)return;
       var rows=new Dictionary<string,string[]>();
       for(int i=1;i<lines.Length;i++){
          var a=lines[i].Split('\t');
          if(a.Length!=5||a[0]==""||rows.ContainsKey(a[0])||!Regex.IsMatch(a[3],@"^(?:env|pending|restart|fallback|running)\z"))return;
          rows[a[0]]=a;
       }
       reportTime=stamp;waiting=false;actual.Clear();
       foreach(var entry in rows)actual[entry.Key]=entry.Value;
       if(Changes().Count!=0)return;
       bool pendingRestart=false;
       foreach(var row in actual.Values)if(row[3]=="restart"){pendingRestart=true;break;}
       RecheckRestart();
       if(requestedValues.Count==0){if(pendingRestart&&title=="Tudo pronto"||!needsRestart&&title=="Reinício necessário")Result();return;}
       int bad=0,later=0,queued=0,ok=0;
       foreach(var kv in requestedValues){
          string[] a;
          if(!actual.TryGetValue(kv.Key,out a)||a[1]!=kv.Value||a[3]=="env"||a[3]=="fallback"){bad++;continue;}
          if(a[3]=="restart"){later++;continue;}
          if(a[3]=="pending"){queued++;continue;}
          if(HasNoConsumer(kv.Key)||IsExperimental(kv.Key)||a[2]!=kv.Value||Problem(a[4])){bad++;continue;}
          ok++;
       }
       string summary=ok+(ok==1?" aceito":" aceitos")+" · "+later+" reinício · "+queued+" em fila · "+bad+" com ressalva";
       if(summary==lastSummary)return;
       lastSummary=summary;Log("Motor "+token+" "+summary);
       unconfirmed=bad+queued>0;
       if(needsRestart||later>0)Status("Reinicie o jogo",summary,"FFD790");
       else if(unconfirmed)Status("Confira o estado de cada opção",summary,"FFD790");
       else Status("Valores recebidos pelo motor",summary,"56EAF6");
 }
 void DrawEngine(Graphics g){
    if(!ready||legacyCatalog){
       Box(g,"1C2538",10,655,472,78);
       TextAt(g,ready?"Catálogo indisponível":"Ajustes indisponíveis",21,662,14,"FFD790",true);
       TextAt(g,ready?"Opções lidas do INI. Confira os valores antes de salvar.":"O arquivo de ajustes está ausente ou inválido.",21,688,13,"E1E8FA");
       return;
    }
    if(tab==modsTab&&sel>=2){ModDetail(g,names[sel]);return;}
    if(tab==perfTab&&diagnostics){
       var report=CurrentGpu();
       Box(g,"1C2538",10,655,472,78);
       string label=report==null?"Diagnóstico · aguardando dados do motor":"Diagnóstico · "+report.ScaleText()+"  /  FG "+report.FgText();
       if(report!=null&&report.Away)label="Jogo sem foco · feche o F4 para medir a geração";
       Fitted(g,label,21,660,446,14,"56EAF6",true);
       if(report!=null){
          Fitted(g,"Tempo por quadro   ·   P50  "+report.p50+" ms    P95  "+report.p95+" ms    P99  "+report.p99+" ms",21,682,446,12,"E1E8FA",false);
          Fitted(g,GpuWindow.Label(report.render).Replace("X","×")+" → "+GpuWindow.Label(report.output).Replace("X","×")+"    ·    "+(report.antiLag=="on"?"Anti-Lag 2 ativo":"Reflex "+GpuWindow.Label(report.reflex))+"    ·    Substituição "+(report.fallback=="yes"?"sim":report.fallback=="no"?"não":"—"),21,704,446,12,"E1E8FA",false);
       }else Fitted(g,"Taxa de saída do motor. A taxa exibida no monitor pode variar.",21,688,446,12,"E1E8FA",false);
       return;
    }
    string k=RealKey(names[sel]),a="Motor",b="Sem leitura desta opção.",color="ADB8D1";
    string[] r;
    if(tab==perfTab||IsLive(k)||k=="Resolution"||k=="gpu"){
       a="Painel";b=k=="Resolution"?"Resolução aplicada na inicialização.":k=="gpu"?"Confira os valores nas opções individuais.":tab==perfTab?"Medições da sessão e controles locais.":"Consulte o cartão de aplicação acima.";
    }else if(HasNoConsumer(k)){
       a="Compatibilidade";b="O valor é salvo. Nenhum efeito identificado no motor.";color="FFD790";
    }else if(actual.TryGetValue(k,out r)){
       string state=labels.ContainsKey(r[2])?labels[r[2]]:r[2];
       a="Motor · "+(r[3]=="fallback"?"Qualidade":state);
       if(r[3]=="env")b="Valor controlado pelo launcher.";
       else if(r[3]=="restart")b="Alteração salva para a próxima inicialização.";
       else if(r[3]=="pending")b="Aguardando o próximo quadro do jogo.";
       else if(r[3]=="fallback")b="O modo nativo foi substituído por Qualidade.";
       else if(r[4]=="DLSS is active.")b="DLSS ativo.";
       else if(r[4]=="FSR is active.")b="FSR ativo.";
       else if(r[4]=="AMD RCAS on DLSS's picture.")b="Nitidez AMD RCAS aplicada à imagem do DLSS.";
       else if(k=="display_mode"&&r[4].StartsWith("Now: "))b="Modo em uso confirmado pelo motor.";
       else if(r[4]!="")b=r[4];
       else b=IsExperimental(k)?"Experimental. Efeito visual não verificado.":"Valor registrado pelo motor.";
       color=r[3]=="running"&&!Problem(b)?"56EAF6":"FFD790";
    }else if(!HasBridge())b="Versão sem comunicação direta. Reinicie para conferir.";
    else if(waiting)b="Consultando o motor…";
    string missing=RowIssue(names[sel]);
    if(missing!=null){
       a="Recurso indisponível";
       b=missing;
       color="FF909A";
    }
    if(HasBridge()&&actual.ContainsKey(k)&&(DateTime.UtcNow-reportTime).TotalSeconds>16){a="Leitura antiga";color="FFD790";}
    var sampleGpu=CurrentGpu();
    bool available=!actual.ContainsKey(k)||(actual[k][3]=="running"&&!Problem(actual[k][4])&&values.ContainsKey(k)&&values[k]==actual[k][2]);
    if(sampleGpu!=null&&available&&missing==null&&ready&&values.ContainsKey(k)&&values[k]==initial[k]){
       string evidence=null;
       if(k=="upscaler"||k=="upscaler_mode")
          evidence="Imagem solicitada "+GpuWindow.Label(sampleGpu.scaleRequested)+" · detectada "+sampleGpu.ScaleText();
       if(k=="frame_generator"||k=="frame_generation")
          evidence="FG solicitado "+GpuWindow.Label(sampleGpu.fgRequested)+" · detectado "+sampleGpu.FgText()+" · gerados "+GpuWindow.Label(sampleGpu.generated);
       if(k=="neural_rendering"||k=="neural_rendering_scale")
          evidence="Quadros com renderização neural "+GpuWindow.Label(sampleGpu.neuralFrames);
       if(k=="reflex")evidence="Reflex detectado "+GpuWindow.Label(sampleGpu.reflex);
       if(evidence!=null){
          if(actual.ContainsKey(k)&&actual[k][3]=="running")a="Motor · "+Pretty(k);
          b=evidence+(sampleGpu.Away?"\nJogo sem foco. Feche o F4 para medir os quadros gerados.":"\nÚltima amostra da sessão. Traço indica ausência de confirmação.");
          if(sampleGpu.fallback=="yes")color="FFD790";
       }
    }
    Box(g,"1C2538",10,655,472,78);
    TextAt(g,a,21,660,14,color,true);
    using(var f=new Font("Segoe UI",12,FontStyle.Regular,GraphicsUnit.Pixel))
    using(var brush=new SolidBrush(C("E1E8FA")))
    using(var fmt=new StringFormat(){Trimming=StringTrimming.EllipsisCharacter})
       g.DrawString(b,f,brush,new RectangleF(21,683,449,46),fmt);
 }

 void Commit(){
    if(!ready||trustKey!=null||Changes().Count==0)return;
    try{
       if(File.Exists(settingsLock))CheckPath(settingsLock);
       using(var claim=File.Open(settingsLock,FileMode.OpenOrCreate,FileAccess.ReadWrite,FileShare.None)){
          CommitLocked();
       }
    }catch(IOException){
       Status("Perfil em uso","Aguarde a gravação do painel e tente novamente.","FFD790");
    }catch(UnauthorizedAccessException){
       Status("Sem acesso ao perfil","Confira as permissões da pasta de instalação.","FF909A");
    }
 }
 void CommitLocked(){
    var keys=Changes();
    if(waiting&&requestedValues.Count>0){Feedback("Aguarde a resposta do motor.");return;}
    if(game!=null&&!Compatible(keys))return;
    if(started>=0){Feedback("Cancele o teste antes de aplicar alterações.");return;}
    bool priorityChanged=false;ProcessPriorityClass prior=ProcessPriorityClass.Normal;
    bool restartNow=false,unknown=false,controls=false;
    var before=new Dictionary<string,string>();var after=new Dictionary<string,string>();
    var done=new List<string>();var added=new HashSet<string>();cursor=-1;long offset=-1;
    try{
       if(backupDraft!=null){
          string path=video+".antes-radeon";
          before[path]=Original(path);after[path]=backupDraft;
       }
       foreach(string k in keys){
          if(k=="speed"){
             before[speedFile]=Original(speedFile);
             after[speedFile]=values[k];continue;
          }
          if(IsMod(k)){
             if(!before.ContainsKey(modList)){before[modList]=Original(modList);after[modList]=SelectedMods();}
             restartNow=true;continue;
          }
          if(k=="priority"||k=="refresh")continue;
          string path=k=="Resolution"?prefs:k=="counter"||k=="corner"?monitor:IsLive(k)?file:video;
          if(!before.ContainsKey(path))after[path]=before[path]=Original(path);
          string b=after[path],v=values[k];
          if(path==monitor){
             string expected=hud+","+corner;
             if(before[path].Trim()!=""&&before[path].Trim()!=expected)throw new IOException("monitor");
             after[path]=Array.IndexOf(choices["counter"],values["counter"])+","+Array.IndexOf(choices["corner"],values["corner"]);
          }else if(path==file){
             if(Value(b,k)!=initial[k])throw new IOException(k);
             after[path]=ReplaceValue(b,k,v);controls=true;
          }else if(path==prefs){
             var m=resolutionIndex.Match(b);
             int index=Array.IndexOf(outputs,v);
             if(!m.Success||index<0||outputs[int.Parse(m.Groups[1].Value)]!=initial[k])throw new IOException(k);
             after[path]=b.Remove(m.Groups[1].Index,m.Groups[1].Length).Insert(m.Groups[1].Index,index.ToString(inv));
             restartNow=true;
          }else{
             if(Ini(b,k)!=initial[k]||Array.IndexOf(choices[k],v)<0)throw new IOException(k);
             var assignment=Regex.Match(b,@"(?m)^[ \t]*"+Regex.Escape(k)+@"[ \t]*=[ \t]*([^;\r\n#]+)");
             if(!assignment.Success)throw new IOException(k);
             var old=assignment.Groups[1];
             after[path]=b.Remove(old.Index,old.Value.TrimEnd().Length).Insert(old.Index,v);
             if(Ini(after[path],k)!=v)throw new IOException(k);
             if(restart.Contains(k)||k=="frame_rate")restartNow=true;else unknown=true;
          }
       }
       if(keys.Contains("priority")){
          statsProcess.Refresh();
          if(Priority()!=initial["priority"])throw new IOException("Prioridade alterada");
          prior=statsProcess.PriorityClass;
          statsProcess.PriorityClass=values["priority"]=="Normal"?ProcessPriorityClass.Normal:ProcessPriorityClass.AboveNormal;
          priorityChanged=true;statsProcess.Refresh();
          if(Priority()!=values["priority"])throw new IOException("Windows não confirmou");
       }
       foreach(var p in after){
          if(p.Key==file&&game!=null&&File.Exists(logPath))offset=new FileInfo(logPath).Length;
          if(!File.Exists(p.Key))added.Add(p.Key);
          SaveFile(p.Key,before[p.Key],p.Value);done.Add(p.Key);
          if(File.ReadAllText(p.Key)!=p.Value)throw new IOException(p.Key);
       }
    }catch(Exception e){
       bool partial=false;
       if(priorityChanged)try{statsProcess.PriorityClass=prior;}catch{partial=true;}
       done.Reverse();
       foreach(string path in done)try{
          if(added.Contains(path)){
             CheckPath(path);
             if(File.ReadAllText(path)!=after[path])throw new IOException("Edição concorrente");
             File.Delete(path);
          }else SaveFile(path,after[path],before[path]);
       }catch{partial=true;}
       Log("Erro ao aplicar: "+e.Message);
       Status(partial?"Aplicação parcial":"Falha ao aplicar","Descarte as edições e confira o perfil salvo.","FF909A");return;
    }
    foreach(var changed in after)snapshots[changed.Key]=changed.Value;
    cheap=values["refresh"]=="Econômico";timer.Interval=cheap?500:220;
    hud=Array.IndexOf(choices["counter"],values["counter"]);corner=Array.IndexOf(choices["corner"],values["corner"]);pinned=hud!=0;
    if(after.ContainsKey(modList)){modSnapshot=after[modList];clearList=badList=false;}
    backupDraft=null;initial.Clear();foreach(var p in values)initial[p.Key]=p.Value;
    if(restartNow)RecheckRestart();
    unconfirmed=unknown;
    Result();
    if(controls&&!needsRestart&&!unconfirmed){
       cursor=offset;deadline=DateTime.UtcNow.AddSeconds(8);
       Status("Controles salvos","Sem confirmação do jogo. Reinicie se necessário.","FFD790");
    }else if(!needsRestart&&!unconfirmed&&after.ContainsKey(modList)){
       Status("Lista de mods salva","O jogo lê essa seleção na próxima abertura.","56EAF6");
    }else if(!needsRestart&&!unconfirmed&&after.ContainsKey(video)){
       Status("Ajustes salvos","Confira a confirmação do motor antes de reiniciar.","56EAF6");
    }else if(!needsRestart&&!unconfirmed)Status("Aplicado agora",priorityChanged?"O Windows confirmou a prioridade do jogo.":"O painel foi atualizado.","56EAF6");
    if(waiting&&requestedValues.Count==0)waiting=false;
    SendEngine(keys);
    Log("Aplicar: "+string.Join(", ",keys.ToArray())+" / "+title);
 }

 void Edit(int dir){
   if(!ready){Feedback("Confira os arquivos e recarregue com Descartar.");return;}
   string k=names[sel],old;
   if(tab==modsTab&&sel>=2){EditMod(k);return;}
   if(k=="bench"){StartBench(clock.ElapsedMilliseconds);return;}
   if(k=="plan"){try{CyclePlan(dir);}catch{Feedback("Perfil incompatível com esta versão.");}return;}
   if(k=="priority"&&Array.IndexOf(choices[k],values[k])<0){Feedback("Prioridade gerenciada externamente.");return;}
   if(!values.TryGetValue(k,out old))return;
   try{
    if(k=="amdQuality"||k=="nvQuality"||k=="amdFG"||k=="nvFG"){
       if(RowIssue(k)!=null){
          if(k.EndsWith("FG")&&values[k]=="2x"){values["frame_generation"]="off";Pending();return;}
          Feedback("Recurso indisponível. Confira os detalhes abaixo.");return;
       }
       BrandEdit(k,dir);return;
    }
    if(k=="gpu"){SetPreset(dir);return;}
    int index=0;string next;
    if(k=="Sensitivity"||k=="AimSensitivity"){
       double step=k=="Sensitivity"?.005:.0001;
       next=Math.Max(step,Math.Min(k=="Sensitivity"?1.0:.03,double.Parse(old,inv)+dir*step)).ToString("0.#####",inv);
    }else{
       var vs=choices[k];int was=Array.IndexOf(vs,old);
       index=was<0?0:(was+vs.Length+dir)%vs.Length;
       next=vs[index];
    }
    if(next==old)return;
    if(Missing(k)!=null){
       if(old=="off"||old=="default"){Feedback("Recurso indisponível. Confira os detalhes abaixo.");return;}
       next=Array.IndexOf(choices[k],"off")>=0?"off":"default";
    }
    values[k]=next;Pending();
   }catch(Exception e){Log(e.Message);Feedback("Não foi possível salvar. Confira o valor e tente de novo.");}
 }
 protected override bool ProcessCmdKey(ref Message m,Keys k){
   if(!opened)return base.ProcessCmdKey(ref m,k);
   if(trustKey!=null){
      if(k==(Keys.Control|Keys.T))ConfirmTrust();
      else if(k==Keys.Escape)CancelTrust();
      return true;
   }
   switch(k){
      case Keys.Control|Keys.Enter:Commit();break;
      case Keys.Escape:ReturnGame();break;
      case Keys.Up:MoveSelection(-1);break;case Keys.Down:MoveSelection(1);break;
      case Keys.Home:MoveSelection(-sel);break;case Keys.End:MoveSelection(items.Length-1-sel);break;
      case Keys.Control|Keys.Down:MoveSelection(Math.Min(visibleRows,items.Length-1-sel));break;
      case Keys.Control|Keys.Up:MoveSelection(-Math.Min(visibleRows,sel));break;
      case Keys.Tab:case Keys.PageDown:SetTab(tab+1);break;
      case Keys.Shift|Keys.Tab:case Keys.PageUp:SetTab(tab-1);break;
      case Keys.Left:Edit(-1);break;
      case Keys.Right:case Keys.Enter:case Keys.Space:Edit(1);break;
      default:return base.ProcessCmdKey(ref m,k);
   }
   return true;
 }
 protected override void OnMouseWheel(MouseEventArgs e){if(opened&&trustKey==null)MoveSelection(e.Delta>0?-1:1);}
 protected override void OnMouseDown(MouseEventArgs e){
   if(!opened){SetForegroundWindow(target);return;}
   int x=(int)(e.X/scale),y=(int)(e.Y/scale);
   if(e.Button!=MouseButtons.Left)return;
   if(trustKey!=null){
      if(y>=667&&y<713){
         if(x>=206&&x<466)ConfirmTrust();else if(x>=24&&x<194)CancelTrust();
      }
      return;
   }
   if(y>=605&&y<646){
      if(x>=330&&x<482)Commit();else if(x>=10&&x<142)Discard();return;
   }
   if(y>=12&&y<52&&x>=221&&x<310){SetTab(modsTab);return;}
   if(y>=12&&y<52&&x>=317&&x<432){SetTab(perfTab);return;}
   if(y<55&&x>438){ReturnGame();return;}
   if(y>=128&&y<171&&x>=11&&x<481){SetTab(Math.Min(6,(x-11)/67));return;}
   if(y>=top&&y<top+row*visibleRows){
      int r=scroll+(y-top)/row;if(r>=items.Length)return;
      sel=r;message="";
      if(tab==modsTab&&sel>=2)Edit(1);
      else if(tab==perfTab&&sel==3)Edit(1);
      else if(x>=276)Edit(x<321?-1:1);
      Invalidate();
   }
 }
 bool demo=false;
 bool opened,pinned,registered,hotF,hotI;
 long retryKeys;
 int sel,count,head;
 float scale=1;
 IntPtr target;
 string fps="--",ms="--",message="";
 DateTime resetMsg;
 float[] graph=new float[64];
 // Preserve the contrast of light text, highlights and selected rows for any RGB input.
 static Color Tint(int floor,int percent){
    return Color.FromArgb(floor+tone.R*percent/100,floor+tone.G*percent/100,floor+tone.B*percent/100);
 }
 static Color C(string hex){
    if(customTheme){
       switch(hex){
          case "111420":case "100C20":return Tint(13,7);
          case "9F115F":return Tint(38,30);
          case "302A49":case "293B51":case "27394B":return Tint(26,19);
          case "56EAF6":return Tint(155,39);
          case "191F31":case "161B2B":case "1C2538":case "1A2030":return Tint(18,12);
       }
    }
    if(cyan){
       switch(hex){
          case "111420":hex="07151F";break;
          case "100C20":hex="081828";break;
          case "9F115F":hex="006D88";break;
          case "302A49":hex="103B54";break;
          case "56EAF6":hex="53FBE1";break;
          case "293B51":hex="13515F";break;
          case "191F31":hex="102736";break;
          case "161B2B":hex="0B1E2B";break;
          case "1C2538":hex="113547";break;
          case "27394B":hex="125063";break;
          case "1A2030":hex="10283B";break;
       }
    }
    return ColorTranslator.FromHtml("#"+hex);
 }
 static void Log(string line){try{File.AppendAllText(Path.Combine(home,"painel.log"),DateTime.Now.ToString("s")+" "+line+Environment.NewLine);}catch{}}
 protected override bool ShowWithoutActivation{get{return true;}}
 readonly string consoleLabel;
 readonly Bitmap logoRemaster;
 protected override void Dispose(bool disposing){
    if(disposing){
       timer.Dispose();
       if(logoRemaster!=null)logoRemaster.Dispose();
       if(statsProcess!=null&&game==null)statsProcess.Dispose();
    }
    base.Dispose(disposing);
 }
 public Painel(Process proc,string bindings,string dir,string settings){
    settingsLock=Path.Combine(dir,".dimas-settings.lock");
    ReadCatalog(dir);
    string logoPath=Path.Combine(dir,"logo.png");
    try{
       if(File.Exists(logoPath))using(var art=new Bitmap(logoPath)){
          if(art.Width>=1201&&art.Height>=900){
             using(var square=art.Clone(new Rectangle(335,34,866,866),art.PixelFormat))logoRemaster=new Bitmap(square,64,64);
          }else logoRemaster=new Bitmap(art,64,64);
       }
    }catch(Exception e){Log("Logo indisponível "+e.GetType().Name);}
    game=proc;statsProcess=proc??Process.GetCurrentProcess();file=bindings;
    FormBorderStyle=FormBorderStyle.None;ShowInTaskbar=false;TopMost=true;
    DoubleBuffered=true;BackColor=C("111420");KeyPreview=true;StartPosition=FormStartPosition.Manual;
    Text="Campanha | Painel ao vivo";AutoScaleMode=AutoScaleMode.None;
    speedFile=Path.Combine(dir,"velocimetro.txt");modFolder=Path.Combine(dir,"Mods");modList=Path.Combine(dir,"mods-ativos.txt");
    prefs=Path.Combine(dir,"preferencias.json");monitor=Path.Combine(dir,"monitor.txt");video=settings;
    consoleLabel=File.Exists(prefs)&&File.ReadAllText(prefs).Contains("\"series-x\"")?"Xbox Series X":"Xbox Series S";
    hud=File.Exists(Path.Combine(dir,"fps.ativo"))?1:0;
    if(File.Exists(monitor)){
       string value=File.ReadAllText(monitor);
       if(Regex.IsMatch(value,@"^[0-2],[0-3]$")){hud=value[0]-48;corner=value[2]-48;}
    }
    pinned=hud!=0;SetTab(0);ReadValues();
    var h=Handle;
    timer.Interval=220;timer.Tick+=delegate{Poll();};
    if(game!=null){Log("Monitorando Dimas Vodka "+game.Id);timer.Start();}
 }
 void KeysOn(bool on){
    if(on==registered)return;
    if(on&&clock.ElapsedMilliseconds<retryKeys)return;
    if(!on)Log("Aguardando foco");
    if(on){
      hotF=RegisterHotKey(Handle,41,0x4000,0x73);
      hotI=RegisterHotKey(Handle,42,0x4000,0x2D);
      Log("Atalhos F4="+hotF+" Insert="+hotI+" / foco jogo="+(GetForegroundWindow()==target)+" / painel="+(GetForegroundWindow()==Handle));
    }else{if(hotF)UnregisterHotKey(Handle,41);if(hotI)UnregisterHotKey(Handle,42);}
    registered=on&&(hotF||hotI);if(on&&!registered)retryKeys=clock.ElapsedMilliseconds+5000;
 }
 readonly string speedFile;
 void Poll(){
    try{
      CheckEngine();CheckControls();game.Refresh();if(game.HasExited){KeysOn(false);timer.Stop();Application.ExitThread();return;}
      target=game.MainWindowHandle;
      IntPtr fg=GetForegroundWindow();
      if(fg==Handle&&!Visible&&target!=IntPtr.Zero&&!IsIconic(target)){SetForegroundWindow(target);fg=GetForegroundWindow();}
      bool active=target!=IntPtr.Zero&&!IsIconic(target)&&(fg==target||(fg==Handle&&Visible));
      KeysOn(active);
      if(!active){if(started>=0){started=-1;Status("Teste cancelado","Mantenha o jogo em foco durante os 30 segundos.","FFD790");}if(trustKey!=null)CancelTrust();opened=false;if(Visible)Hide();return;}
      if(!opened&&!pinned&&started<0){if(Visible)Hide();return;}
      if(pinned&&token=="")SendEngine(null);
      if(opened||pinned||started>=0)RequestGpu();
      if(opened&&tab==perfTab)SampleWindows(clock.ElapsedMilliseconds);
      Match m=sample.Match(game.MainWindowTitle);
      float n;
      if(m.Success&&float.TryParse(m.Groups[1].Value,NumberStyles.Float,inv,out n)){
         fps=m.Groups[1].Value;ms=m.Groups[2].Value;
         graph[head]=n;head=(head+1)%64;count=Math.Min(count+1,64);
      }else{fps="--";ms="--";}
      Bench(clock.ElapsedMilliseconds);
      if(!opened&&!pinned){if(Visible)Hide();return;}
      if(DateTime.Now>resetMsg)message="";
      PositionPanel();if(!Visible)Show();
      Invalidate();
    }catch(InvalidOperationException){if(game.HasExited)Application.ExitThread();}
 }
 static Rectangle FittedBounds(Rectangle area,bool expanded,int mode,int anchor,out float factor){
    // Use the client area, including negative coordinates on secondary displays.
    int w=expanded?width:300,h=expanded?height:mode==2?98:54;
    int px=Math.Max(1,area.Width),py=Math.Max(1,area.Height);
    float target=Math.Min(2.2f,py/980f+.18f);
    factor=Math.Min(target,Math.Min(px/(w+32f),py/(h+32f)));
    int margin=(int)(16*factor);
    int dx=Math.Max(1,(int)Math.Ceiling(w*factor)),dy=Math.Max(1,(int)Math.Ceiling(h*factor));
    return new Rectangle(area.X+(!expanded&&(anchor==1||anchor==2)?px-dx-margin:margin),
                         area.Y+(!expanded&&anchor>=2?py-dy-margin:margin),dx,dy);
 }
 void PositionPanel(){
    Rectangle rect;Point pt=Point.Empty;
    if(!GetClientRect(target,out rect)||!ClientToScreen(target,ref pt)||rect.Width<1||rect.Height<1)return;
    var next=FittedBounds(new Rectangle(pt,rect.Size),opened,hud,corner,out scale);
    if(next!=Bounds)Bounds=next;
 }
 public void CheckPanel(){
   int ticks=0,waiting=0;
   var test=new System.Windows.Forms.Timer();test.Interval=250;
   test.Tick+=delegate{
     if(ticks==0){
       if(!registered||target==IntPtr.Zero){if(waiting++==0)Log("Prévia aguardando foco do jogo");if(waiting>120)test.Stop();return;}
       demo=true;Toggle();
     }
     ticks++;
     if(!demo || !opened){test.Stop();demo=false;return;}
     if(ticks==10){
       test.Stop();
       Log("Teste visível="+Visible+" FPS="+fps+" tamanho="+Size);
       using(var img=new Bitmap(Width,Height)){DrawToBitmap(img,ClientRectangle);img.Save(Path.Combine(home,"preview-jogo.png"));}
       demo=false;opened=false;Hide();Log("Prévia encerrada");
     }
   };test.Start();
 }
 void Toggle(){
    if(opened){ReturnGame();return;}
    if(target==IntPtr.Zero||!registered||IsIconic(target)||GetForegroundWindow()!=target)return;
    opened=true;message="";if(Changes().Count==0)ReadValues();if(!waiting&&(DateTime.UtcNow-sent).TotalSeconds>12)SendEngine(null);PositionPanel();Show();if(!demo){Activate();SetForegroundWindow(Handle);}Poll();Log("Painel aberto");
 }
 void ReturnGame(){
    CancelTrust();opened=false;Hide();
    if(target!=IntPtr.Zero){
       SetForegroundWindow(target);
    }
    Log("Painel fechado");
 }
 protected override void WndProc(ref Message m){
    if(m.Msg==0x312){
       demo=false;
       IntPtr current=GetForegroundWindow();
       if(current==target||(opened&&current==Handle))Toggle();
       return;
    }
    base.WndProc(ref m);
 }
 protected override void OnFormClosing(FormClosingEventArgs e){
    if(e.CloseReason==CloseReason.UserClosing&&game!=null&&!game.HasExited){e.Cancel=true;ReturnGame();return;}
    KeysOn(false);base.OnFormClosing(e);
 }
 static string Value(string text,string name){
    var m=Regex.Match(text,@"(?im)^[ \t]*"+name+@"[ \t]*=[ \t]*([^ \t\r\n#;]+)");
    if(!m.Success)throw new IOException(name);
    return m.Groups[1].Value;
 }
 void Feedback(string text){message=text;resetMsg=DateTime.Now.AddSeconds(3);Invalidate();}
 static string ReplaceValue(string text,string name,string value){
    var match=Regex.Match(text,@"(?im)^[ \t]*"+name+@"[ \t]*=[ \t]*([^ \t\r\n#;]+)");
    if(!match.Success)throw new IOException(name);
    var g=match.Groups[1];return text.Remove(g.Index,g.Length).Insert(g.Index,value);
 }
 static void Fitted(Graphics g,string str,int x,int y,int w,int px,string color,bool bold){
    using(var f=new Font("Segoe UI",px,bold?FontStyle.Bold:FontStyle.Regular,GraphicsUnit.Pixel))
    using(var brush=new SolidBrush(C(color)))
    using(var fmt=new StringFormat{Trimming=StringTrimming.EllipsisCharacter,FormatFlags=StringFormatFlags.NoWrap})
       g.DrawString(str,f,brush,new RectangleF(x,y,w,px+8),fmt);
 }
 static void TextAt(Graphics g,string str,float x,float y,float size,string color,bool bold=false,bool right=false){
    using(var font=new Font("Segoe UI",size,bold?FontStyle.Bold:FontStyle.Regular,GraphicsUnit.Pixel))
    using(var b=new SolidBrush(C(color))){
       if(right)x-=g.MeasureString(str,font).Width;
       g.DrawString(str,font,b,x,y);
    }
 }
 static void Box(Graphics g,string c,int x,int y,int w,int h){using(var b=new SolidBrush(C(c)))g.FillRectangle(b,x,y,w,h);}

 static readonly Regex fgAverage=new Regex(@"^DLSS \d+x configured, recent average ([0-9]+(?:\.[0-9]+)?)x\.",RegexOptions.Compiled);
 static string OutputFps(string raw,string status,double age){
    if(age<0||age>3.5)return "--";
    int baseRate;double factor;
    var m=fgAverage.Match(status);
    if(!m.Success||!int.TryParse(raw,out baseRate)||baseRate<=0||
       !double.TryParse(m.Groups[1].Value,NumberStyles.Float,inv,out factor)||factor<=1||factor>4)return "--";
    return "≈"+Math.Round(baseRate*factor,MidpointRounding.AwayFromZero).ToString(inv);
 }
 bool loggedFg;
 string FgReading(){
    string[] r;
    if(!actual.TryGetValue("frame_generation",out r)||r[3]!="running"||r[2]=="off")return "--";
    string value=OutputFps(fps,r[4],(DateTime.UtcNow-reportTime).TotalSeconds);
    if(game!=null&&!loggedFg&&value!="--"){loggedFg=true;Log("HUD base="+fps+" FG="+value+" / "+r[4]);}
    return value;
 }
 void DrawRates(Graphics g,bool compact){
    string mint="56EAF6",warm="FFD790",sub="B7C5DC";
    int y=compact?3:67;
    var report=CurrentGpu();
    string rendered=fps,output="—",elapsed=ms,caption="SAÍDA · SEM DADOS";
    if(report!=null){
       rendered=report.baseRate.ToString("0",inv);
       elapsed=(1000.0/report.baseRate).ToString("0.0",inv);
       if(report.outRate>0&&!report.Away){
          output=report.outRate.ToString("0",inv);
          caption="FPS SAÍDA · MOTOR";
       }
       if(report.Away)caption="SAÍDA · SEM FOCO";
    }else{
       string estimated=FgReading();
       if(estimated!="--"){output=estimated;caption="FPS COM FG · EST.";}
    }
    string kind=report==null?"":report.SceneLabel;
    TextAt(g,rendered,14,y,23,mint,true);TextAt(g,kind==""?"FPS BASE":kind,15,y+30,10,kind==""?sub:warm,true);
    TextAt(g,output,99,y,23,warm,true);TextAt(g,caption,100,y+30,10,sub,true);
    TextAt(g,elapsed+" ms",286,y+6,elapsed.Length>5?13:16,"F2F5FF",true,true);TextAt(g,"TEMPO BASE",286,y+30,10,sub,true,true);
 }
 void DiagnosticsCard(Graphics g){
    var window=CurrentGpu();
    Box(g,"1C2538",298,69,184,54);
    string scale=window==null?"Diagnóstico de quadros":window.ScaleText()+"  ·  FG "+GpuWindow.Label(window.generator);
    string memory=window==null?"Aguardando o motor":("VRAM "+GpuWindow.Label(window.vram)+" / "+GpuWindow.Label(window.budget)+" MiB");
    Fitted(g,scale,305,75,171,12,"56EAF6",true);
    Fitted(g,memory,305,98,171,12,"E1E8FA",false);
 }

 void Plot(Graphics g,float right,float bottom){
   using(var pen=new Pen(C("56EAF6"),1.8f))for(int i=1;i<count;i++){
    int a=(head+64-count+i)%64;float x=right-(count-i)*2.9f;
    g.DrawLine(pen,x,bottom-Math.Min(graph[(a+63)%64],120)*.31f,x+2.9f,bottom-Math.Min(graph[a],120)*.31f);
   }
 }
 void PaintPanel(Graphics g){
    g.ResetTransform();g.Clear(BackColor);g.ScaleTransform(scale,scale);g.TextRenderingHint=TextRenderingHint.ClearTypeGridFit;
    g.SmoothingMode=SmoothingMode.AntiAlias;
    string mint="56EAF6",light="F2F5FF",sub="ADB8D1";
    if(!opened){
      Box(g,mint,0,0,4,hud==2?98:54);DrawRates(g,true);
      if(hud==2){TextAt(g,"BASE",15,61,11,mint,true);Plot(g,284,89);}return;
    }
    using(var b=new LinearGradientBrush(new Rectangle(0,0,width,64),C("100C20"),C("9F115F"),8f))g.FillRectangle(b,0,0,width,64);
    if(logoRemaster!=null)g.DrawImage(logoRemaster,10,7,50,50);TextAt(g,"DIMAS VODKA",68,10,17,light,true);TextAt(g,consoleLabel,69,35,12,mint,true);
    Box(g,tab==modsTab?mint:"302A49",221,12,89,40);
    TextAt(g,"Mods",244,21,15,tab==modsTab?"101B28":light,true);
    Box(g,tab==perfTab?mint:"302A49",317,12,115,40);
    TextAt(g,"Otimizar",341,21,15,tab==perfTab?"101B28":light,true);
    TextAt(g,"×",474,10,28,light,false,true);
    DrawRates(g,false);
    if(diagnostics)DiagnosticsCard(g);else Plot(g,478,117);
    for(int i=0;i<perfTab;i++){
      int x=11+67*i;Box(g,i==tab?"27394B":"1A2030",x,132,66,34);
      if(tab==i)Box(g,mint,x,164,66,2);
      TextAt(g,tabs[i],x+4,139,12,i==2?"ACE375":i==3?"FF9292":tab==i?mint:sub,true);
    }
    for(int j=0;j<visibleRows&&j+scroll<items.Length;j++){
       int i=j+scroll,y=top+row*j;bool focus=sel==i;
       Box(g,focus?"293B51":(j%2==0?"191F31":"161B2B"),10,y,width-20,row-1);
       if(focus)Box(g,mint,10,y,3,row-1);
       Fitted(g,items[i],19,y+9,254,items[i].Length>28?13:15,light,focus);
       if(ready&&(tab!=perfTab||i<3)&&(tab!=modsTab||i<2)&&(!unsupported.ContainsKey(names[i])||values[names[i]]=="on"||values[names[i]]=="2x")){
       TextAt(g,"−",281,y+6,18,mint,true);TextAt(g,"+",453,y+6,18,mint,true);
       }
       if(tab==perfTab&&i==3)Box(g,"215057",288,y+3,177,33);
       if(ready&&tab==modsTab&&i>=2)Box(g,IsPackage(names[i])?"25324C":i>=3&&i<6?"215057":values[names[i]]=="off"?"353A4F":"215C50",288,y+3,177,33);
       string value=!ready?"—":tab==modsTab?ModText(names[i]):tab==perfTab?ReadPerf(names[i]):Pretty(names[i]);
       string[] engineRow;
       string shown=names[i],start;
       bool dirtyRow=initial.TryGetValue(shown,out start)&&values.ContainsKey(shown)&&start!=values[shown];
       if(dirtyRow)Box(g,mint,474,y+6,4,row-12);
       else if(actual.TryGetValue(RealKey(shown),out engineRow)&&engineRow[3]=="restart")Box(g,"FFD790",474,y+6,4,row-12);
       bool absent=RowIssue(names[i])!=null;
       if(ready&&absent&&(!values.ContainsKey(names[i])||values[names[i]]=="off"||values[names[i]]=="default"||values[names[i]]=="Inativo"))value="Indisponível";
       using(var f=new Font("Segoe UI",value.Length>=16?12:14,FontStyle.Bold,GraphicsUnit.Pixel))
       using(var brush=new SolidBrush(C(absent?"FFBC95":mint)))
       using(var format=new StringFormat(){Alignment=StringAlignment.Center,LineAlignment=StringAlignment.Center})
          g.DrawString(value,f,brush,new RectangleF(300,y,151,38),format);
    }
    if(items.Length>8)Box(g,mint,485,top+scroll*320/items.Length,3,Math.Max(5,8*320/items.Length));
    if(trustKey!=null){TrustCard(g);return;}
    Fitted(g,message.Length==0?Hint(names[sel]):message,16,507,398,13,sub,false);
    TextAt(g,(sel+1)+" / "+items.Length,476,507,13,mint,true,true);
    bool dirty=Changes().Count>0;
    Box(g,"1C2538",10,535,472,60);Box(g,accent,10,535,4,60);
    Fitted(g,title,22,542,448,16,accent,true);Fitted(g,detail,22,568,448,13,light,false);
    Box(g,dirty?"303950":"1C2538",10,605,132,41);
    TextAt(g,"Descartar",40,615,15,dirty?light:sub,true);
    Box(g,dirty?mint:"293B51",330,605,152,41);
    TextAt(g,dirty?"Aplicar  Ctrl+Enter":"Aplicar",dirty?339:377,dirty?616:614,dirty?13:16,dirty?"111420":sub,true);
    TextAt(g,"Esc   Fechar",192,616,13,sub,true);
    DrawEngine(g);
 }
 protected override void OnPaint(PaintEventArgs e){PaintPanel(e.Graphics);}
 // Exercise real form commands on an isolated profile without registering keys or starting a game.
 static void VerifyAdapters(){
    const string amd="AMD Radeon RX 7600",rtx30="NVIDIA GeForce RTX 3060",rtx40="NVIDIA GeForce RTX 4090",rtx50="NVIDIA GeForce RTX 5080";
    string line="INFO host device: selected hardware adapter name="+amd+" luid=0:2 usage=Gameplay vendor=0x1002";
    if(ActiveAdapter(line)!=amd||ActiveAdapter(line.Replace("Gameplay","Preparation"))!=null||
       GpuBlock(amd,"nvQuality",false,false,false,false)==null||GpuBlock(amd,"amdQuality",false,false,false,false)!=null||
       GpuBlock(rtx30,"nvFG",false,false,false,false)!=null||GpuBlock(amd,"nvFG",false,false,false,false)==null||GpuBlock(rtx40,"nvFG",false,false,false,false)!=null||
       GpuBlock(rtx40,"reflex",true,false,false,false)==null||GpuBlock(rtx40,"reflex",false,false,false,false)!=null||
       GpuBlock(rtx40,"neural_rendering",false,true,false,false)==null||GpuBlock(rtx50,"neural_rendering",false,false,false,false)==null||
       GpuBlock(rtx50,"neural_rendering",false,true,false,false)!=null||GpuBlock(rtx50,"ray_reconstruction",false,true,false,false)==null||
       GpuBlock(rtx50,"frame_warp",false,true,true,false)==null||GpuBlock(rtx50,"frame_warp",false,false,false,true)!=null)
       throw new Exception("Seleção de adaptador");
    Log("Adaptadores simulados e compatibilidade de recursos verificados");
 }
 static void VerifyMixedProfile(Painel t,Bitmap bmp,Graphics g){
    string saved=File.ReadAllText(t.video),prefsBefore=File.ReadAllText(t.prefs),previous=t.adapter;
    int oldTab=t.tab;
    try{
       foreach(string model in new[]{"NVIDIA GeForce RTX 3060 Ti","NVIDIA GeForce RTX 3070 Laptop GPU","NVIDIA GeForce RTX 2080"}){
          t.adapter=model;t.ReadValues();t.SetTab(2);t.sel=1;
          t.unsupported["nvFG"]=GpuBlock(model,"nvFG",false,false,false,false);
          if(t.names[t.sel]!="nvFG"||!t.items[t.sel].Contains("NVIDIA primeiro")||t.RowIssue("nvFG")!=null||t.Missing("nvFG")!=null)throw new Exception("Prioridade RTX");
          t.values["upscaler"]="dlss";t.values["upscaler_mode"]="balanced";
          t.values["frame_generation"]="off";t.values["frame_generator"]="dlss";t.RefreshAliases();
          t.unsupported["amdFG"]="FSR ausente";
          if(t.NvidiaShortcut()!="dlss")throw new Exception("Só DLSS em teste");
          t.unsupported["nvFG"]="Streamline ausente";t.Edit(1);
          if(t.values["frame_generation"]!="off"||t.RowIssue("nvFG")==null)throw new Exception("Faltam os dois geradores");
          t.unsupported.Remove("amdFG");
          if(t.NvidiaShortcut()!="fsr")throw new Exception("Só FSR disponível");
          t.unsupported.Remove("nvFG");
          t.unsupported["nvQuality"]="DLSS ausente";t.Edit(1);
          if(t.values["frame_generation"]!="off"||t.RowIssue("nvFG")==null)throw new Exception("Falta DLSS");
          t.unsupported.Remove("nvQuality");
          t.values["frame_warp"]="on";t.Edit(1);
          if(t.values["frame_generator"]!="default"||t.values["frame_generation"]!="2x"||t.values["upscaler"]!="dlss"||
             t.values["upscaler_mode"]!="balanced"||t.values["nvFG"]!="2x"||t.values["frame_warp"]!="off"||
             !t.Compatible(t.Changes()))throw new Exception("Combinação RTX");
          t.Commit();t.ReadValues();t.SetTab(2);t.sel=1;
          if(t.values["upscaler"]!="dlss"||t.values["frame_generator"]!="default"||t.values["frame_generation"]!="2x"||
             t.values["nvFG"]!="2x"||t.values["upscaler_mode"]!="balanced")throw new Exception("Persistência do perfil misto");
          if(model.EndsWith("Ti")){t.PaintPanel(g);bmp.Save(Path.Combine(home,"rtx30.png"));}
          t.unsupported["nvFG"]=GpuBlock(model,"nvFG",false,false,false,false);
          t.values["frame_generator"]="dlss";
          if(!t.Compatible(new List<string>{"frame_generator"}))throw new Exception("Teste DLSS-G 2× bloqueado");
          t.values["frame_generation"]="3x";
          if(t.Compatible(new List<string>{"frame_generation"})!=t.TrialMulti())throw new Exception("Teste 3× de acordo com a placa");
          t.values["frame_generator"]="default";
          if(t.Compatible(new List<string>{"frame_generator"}))throw new Exception("Múltiplos quadros exigem escolha explícita");
          t.values["frame_generation"]="2x";
          t.values["frame_generator"]="default";t.values["frame_warp"]="on";
          if(t.Compatible(new List<string>{"frame_generator"}))throw new Exception("Auto e Frame Warp");
          t.values["frame_warp"]="off";
          t.values["frame_generator"]="fsr";t.Edit(-1);
          if(t.values["frame_generation"]!="off"||t.values["upscaler"]!="dlss")throw new Exception("Desativar FSR mantendo DLSS");
          t.values["upscaler"]="off";t.Edit(1);
          if(t.values["upscaler"]!="dlss"||t.values["upscaler_mode"]!="quality"||t.values["frame_generator"]!="default"||
             t.values["frame_generation"]!="2x")throw new Exception("Iniciar a partir da imagem padrão");
          File.WriteAllText(t.video,saved);File.WriteAllText(t.prefs,prefsBefore);
       }
       Log("Geração automática, DLSS e FSR na aba NVIDIA verificados");
    }finally{
       File.WriteAllText(t.video,saved);File.WriteAllText(t.prefs,prefsBefore);
       t.adapter=previous;t.ReadValues();t.SetTab(oldTab);t.RecheckRestart();t.Result();
    }
 }
 static void VerifyLayout(Painel t,Bitmap screen){
    foreach(Size dim in new[]{new Size(1280,720),new Size(1920,1080),new Size(3840,2160),new Size(380,280)}){
       var area=new Rectangle(new Point(-dim.Width,-10),dim);
       foreach(bool full in new[]{true,false})for(int anchor=0;anchor<4;anchor++)for(int mode=1;mode<3;mode++){
          float factor;var box=FittedBounds(area,full,mode,anchor,out factor);
          if(!area.Contains(box)||factor<=0||factor>2.2f)throw new Exception("Painel fora da janela");
       }
    }
    t.SetTab(6);
    var m=new Message();
    t.ProcessCmdKey(ref m,Keys.End);
    if(t.sel!=t.names.Length-1||t.sel-t.scroll!=visibleRows-1)throw new Exception("Fim de lista");
    t.ProcessCmdKey(ref m,Keys.Home);
    if(t.sel!=0||t.scroll!=0)throw new Exception("Início de lista");
    t.ProcessCmdKey(ref m,Keys.Control|Keys.Down);
    if(t.sel!=visibleRows)throw new Exception("Navegação rápida");
    t.ProcessCmdKey(ref m,Keys.Tab);
    if(t.tab!=perfTab)throw new Exception("Navegação por abas");
    t.ProcessCmdKey(ref m,Keys.Shift|Keys.Tab);
    if(t.tab!=6)throw new Exception("Navegação reversa");
    t.sel=4;t.scroll=0;
    using(var g=Graphics.FromImage(screen))t.PaintPanel(g);
    screen.Save(Path.Combine(home,"experimental.png"));
    foreach(int size in new[]{720,1080,2160}){
       float factor;var rect=FittedBounds(new Rectangle(-size,0,size*16/9,size),true,0,0,out factor);t.scale=factor;
       t.OnMouseDown(new MouseEventArgs(MouseButtons.Left,1,(int)(110*t.scale),(int)(143*t.scale),0));
       if(t.tab!=1)throw new Exception("Clique em escala "+size);
       t.SetTab(6);t.sel=4;
       using(var image=new Bitmap(rect.Width,rect.Height))using(var graphics=Graphics.FromImage(image)){
          t.PaintPanel(graphics);image.Save(Path.Combine(home,"painel-"+size+".png"));
       }
    }
    t.scale=1f;
    if(!t.IsExperimental(t.names[4])||!t.Hint(t.names[4]).Contains("Experimental"))throw new Exception("Experimental");
    if(t.choices["first_person_fov"].Length!=52||t.choices["gamma"].Length!=32||t.choices["lens_flares_screen_res_div_exponent"].Length!=6)
       throw new Exception("Faixas inteiras");
    foreach(var pair in t.catalog){
       if(!t.choices.ContainsKey(pair.Key)||t.restart.Contains(pair.Key)!=pair.Value.restart||
          t.IsExperimental(pair.Key)!=(pair.Value.group=="Experimentais")||t.Caption(pair.Key,"")!=pair.Value.label)
          throw new Exception("Catálogo "+pair.Key);
    }
    foreach(var k in new[]{"desired_fps","graphics_quality_preset","texture_quality","sharpen_intensity"}){
       if(!t.Hint(k).Contains("sem efeito identificado"))throw new Exception("Ressalva "+k);
    }
    Log("Catálogo "+t.catalog.Count+" · reinício, faixas, navegação e limites verificados");
 }
 static void VerifyTelemetry(Painel t,Bitmap screen,string fixture){
    const string report="DIMAS_GPU_V1 scale_req=fsr scale=fsr scale_ver=4.1.2 fg_req=fsr fg=fsr fg_ver=3.1.5 reflex_req=off reflex=off vram_mib=6217 budget_mib=8192 base_fps=39.92 present_fps=79.31 generated=197 fallback=no render=1280x720 output=1920x1080 nr_frames=0 p50_ms=24.976 p95_ms=31.001 p99_ms=42.003";
    string old=t.logPath;
    t.logPath=Path.Combine(fixture,"perf-"+Guid.NewGuid().ToString("N")+".log");
    File.WriteAllText(t.logPath,new string('x',70000)+"\n"+DateTime.UtcNow.ToString("o")+" INFO "+report);
    t.ReadGpuLog();
    if(t.CurrentGpu()!=null)throw new Exception("Linha incompleta");
    File.AppendAllText(t.logPath,"\n");t.ReadGpuLog();
    var item=t.CurrentGpu();
    string active=report+" gameplay=playing focus=active min_draws=3870.00 making=0 dropped=0 antilag=on";
    var fresh=GpuWindow.Parse(active,DateTime.UtcNow);
    if(!fresh.Playable||fresh.SceneLabel!=""||fresh.antiLag!="on"||item==null||item.Playable||GpuWindow.Parse(report+" focus=active",DateTime.UtcNow).Playable)
       throw new Exception("Estado de jogo ativo");
    foreach(string scene in new[]{"gameplay=inactive","gameplay=mixed","gameplay=unknown","focus=background","focus=mixed","min_draws=240.80","making=1","dropped=2"}){
       string key=scene.Split('=')[0];
       var hidden=GpuWindow.Parse(Regex.Replace(active,@"\b"+key+@"=\S+",scene),DateTime.UtcNow);
       if(hidden.Playable||hidden.SceneLabel.Length==0)throw new Exception("Cena inválida "+scene);
    }
    if(item==null||item.baseRate!=39.92||item.outRate!=79.31||item.ScaleText()!="FSR 4.1.2"||item.FgText()!="FSR 3.1.5"||item.p99!="42,0"||item.render!="1280x720"||item.Fresh(item.stamp.AddSeconds(10)))throw new Exception("Telemetria");
    File.AppendAllText(t.logPath,"outra linha\n");t.ReadGpuLog();
    if(t.CurrentGpu()!=item)throw new Exception("Telemetria antiga reutilizada");
    t.SetTab(perfTab);
    using(var g=Graphics.FromImage(screen))t.PaintPanel(g);
    screen.Save(Path.Combine(home,"telemetria.png"));
    if(GpuWindow.Parse(report.Replace("79.31","unknown"),DateTime.UtcNow).outRate!=0||
       GpuWindow.Parse(report.Replace("39.92","NaN"),DateTime.UtcNow)!=null||
       GpuWindow.Parse(report+" fg=dlss",DateTime.UtcNow)!=null)
       throw new Exception("Amostra inválida");
    File.WriteAllText(t.logPath,DateTime.UtcNow.AddMinutes(-10).ToString("o")+" "+report+"\n");
    t.ReadGpuLog();
    if(t.CurrentGpu()!=null)throw new Exception("Amostra vencida");
    File.Delete(t.logPath);t.logPath=old;t.latestGpu=null;t.logOffset=-1;
    Log("Amostras sintéticas · recuperação após linha parcial, valores desconhecidos e idade verificados");
 }
 static void VerifyBridge(Painel t){
    DateTime stamp=DateTime.UtcNow;
    string id=t.token=Guid.NewGuid().ToString("N");
    t.waiting=true;t.requestedValues["first_person"]="off";
    const string ok="first_person\toff\toff\trunning\t";
    t.ReceiveEngine(new[]{"different",ok},stamp);
    t.ReceiveEngine(new[]{id,ok,ok},stamp);
    t.ReceiveEngine(new[]{id,"first_person\toff\toff\tinvalid\t"},stamp);
    if(!t.waiting||t.actual.Count!=0)throw new Exception("Confirmação inválida");
    t.ReceiveEngine(new[]{id,"first_person\toff\ton\tpending\t"},stamp);
    if(t.waiting||!t.unconfirmed||!t.detail.Contains("1 em fila"))throw new Exception("Fila ignorada");
    t.ReceiveEngine(new[]{id,ok},stamp);
    if(t.waiting||t.unconfirmed||!t.detail.Contains("1 aceito"))throw new Exception("Aceite divergente");
    t.ReceiveEngine(new[]{id,"first_person\toff\toff\tenv\t"},stamp);
    if(!t.unconfirmed)throw new Exception("Controle externo");
    t.requestedValues.Clear();t.requestedValues["taa"]="0";
    t.ReceiveEngine(new[]{id,"taa\t0\tdefault\trestart\t"},stamp);
    if(!t.detail.Contains("1 reinício"))throw new Exception("Reinício omitido");
    t.requestedValues.Clear();t.requestedValues["desired_fps"]="default";
    t.ReceiveEngine(new[]{id,"desired_fps\tdefault\tdefault\trunning\t"},stamp);
    if(!t.unconfirmed)throw new Exception("Efeito experimental não foi verificado");
    t.actual.Clear();t.requestedValues.Clear();t.token=t.lastSummary="";t.unconfirmed=false;t.Result();
    Log("Respostas simuladas do motor · identificação, fila, reinício e ressalvas verificados");
 }
 static void VerifyConflicts(Painel t){
    t.SetTab(4);t.Edit(1);
    string original=File.ReadAllText(t.video);
    using(var competing=File.Open(t.settingsLock,FileMode.OpenOrCreate,FileAccess.ReadWrite,FileShare.None)){
       t.Commit();
       if(t.title!="Perfil em uso"||File.ReadAllText(t.video)!=original)throw new Exception("Escrita concorrente");
    }
    File.WriteAllText(t.video,original+"\r\n; outra edição\r\n");t.Commit();
    if(t.title!="Falha ao aplicar"||!File.ReadAllText(t.video).Contains("outra edição"))throw new Exception("Conflito de arquivo");
    File.WriteAllText(t.video,original);t.Discard();
    // Hold the second file without delete sharing to force the rollback path.
    t.SetTab(0);t.Edit(1);t.sel=5;t.Edit(1);
    using(var busy=File.Open(t.file,FileMode.Open,FileAccess.Read,FileShare.ReadWrite)){
       t.Commit();
       if(t.title!="Falha ao aplicar"||File.ReadAllText(t.video)!=original)throw new Exception("Reversão do lote");
    }
    t.Discard();
    File.WriteAllText(t.video,original+"\r\ngamma = 5\r\n");t.ReadValues();
    if(t.ready)throw new Exception("Chave duplicada");
    t.Edit(1);t.Commit();
    if(!File.ReadAllText(t.video).Contains("gamma = 5"))throw new Exception("Sobrescrita inesperada");
    File.WriteAllText(t.video,original);t.Discard();t.message="";
    string startResolution=t.values["Resolution"];
    foreach(string size in outputs){
       t.values["Resolution"]=size;t.Commit();t.ReadValues();
       if(!t.ready||t.values["Resolution"]!=size)throw new Exception("Resolução "+size);
    }
    t.values["Resolution"]=startResolution;t.Commit();t.ReadValues();
    if(!t.ready||t.values["Resolution"]!=startResolution)throw new Exception("Restaurar resolução");
    Log("Conflitos de escrita, reversão, chaves duplicadas e 11 resoluções verificados");
 }
 // MainModule can be null while the loader is still populating modules.
 // Ask Windows for this process's image, keep the same handle, and only
 // accept the runtime next to this panel. No enumeration of loaded DLLs.
 [DllImport("kernel32.dll", CharSet=CharSet.Unicode, ExactSpelling=true, SetLastError=true)]
 static extern bool QueryFullProcessImageNameW(IntPtr process, uint flags, StringBuilder image, ref uint size);
 static string ReadImage(Process p){
    var path=new StringBuilder(32768);
    uint capacity=(uint)path.Capacity;
    return QueryFullProcessImageNameW(p.Handle,0,path,ref capacity) ? path.ToString() : null;
 }
 static bool MatchRuntime(string expected,Func<string> read,Func<int,bool> ended){
    for(int n=0;n<60;n++){
       string image=read();
       if(!String.IsNullOrWhiteSpace(image))
          return String.Equals(Path.GetFullPath(image),Path.GetFullPath(expected),StringComparison.OrdinalIgnoreCase);
       if(ended(50))return false;
    }
    return false;
 }
 static void VerifyRuntime(){
    using(var self=Process.GetCurrentProcess()){
       if(!MatchRuntime(Application.ExecutablePath,()=>ReadImage(self),self.WaitForExit))
          throw new Exception("Identificação do painel");
    }
    string target=Path.Combine(home,@"runtime\vodka.exe");
    int attempts=0,waits=0;
    if(!MatchRuntime(target,()=>++attempts<4?null:target,ms=>{waits++;return false;})||waits!=3)
       throw new Exception("Inicialização antes do carregamento do motor");
    if(MatchRuntime(target,()=>Path.Combine(home,"vodka.exe"),ms=>false))
       throw new Exception("Aceitou outra instalação");
    attempts=0;
    if(MatchRuntime(target,()=>{attempts++;return null;},ms=>true)||attempts!=1)
       throw new Exception("Motor saiu cedo");
    attempts=0;
    if(MatchRuntime(target,()=>{attempts++;return null;},ms=>false)||attempts!=60)
       throw new Exception("Prazo de inicialização");
 }
 // Retain only the process exit status for this exact launch. A teardown
 // message precedes process exit and cannot establish a successful return.
 static void SaveExitCode(string session,Process engine){
    if(!Regex.IsMatch(session??"",@"\A[0-9]{8}-[0-9]{6}-[0-9]{3}-modo[0-3]\z"))return;
    try{
       var dir=Path.Combine(home,"resultados");
       if(!engine.HasExited||(File.GetAttributes(dir)&FileAttributes.ReparsePoint)!=0)return;
       string file=Path.Combine(dir,session);
       if(!File.Exists(file+".pending"))return;
       byte[] value=Encoding.ASCII.GetBytes(engine.ExitCode.ToString(CultureInfo.InvariantCulture));
       using(var outFile=new FileStream(file+".exit",FileMode.CreateNew,FileAccess.Write,FileShare.None)){
          outFile.Write(value,0,value.Length);
          outFile.Flush(true);
       }
    }catch(Exception){Log("Não foi possível confirmar a saída do motor.");}
 }
 [STAThread] static void Main(string[] args){
   string stage="preparar janela";
   try{
     UsePerMonitorPixels();Application.EnableVisualStyles();
     if(args.Length==2&&args[0]=="test"){
       stage="testar inicialização";
       VerifyRuntime();
       string dir=Path.Combine(home,"f4-test-"+Guid.NewGuid().ToString("N"));
       Directory.CreateDirectory(dir);
       foreach(var name in new[]{"bindings.ini","settings.ini","opcoes.json","logo.png","preferencias.json"}){
          string input=Path.Combine(args[1],name);
          if(File.Exists(input))File.Copy(input,Path.Combine(dir,name));
       }
       if(!File.Exists(Path.Combine(dir,"preferencias.json")))File.WriteAllText(Path.Combine(dir,"preferencias.json"),"{\"Resolution\":2,\"ConsoleModel\":\"series-s\"}");
       var t=new Painel(null,Path.Combine(dir,"bindings.ini"),dir,Path.Combine(dir,"settings.ini"));
       if(!t.ready||!t.legacyCatalog&&t.catalog.Count<122||t.legacyCatalog&&File.Exists(Path.Combine(dir,"opcoes.json")))throw new Exception("Carga do catálogo");
       t.opened=true;t.fps="34";t.ms="29.4";t.sel=4;t.count=64;
       for(int i=0;i<64;i++)t.graph[i]=(float)(34+Math.Sin(i*.5)*5+(i%5));
       const string pair="DLSS 2x configured, recent average 2.0x.";
       if(OutputFps("32",pair,1)!="≈64"||OutputFps("32",pair,4)!="--"||
          OutputFps("32",pair.Replace("2.0x","1.5x"),1)!="≈48"||
          OutputFps("32",pair.Replace("2.0x","1.0x"),1)!="--"||
          OutputFps("32","DLSS 2x configured, waiting for samples.",1)!="--"||
          OutputFps("--",pair,1)!="--")throw new Exception("Teste de FPS");
       t.actual["frame_generation"]=new[]{"frame_generation","2x","2x","running",pair};
       t.reportTime=DateTime.UtcNow;t.hud=2;t.opened=false;
       using(var img=new Bitmap(300,98))using(var ctx=Graphics.FromImage(img)){
          t.PaintPanel(ctx);img.Save(Path.Combine(home,"hud.png"));
       }
       t.opened=true;t.hud=0;t.actual.Clear();
       using(var bmp=new Bitmap(width,height))using(var g=Graphics.FromImage(bmp)){
        g.Clear(t.BackColor);t.PaintPanel(g);bmp.Save(Path.Combine(home,"painel.png"));
        VerifyAdapters();VerifyMixedProfile(t,bmp,g);VerifyLayout(t,bmp);VerifyTelemetry(t,bmp,dir);VerifyBridge(t);VerifyConflicts(t);
        string ini0=File.ReadAllText(t.video),pref0=File.ReadAllText(t.prefs);
        t.SetTab(3);t.Edit(1);t.SetTab(1);t.Edit(1);
        if(t.Changes().Count<2||File.ReadAllText(t.video)!=ini0||File.ReadAllText(t.prefs)!=pref0)throw new Exception("Rascunho");
        t.PaintPanel(g);bmp.Save(Path.Combine(home,"pendentes.png"));
        t.Discard();if(t.Changes().Count!=0)throw new Exception("Descartar");
        t.SetTab(0);t.sel=6;t.Edit(1);t.Commit();
        if(t.title!="Aplicado agora")throw new Exception("Monitor");
        t.Edit(-1);t.Commit();
        t.SetTab(t.values["upscaler"]=="fsr"?3:2);t.Edit(1);t.Commit();if(!t.needsRestart)throw new Exception("Escala gráfica");
        t.Edit(-1);t.Commit();if(t.needsRestart)throw new Exception("Restaurar escala");
        t.SetTab(2);t.sel=2;t.Edit(1);t.Commit();if(!t.unconfirmed)throw new Exception("Sem confirmação");
        t.Edit(-1);t.Commit();t.SetTab(1);t.Edit(1);t.Commit();
        if(!t.needsRestart)throw new Exception("Reinício");
        t.PaintPanel(g);bmp.Save(Path.Combine(home,"reinicio.png"));
        t.Edit(-1);t.Commit();
        t.SetTab(0);t.sel=5;t.Edit(1);
        string original=File.ReadAllText(t.file);
        File.WriteAllText(t.file,ReplaceValue(original,"InvertY",t.values["InvertY"]));
        t.Commit();if(t.title!="Falha ao aplicar")throw new Exception("Conflito");
        File.WriteAllText(t.file,original);t.Discard();
        foreach(var key in new[]{"texture_detail","taa","upscaler_mode","motion_blur","scaling_mode","sync_interval"})
           if(!t.restart.Contains(key))throw new Exception("Reinício ausente "+key);
        if(t.restart.Contains("first_person")||t.restart.Contains("reflex"))throw new Exception("Bloqueio indevido");
        t.SetTab(4);
        var originals=new Dictionary<string,string>();
        foreach(var k in new[]{"texture_detail","first_person","taa"})originals[k]=t.values[k];
        t.values["texture_detail"]="full";t.values["first_person"]="off";string testTaa=originals["taa"]=="default"?"0":"default";t.values["taa"]=testTaa;
        t.Pending();
        if(t.Changes().Count!=3||!t.detail.StartsWith("2 para"))throw new Exception("Alteração mista: "+t.detail);
        t.Commit();t.ReadValues();
        if(!t.needsRestart||t.values["taa"]!=testTaa||t.values["texture_detail"]!="full"||t.values["first_person"]!="off")throw new Exception("Lote incompleto");
        foreach(var p in originals)t.values[p.Key]=p.Value;
        t.Pending();t.Commit();t.ReadValues();
        if(t.needsRestart)throw new Exception("Restaurar lote");
        Log("Lote da falha validado: TAA e texturas para reinício, câmera ao vivo.");
        var all=new HashSet<string>();
        for(int pg=0;pg<t.tabs.Length;pg++){
          t.SetTab(pg);t.PaintPanel(g);
          if(pg==modsTab){
             string mock=Path.Combine(t.modFolder,"Exemplo.asi");
             File.WriteAllText(mock,"fixture");t.ReadValues();t.sel=2;
             string oldSpeed=t.values["speed"];t.Edit(1);t.Commit();t.ReadValues();
             if(t.values["speed"]==oldSpeed)throw new Exception("Velocímetro");
             t.Edit(1);t.Commit();t.ReadValues();if(t.values["speed"]!=oldSpeed)throw new Exception("Restaurar velocímetro");

             Log("Velocímetro OK");t.sel=6;
             if(t.names[6]!="mod:Exemplo.asi")throw new Exception("Lista");
             t.MoveSelection(0);t.Edit(1);
             if(t.trustKey==null||t.Changes().Count!=0)throw new Exception("Ativação sem confiança");
             t.PaintPanel(g);bmp.Save(Path.Combine(home,"confianca.png"));
             var msg=new Message();t.ProcessCmdKey(ref msg,Keys.Control|Keys.Enter);
             if(File.Exists(t.modList))throw new Exception("Atalho ativou mod sem confirmação");
             t.ProcessCmdKey(ref msg,Keys.Escape);
             if(t.trustKey!=null||t.values[t.names[6]]!="off")throw new Exception("Cancelar confiança");
             t.Edit(1);File.WriteAllText(mock,"changed");t.ProcessCmdKey(ref msg,Keys.Control|Keys.T);
             if(t.values[t.names[6]]!="off")throw new Exception("Arquivo alterado durante confirmação");
             t.Edit(1);t.ProcessCmdKey(ref msg,Keys.Control|Keys.T);t.Discard();
             if(t.values[t.names[6]]!="off")throw new Exception("Descartar mod");
             t.Edit(1);t.ConfirmTrust();File.WriteAllText(mock,"changed again");t.Commit();
             if(t.title!="Falha ao aplicar"||File.Exists(t.modList))throw new Exception("Arquivo alterado antes de aplicar");
             t.Discard();t.Edit(1);t.ConfirmTrust();t.Commit();t.ReadValues();
             if(!t.needsRestart||!File.ReadAllText(t.modList).Contains("Exemplo.asi"))throw new Exception("Salvar mod");
             t.PaintPanel(g);bmp.Save(Path.Combine(home,"mods.png"));
             t.sel=5;t.Edit(1);t.Commit();t.ReadValues();
             if(File.ReadAllText(t.modList)!=""||!File.Exists(mock))throw new Exception("Desativar todos");
             File.WriteAllText(t.modList,"invalido\n");t.ReadValues();
             if(!t.badList)throw new Exception("Lista inválida não reconhecida");
             t.sel=5;t.Edit(1);t.Commit();t.ReadValues();
             if(t.badList||File.ReadAllText(t.modList)!="")throw new Exception("Redefinir lista inválida");
             if(customTheme && (C("56EAF6").ToArgb()!=Tint(155,39).ToArgb() || C("9F115F").ToArgb()!=Tint(38,30).ToArgb() ||
                C("111420").GetBrightness()>=C("56EAF6").GetBrightness()))throw new Exception("Cor personalizada");
             int theme=Array.IndexOf(t.names,themeKey),diag=Array.IndexOf(t.names,diagKey);
             if(theme<0||diag<0||t.ModText(themeKey)!=((cyan||customTheme)?"Ativo na sessão":"Inativo")||
                t.ModText(diagKey)!=(diagnostics?"Ativo na sessão":"Inativo"))throw new Exception("Pacotes");
             t.MoveSelection(diag-t.sel);t.Edit(1);
             if(t.Changes().Count!=0)throw new Exception("Pacote alterado durante sessão");
             t.PaintPanel(g);bmp.Save(Path.Combine(home,"pacotes.png"));
             Log("Mods OK: seleção, confirmação, alteração de hash, descarte, desativação e pacotes.");continue;
          }
          if(pg==perfTab){
             t.SampleWindows(0);t.SampleWindows(1001);
             if(t.cpuText=="—"||t.ramText=="—")throw new Exception("CPU/RAM");
             t.sel=0;string pr=t.Priority();t.Edit(1);t.Commit();if(t.Priority()==pr)throw new Exception("Prioridade");
             t.Edit(-1);t.Commit();if(t.Priority()!=pr)throw new Exception("Restaurar prioridade");
             t.sel=1;t.Edit(1);t.Commit();if(t.timer.Interval!=500)throw new Exception("Timer");
             t.Edit(-1);t.Commit();
             t.sel=2;
             int[] cycle=t.sessionStart["texture_detail"]=="2 levels down"?new[]{1,2,4,0}:new[]{1,2,3,4,0};
             foreach(int z in cycle){
                t.Edit(1);t.Commit();t.ReadValues();
                if(t.CurrentPlan()!=z)throw new Exception("Plano "+z);
             }
             t.StartBench(0);for(int n=0;n<=30;n++){t.fps=n%2==0?"60":"50";t.Bench(n*1000);}
             if(t.started>=0||t.latest=="—"||t.low!=50||t.samples!=31)throw new Exception("Medição");
             t.StartBench(0);t.Bench(30000);if(t.title!="Teste incompleto")throw new Exception("Sem amostras");
             t.StartBench(0);t.StartBench(1);if(t.started>=0)throw new Exception("Cancelar");
             t.Result();t.PaintPanel(g);bmp.Save(Path.Combine(home,"otimizar.png"));
             Log("OK Windows, perfis e simulação do teste de 30 s");continue;
          }
          if(pg==2||pg==3)bmp.Save(Path.Combine(home,t.tabs[pg]+".png"));
          if(pg==1)bmp.Save(Path.Combine(home,"video.png"));
          for(int i=0;i<t.names.Length;i++){
            t.sel=i;string k=t.names[i],v;
            if(!t.values.TryGetValue(k,out v)||!all.Add(k))throw new Exception("Falha "+k);
            if(k=="amdQuality"||k=="nvQuality"||k=="amdFG"||k=="nvFG"){
              var backup=File.ReadAllText(t.video);t.Edit(1);t.Commit();t.ReadValues();
              if(v==t.values[k]||t.values["upscaler"]!=(pg==2?"dlss":"fsr"))throw new Exception("Marca "+k);
              File.WriteAllText(t.video,backup);t.ReadValues();continue;
            }
            if((k=="neural_rendering"||k=="neural_rendering_scale")&&!nrReady){
               if(t.Missing(k)==null)throw new Exception("Ativação sem runtime NR");
               t.Edit(1);
               if(t.values[k]!=v)throw new Exception("Opção NR habilitada sem suporte");
               continue;
            }
            int delta=k=="Sensitivity"&&v=="1"?-1:1;t.Edit(delta);t.Commit();t.ReadValues();if(v==t.values[k])throw new Exception("Gravar "+k);
            t.Edit(-delta);t.Commit();t.ReadValues();if(v!=t.values[k])throw new Exception("Restaurar "+k);
          }
        }
        foreach(var key in t.catalog.Keys)if(!all.Contains(key))throw new Exception("Opção fora do F4 "+key);
        Log("Teste OK: "+all.Count+" ajustes em arquivos isolados");
        t.Dispose();
       }
       if(ReplaceValue("AimSensitivity = 3\r\nSensitivity = 1 # abc","Sensitivity","2")!="AimSensitivity = 3\r\nSensitivity = 2 # abc")throw new Exception("teste");
       return;
     }
     int id;if(args.Length<1||!int.TryParse(args[0],out id))return;
     bool first;using(var guard=new Mutex(true,"Local\\CampanhaPainel_"+id,out first)){
       if(!first)return;
       stage="identificar o motor";
       using(var p=Process.GetProcessById(id)){
          string runner=Path.Combine(home,"runtime");
          if(p.HasExited || !MatchRuntime(Path.Combine(runner,"vodka.exe"),()=>ReadImage(p),p.WaitForExit)){
             Log("F4 cancelado. O motor encerrou ou pertence a outra instalação.");
             Environment.ExitCode=2;
             return;
          }
          string profile=args.Length>1&&args[1]=="1"?Path.Combine(home,"Campanha-alternativa"):Path.Combine(runner,"data");
          stage="iniciar o F4";
          using(var f=new Painel(p,Path.Combine(runner,"bindings.ini"),home,Path.Combine(profile,@"7952987A\settings.ini"))){
             stage="monitorar a partida";
             if(args.Length==2&&args[1]=="preview")f.CheckPanel();
             // Keep the verified process handle until its exit code is read.
             GC.KeepAlive(p.Handle);
             Application.Run();
             if(args.Length==3)SaveExitCode(args[2],p);
          }
       }
     }
   }catch(Exception e){
      Log("Falha ao "+stage+" ("+e.GetType().Name+", "+(e.TargetSite==null?"?":e.TargetSite.Name)+") "+e.Message);
      Environment.ExitCode=1;
   }
 }
}
