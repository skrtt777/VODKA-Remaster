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
 [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h,int command);
 readonly Process game;
 readonly string file;
 readonly System.Windows.Forms.Timer timer=new System.Windows.Forms.Timer();
 static readonly string home=AppDomain.CurrentDomain.BaseDirectory;
 static readonly CultureInfo inv=CultureInfo.InvariantCulture;
 static readonly Regex sample=new Regex(@"(\d+) fps\s+([\d.]+) ms/frame",RegexOptions.Compiled);

 const int width=492,top=175,row=40,height=744,visibleRows=8;
 readonly string[] tabs={"Câmera","Vídeo","NVIDIA","AMD","Mundo","Ajustes","Avançado","Otimizar","Mods"};
 readonly string[] menuData={"first_person:Primeira pessoa|first_person_fov:Campo de visão|VehicleAutoCenter:Centralizar ao dirigir|Sensitivity:Sensibilidade da câmera|AimSensitivity:Sensibilidade da mira|InvertY:Inverter eixo vertical|counter:Monitor de FPS|corner:Posição do monitor",
"Resolution:Resolução|display_mode:Modo de exibição|frame_rate:Limite de FPS|sync_interval:Intervalo de sincronização|upscaler_sharpening:Nitidez|upscaler_sharpener:Filtro de nitidez",
"nvQuality:DLSS · Qualidade|nvFG:DLSS · Geração de quadros|reflex:NVIDIA Reflex|ray_reconstruction:Reconstrução de raios|neural_rendering:Renderização neural|neural_rendering_scale:Escala neural|frame_warp:Frame Warp|frame_warp_reach:Alcance do Frame Warp",
"amdQuality:FSR · Qualidade|amdFG:FSR · Geração de quadros|gpu:Perfil Radeon",
"draw_scale:Distância de desenho|crowd_density:Pedestres|traffic_density:Trânsito|texture_detail:Detalhe das texturas|motion_blur:Desfoque de movimento|motion_blur_limit:Limite de desfoque|motion_blur_scale:Intensidade do desfoque|depth_of_field:Profundidade de campo|vignette:Vinheta|aim_vignette:Vinheta de mira|dark_edges:Bordas escuras|heat_haze:Ondulação de calor|scaling_mode:Escala interna|taa:Antisserrilhamento TAA|rain_fix:Correção da chuva",
"gamma:Gama|hdr:HDR|hdr_peak_brightness:Pico de brilho HDR|hdr_black_level:Nível de preto HDR|hdr_brightness:Brilho HDR|hdr_paper_white:Branco do HUD|left_stick_sensitivity:Sensibilidade esquerda|left_stick_curve:Curva esquerda|right_stick_sensitivity:Sensibilidade direita|right_stick_curve:Curva direita|panel_scale:Escala do monitor nativo|perf_alerts:Alertas de desempenho|panel_position:Posição do monitor nativo|menu_scale:Escala do menu nativo|overlay_opacity:Opacidade do menu nativo",
"upscaler:Técnica de imagem|upscaler_mode:Qualidade da imagem|frame_generator:Técnica de geração|frame_generation:Geração de quadros|desired_fps:Meta de FPS|directional_shadow_quality:Sombras direcionais|global_illumination_quality:Iluminação global|graphics_quality_preset:Perfil gráfico|lighting_quality:Iluminação|local_shadow_quality:Sombras locais|mirror_quality:Espelhos|particle_quality:Partículas|reflection_quality:Reflexos|subsurface_scatter_quality:Dispersão subsuperficial|tessellation:Tesselação|texture_quality:Texturas|volumetrics_quality:Volumetria|water_quality:Água|async_compute_enabled:Computação assíncrona|alpha_transmission:Transmissão alfa|bvh_quality:Qualidade BVH|damage_models_enabled:Modelos de dano|decal_quality:Decalques|decoration_resolution_shift:Resolução de detalhes|deepsurface_quality:Superfícies profundas|directional_screen_space_shadow_quality:Sombras em tela|fur_display_quality:Pelagem|grass_lod:Detalhe da grama|hair_gpu_memory_budget:Memória de cabelo|hair_simulation_quality:Simulação de cabelo|lod_scale:Distância de detalhe|tex_lod_scale_global:Texturas globais|tex_lod_scale_mat_high:Materiais altos|tex_lod_scale_mat_med:Materiais médios|tex_lod_scale_mat_low:Materiais baixos|tex_lod_scale_buildings:Texturas de prédios|tex_lod_scale_objects:Texturas de objetos|tex_lod_scale_hd:Texturas HD|tex_lod_scale_orphan_hd:Texturas HD isoladas|tex_lod_scale_lod:Texturas LOD|tex_lod_scale_slod1:Texturas SLOD 1|tex_lod_scale_slod2:Texturas SLOD 2|tex_lod_scale_slod3:Texturas SLOD 3|tex_lod_scale_slod4:Texturas SLOD 4|small_cull_threshold:Corte de objetos pequenos|max_tex_upgrades_per_frame:Texturas por quadro|texture_streaming_quality:Streaming de texturas|lens_flares_screen_res_div_exponent:Resolução dos reflexos de lente|ped_max_texture_quality:Texturas de pedestres|ped_prop_max_texture_quality:Acessórios de pedestres|pom_quality:Mapeamento de relevo|rt_directional_shadows:RT direcional|rt_local_shadows:RT local|rt_lod_light_shadows:RT de luzes distantes|rt_dynamic_shadows:RT dinâmico|shadow_alpha_shadow_quality:Sombras com transparência|shadow_alpha_tinted_shadows:Sombras coloridas|shadow_grass_shadows:Sombras da grama|shadow_long_shadows:Sombras longas|shadow_particle_shadows:Sombras de partículas|shadow_soft_shadows:Sombras suaves|sharpen_intensity:Intensidade de nitidez|ssro_sample_count:Amostras SSRO|transfer_queues_enabled:Filas de transferência|tree_quality:Árvores|tree_tessellation_enabled:Tesselação de árvores|imposter_quality:Objetos distantes|vehicle_lod_bias:Detalhe de veículos|vehicle_max_texture_quality:Texturas de veículos|vehicle_hd_count:Veículos em HD|volumetrics_lighting_quality:Luz volumétrica|volumetrics_raymarch_resolution_unclamped:Resolução de raios volumétricos|water_lighting_quality:Iluminação da água|water_reflection_res_x:Reflexos na água · largura|water_reflection_res_y:Reflexos na água · altura|water_reflection_ssr:Reflexos SSR na água|water_simulation_quality:Simulação da água|water_surface_wave_sim_quality:Simulação de ondas|water_tessellation_quality:Tesselação da água|weapon_max_texture_quality:Texturas de armas|world_height_shadow_quality:Sombras do terreno|map_msaa:MSAA do mapa|vrs_enabled:Sombreamento variável|timecycle_quality:Ciclo de iluminação|manual_mip_bias:Ajuste de mipmap","priority:Prioridade no Windows|refresh:Atualização do painel|plan:Perfil de mundo|bench:Teste de 30 segundos|cpu:CPU do jogo|ram:RAM do jogo|latest:Último · média / mínima|previous:Anterior · média / mínima"};
 int tab,scroll,hud,corner;
 string[] items,names;
 string video,prefs,monitor;
 readonly Dictionary<string,string[]> choices=new Dictionary<string,string[]>();
 readonly Dictionary<string,string> values=new Dictionary<string,string>();
 readonly HashSet<string> restart=new HashSet<string>();
 readonly Dictionary<string,string> labels=new Dictionary<string,string>{
 {"default","Padrão"},{"off","Desligado"},{"on","Ligado"},{"native","Nativo"},{"auto","Auto"},{"always","Sempre"},{"full","Completo"},{"linear","Linear"},{"quadratic","Quadrática"},{"quality","Qualidade"},{"balanced","Equilibrado"},{"ultra quality","Ultra qualidade"},{"performance","Desempenho"},{"ultra performance","Ultra desempenho"},{"windowed","Janela"},{"borderless","Sem bordas"},{"dlss","DLSS"},{"fsr","AMD FSR"},{"xess","XeSS"},{"rcas","RCAS"},{"nis","NIS"},{"cas","CAS"},{"1 level down","−1 nível"},{"2 levels down","−2 níveis"},{"low","Baixa"},{"medium","Média"},{"high","Alta"},{"ultra","Ultra"},{"top-left","Superior esq."},{"bottom-left","Inferior esq."},{"top-right","Superior dir."},{"bottom-right","Inferior dir."},{"2x","2×"},{"3x","3×"},{"4x","4×"},{"boost","Boost"}};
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
    if(n==3||n==4)a[3]=a[3]=="2 levels down"?a[3]:"1 level down";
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
    return "Média e menor leitura de FPS renderizados, sem quadros gerados.";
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
    float n;
    if((lastSample<0||now-lastSample>=900)&&float.TryParse(fps,NumberStyles.Float,inv,out n)&&n>0){
       sum+=n;low=Math.Min(low,n);samples++;lastSample=now;
    }
    if(now-started<30000)return;
    started=-1;
    if(samples<20){Status("Teste incompleto","Poucas leituras de FPS. Repita com o jogo em foco.","FFD790");return;}
    previous=latest;latest=(sum/samples).ToString("0.0")+" / "+low.ToString("0")+" FPS";
    Log("Teste 30 s: "+latest+" / "+samples+" amostras / "+Priority());
    if(Changes().Count==0&&!needsRestart&&!unconfirmed)Status("Teste concluído","Média e mínima na aba Otimizar.","56EAF6");
 }

 const int modsTab=8;
 string modFolder,modList,modSnapshot="";
 readonly SortedSet<string> modNames=new SortedSet<string>(StringComparer.OrdinalIgnoreCase);
 readonly Dictionary<string,string> loadedMods=new Dictionary<string,string>(StringComparer.OrdinalIgnoreCase);
 static bool IsMod(string k){return k.StartsWith("mod:",StringComparison.Ordinal);}
 static bool ModName(string n){
    return n.Length>4&&Path.GetFileName(n)==n&&n.IndexOfAny(Path.GetInvalidFileNameChars())<0&&
        (n.EndsWith(".dll",StringComparison.OrdinalIgnoreCase)||n.EndsWith(".asi",StringComparison.OrdinalIgnoreCase));
 }
 string ModHash(string name){
    if(!ModName(name))throw new InvalidDataException();
    string path=Path.Combine(modFolder,name);
    if((File.GetAttributes(path)&FileAttributes.ReparsePoint)!=0)throw new IOException("Atalho");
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
             if(line.Contains("mods: off"))break;
             if(!line.Contains("::mods:"))continue;
             var m=Regex.Match(line,@"\bMod (.+?) (loaded \(|did not load \()"); 
             if(m.Success)loadedMods[m.Groups[1].Value]=m.Groups[2].Value.StartsWith("loaded")?"Carregado":"Falhou";
             var eventPath=Regex.Match(line,@"path=(.+?\.(?:dll|asi))(?=\s|$)",RegexOptions.IgnoreCase);
             if(eventPath.Success){
                string name=Path.GetFileName(eventPath.Groups[1].Value);
                loadedMods[name]=line.Contains("mod loaded")?"Carregado":line.Contains("mod failed")?"Falhou":"Via host";
             }
          }
       }
    }catch(IOException){}
 }
 void ScanMods(){
    Directory.CreateDirectory(modFolder);
    foreach(string n in modNames){values.Remove("mod:"+n);restart.Remove("mod:"+n);}
    modNames.Clear();
    foreach(string path in Directory.GetFiles(modFolder)){
       var name=Path.GetFileName(path);
       if(ModName(name)&&(File.GetAttributes(path)&FileAttributes.ReparsePoint)==0)modNames.Add(name);
    }
    modSnapshot=File.Exists(modList)?File.ReadAllText(modList):"";
    var selected=new Dictionary<string,string>(StringComparer.OrdinalIgnoreCase);
    foreach(string line in modSnapshot.Split('\n')){
       var pair=line.TrimEnd('\r').Split('\t');
       if(pair.Length==2&&Regex.IsMatch(pair[0],"^[A-F0-9]{64}$")&&ModName(pair[1])){
          modNames.Add(pair[1]);selected[pair[1]]=pair[0];
       }
    }
    ReadLoaded();
    foreach(string n in loadedMods.Keys)if(ModName(n))modNames.Add(n);
    foreach(string n in modNames){
       string key="mod:"+n;
       values[key]=selected.ContainsKey(n)?selected[n]:"off";
       restart.Add(key);if(!sessionStart.ContainsKey(key))sessionStart[key]=values[key];
    }
    if(tab==modsTab)ModRows();
 }
 void ModRows(){
    var captions=new List<string>{"Primeira pessoa","Correção da chuva","Velocímetro e medidores","Pasta de mods","Verificar arquivos","Desativar mods externos"};
    var keys=new List<string>{"first_person","rain_fix","speed","folder","scan","disable"};
    foreach(var n in modNames){captions.Add(n.Length>29?n.Substring(0,23)+"…"+Path.GetExtension(n):n);keys.Add("mod:"+n);}
    names=keys.ToArray();items=captions.ToArray();sel=Math.Min(sel,names.Length-1);scroll=Math.Max(0,Math.Min(scroll,names.Length-visibleRows));
 }
 string ModText(string k){
    if(k=="speed")return values[k]=="on"?"Ativado":"Desativado";
    if(k=="folder")return "Abrir pasta";
    if(k=="scan")return "Atualizar";
    if(k=="disable")return "Desativar todos";
    if(!IsMod(k))return Pretty(k);
    if(!File.Exists(Path.Combine(modFolder,k.Substring(4))))return values[k]=="off"?"Ausente":"Remover da lista";
    return values[k]=="off"?"Desativado":"Ativado";
 }
 void EditMod(string k){
    try{
       if(k=="speed"){values[k]=values[k]=="on"?"off":"on";Pending();return;}
       if(k=="folder"){Directory.CreateDirectory(modFolder);Process.Start("explorer.exe","\""+modFolder+"\"");ReturnGame();return;}
       if(k=="scan"){
          if(Changes().Count!=0){Feedback("Aplique ou descarte as alterações antes de atualizar.");return;}
          ReadValues();Feedback(modNames.Count+" arquivo(s) na lista de mods.");return;
       }
       if(k=="disable"){foreach(string name in modNames)values["mod:"+name]="off";}
       else values[k]=values[k]=="off"?ModHash(k.Substring(4)):"off";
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
    }else if(IsMod(k)){
       string n=k.Substring(4),state;
       if(!loadedMods.TryGetValue(n,out state))state="Sem carga confirmada";
       titleText="Nesta sessão · "+state;
       desc=n+"  •  Próxima abertura: "+(values[k]=="off"?"desativado":"ativado")+". Use apenas arquivos confiáveis.";
    }else if(k=="disable")desc="Desmarca os arquivos externos para o próximo início. Clique em Aplicar para salvar. Os arquivos serão preservados.";
    Box(g,"1C2538",10,655,472,78);
    TextAt(g,titleText,21,660,14,"56EAF6",true);
    using(var f=new Font("Segoe UI",12,FontStyle.Regular,GraphicsUnit.Pixel))
    using(var brush=new SolidBrush(C("E1E8FA")))
    using(var fmt=new StringFormat(){Trimming=StringTrimming.EllipsisCharacter})
       g.DrawString(desc,f,brush,new RectangleF(21,683,449,46),fmt);
 }

 void SetTab(int i){
   tab=(i+tabs.Length)%tabs.Length;sel=scroll=0;message="";
   if(tab==modsTab){ModRows();Invalidate();return;}
   string[] rows=menuData[tab].Split('|');
   items=new string[rows.Length]; names=new string[rows.Length];
   for(int j=0;j<rows.Length;j++){string[] p=rows[j].Split(':');items[j]=p[1];names[j]=p[0];}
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
    File.WriteAllText(tmp,after,new UTF8Encoding(false));
    try{
       if(File.Exists(path)){
          if(File.ReadAllText(path)!=before)throw new IOException("Alteração simultânea");
          File.Replace(tmp,path,path+".anterior");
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
    bool quality=key.EndsWith("Quality");
    
    var changes=new Dictionary<string,string>();
    string[] levels={"native","ultra quality","quality","balanced","performance","ultra performance","default"};
    bool active=values["upscaler"]==brand;
    if(!active){
       changes["upscaler"]=brand;changes["upscaler_mode"]="quality";
       changes["frame_generator"]=brand;changes["frame_generation"]="off";
       changes["reflex"]=amd?"off":"on";
       changes["frame_warp"]="off";changes["ray_reconstruction"]="off";changes["neural_rendering"]="off";
       changes["upscaler_sharpener"]=amd?"rcas":"default";
    }
    if(quality&&active){
       int ix=Array.IndexOf(levels,values["upscaler_mode"]);
       int targetLevel=(ix+levels.Length+dir)%levels.Length;
       if(!amd&&levels[targetLevel]=="native"&&values["Resolution"]==choices["Resolution"][0])targetLevel=(targetLevel+dir+levels.Length)%levels.Length;
       changes["upscaler_mode"]=levels[targetLevel];
    }
    if(!quality){
       changes["frame_generator"]=brand;
       changes["frame_generation"]=active&&values["frame_generator"]==brand&&values["frame_generation"]=="2x"?"off":"2x";
       if(amd)changes["frame_warp"]="off";
    }
    foreach(var e in changes)if(Array.IndexOf(choices[e.Key],e.Value)<0)throw new IOException(e.Key);
    foreach(var e in changes)values[e.Key]=e.Value;
    Pending();
 }
 void ReadBrands(){
    foreach(string b in new[]{"amd","nv"}){
       string vendor=b=="amd"?"fsr":"dlss";
       values[b+"Quality"]=values["upscaler"]==vendor?values["upscaler_mode"]:"Inativo";
       values[b+"FG"]=values["frame_generator"]==vendor?values["frame_generation"]:"Inativo";
    }
 }

 void ReadValues(){
   try{
    string data=File.ReadAllText(video);
    var rows=Regex.Matches(data,@"(?m)^; Values: (.+?)\. Takes effect ([^\r\n]*)\r?\n([a-z0-9_]+) = ([^\r\n;]+)");
    foreach(Match m in rows){
       string k=m.Groups[3].Value;
       List<string> vals=new List<string>();
       foreach(string part in m.Groups[1].Value.Split(',')){
          var v=part.Trim();var range=Regex.Match(v,@"^(\d+) to (\d+)$");
          if(range.Success){
             int end=int.Parse(range.Groups[2].Value);
             for(int n=int.Parse(range.Groups[1].Value);n<=end&&vals.Count<200;n++)vals.Add(n.ToString());
          }else vals.Add(v);
       }
       if(k=="frame_generation"){vals.Remove("3x");vals.Remove("4x");}
       choices[k]=vals.ToArray();values[k]=m.Groups[4].Value.Trim();
       if(k=="texture_detail"||m.Groups[2].Value.Contains("next start")||m.Groups[2].Value.Contains("renderer's resources again"))restart.Add(k);
    }
    ReadBrands();values["gpu"]=CurrentPreset()==0?(values["upscaler"]=="fsr"?"Personalizado":"Inativo"):modes[CurrentPreset()];var j=File.ReadAllText(prefs);
    choices["Resolution"]=new[]{"3840 × 2160","2560 × 1440","1920 × 1080"};
    string ix=Regex.Match(j,"\"Resolution\"\\s*:\\s*([012])").Groups[1].Value;
    values["Resolution"]=choices["Resolution"][ix==""?0:int.Parse(ix)];
    string b=File.ReadAllText(file);
    foreach(string k in new[]{"VehicleAutoCenter","Sensitivity","AimSensitivity","InvertY"})values[k]=Value(b,k);
    choices["VehicleAutoCenter"]=new[]{"off","on"};choices["InvertY"]=new[]{"0","1"};
    choices["counter"]=new[]{"Desligado","Compacto","Com gráfico"};
    choices["corner"]=new[]{"top-left","top-right","bottom-right","bottom-left"};
    values["counter"]=choices["counter"][hud];values["corner"]=choices["corner"][corner];
    values["speed"]=File.Exists(speedFile)&&File.ReadAllText(speedFile).Trim()=="off"?"off":"on";
    ScanMods();ReadExternal();initial.Clear();foreach(var pair in values)initial[pair.Key]=pair.Value;
    foreach(var pair in values)if(!sessionStart.ContainsKey(pair.Key))sessionStart[pair.Key]=pair.Value;
   }catch(Exception e){Log(e.Message);Feedback("Erro de leitura. Confira os arquivos de configuração.");}
 }
 string Pretty(string k){
    string v;if(!values.TryGetValue(k,out v))return "Indisponível";
    if(k=="InvertY")return v=="1"?"Sim":"Não";
    if(k=="first_person"&&v=="default")return "Padrão";
    if(k=="first_person_fov"&&v!="default")return v+"°";
    if(k=="frame_rate")return v=="default"?"Sem limite":v+" FPS";
    if(k=="Sensitivity"||k=="AimSensitivity")return v.Replace('.',',');
    return labels.ContainsKey(v)?labels[v]:v;
 }
 bool IsLive(string k){
    return k=="VehicleAutoCenter"||k=="Sensitivity"||k=="AimSensitivity"||k=="InvertY"||k=="counter"||k=="corner";
 }
 string Hint(string k){
    if(k=="speed")return "Aplicar ativa o mostrador durante a condução.";
    if(tab==modsTab&&IsMod(k))return "Arquivos externos só mudam ao reiniciar o jogo.";
    if(k=="plan")return PerfHint(k);
    if(restart.Contains(RealKey(k))||k=="Resolution"||k=="frame_rate")return "Salvo ao aplicar. Entra em vigor ao reiniciar o jogo.";
    if(tab==modsTab&&sel>=2)return "Mods externos   ·   Aplicar salva para a próxima abertura.";
    if(tab==perfTab)return PerfHint(k);

    if(k=="amdQuality"||k=="nvQuality")return values[k]=="Inativo"?"− ou + ativa esta tecnologia em Qualidade, sem gerar quadros.":"Altere a qualidade da imagem. Pode exigir reinício.";
    if(k=="amdFG"||k=="nvFG")return "Ativar 2× também seleciona a tecnologia desta aba.";
    if(k=="gpu")return "Experimental   ·   Base sem FSR e FG. − volta ao anterior.";
    if(k=="Sensitivity")return "Para o mouse nativo, ajuste a sensibilidade da mira.";
    if(IsLive(k))return "Clique em Aplicar para atualizar durante a partida.";
    if(tab==6&&sel<4)return "Manual   ·   Permite combinar tecnologias de marcas diferentes.";
    if(tab==6)return "Experimental   ·   Efeito não confirmado no jogo.";

    if(k=="Resolution"||restart.Contains(k)||k=="frame_rate")return "Aplicado na próxima inicialização da campanha.";
    return "Após aplicar, pode ser necessário reiniciar o jogo.";
 }
 readonly Dictionary<string,string> initial=new Dictionary<string,string>();
 string backupDraft;
 string title="Tudo pronto",detail="Altere uma opção e clique em Aplicar.",accent="56EAF6";
 bool needsRestart,unconfirmed;
 readonly Dictionary<string,string> sessionStart=new Dictionary<string,string>();
 List<string> Changes(){
    var result=new List<string>();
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
    Status(n==1?"1 alteração pendente":n+" alterações pendentes",later>0?later+" para a próxima abertura · "+(n-later)+" para agora.":"Aplicar salva as mudanças de todas as abas.","FFD790");
 }
 void Result(){
    if(needsRestart)Status("Reinício necessário","Os ajustes pendentes serão usados na próxima abertura.","FFD790");
    else if(unconfirmed)Status("Salvo · efeito não confirmado","Se nada mudar no jogo, reinicie a campanha.","FFD790");
    else Status("Tudo pronto","Nenhuma alteração pendente.","56EAF6");
 }
 void Discard(){
    backupDraft=null;ReadValues();Result();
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
    if(game==null)return null;
    string root=Path.GetDirectoryName(file);
    string dll=key=="frame_warp"||key=="frame_warp_reach"?"nvngx_latewarp.dll":
      key=="neural_rendering"||key=="neural_rendering_scale"?"nvngx_dlssnr.dll":null;
    if(dll==null)return null;
    foreach(string d in new[]{"","dlss","streamline","nr","opennr"})
       if(File.Exists(Path.Combine(root,d,dll)))return null;
    return dll;
 }
 bool Compatible(List<string> keys){
    foreach(string k in keys){
       string missing=Missing(k);
       if(missing!=null&&values[k]!="off"&&values[k]!="default"){
          Status("Componente ausente","Falta "+missing+". Desfaça este ajuste.","FF909A");return false;
       }
    }
    string reason=null;
    if(keys.Contains("upscaler_mode")&&values["upscaler_mode"]=="native"&&values["Resolution"]==choices["Resolution"][0]&&values["upscaler"]=="dlss")
       reason="DLAA em 4K indisponível. Escolha DLSS Qualidade.";
    if((keys.Contains("frame_generation")||keys.Contains("upscaler"))&&values["frame_generation"]=="2x"&&(values["upscaler"]=="off"||values["upscaler"]=="default"))
       reason="Ative DLSS, FSR ou XeSS para gerar quadros.";
    if((keys.Contains("frame_warp")||keys.Contains("frame_generator")||keys.Contains("frame_generation"))&&values["frame_warp"]=="on"&&values["frame_generation"]=="2x"&&(values["frame_generator"]=="fsr"||values["frame_generator"]=="xess"))
       reason="Desative Frame Warp para usar geração FSR ou XeSS.";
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
    return Regex.IsMatch(s,@"unavailable|missing|not there|not found|paused|refused|failed|requires|fell back|not supported|inactive|install |disabled|not ready|waiting|waits for|next frame|next start|not active|not installed|not available|could not|unverified|invalid|^enable ",RegexOptions.IgnoreCase);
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
       var lines=File.ReadAllLines(path);if(lines.Length<2||lines[0]!=token)return;
       reportTime=stamp;waiting=false;actual.Clear();
       for(int i=1;i<lines.Length;i++){
          var a=lines[i].Split('\t');if(a.Length>=5)actual[a[0]]=a;
       }
       if(Changes().Count!=0)return;
       bool pendingRestart=false;
       foreach(var row in actual.Values)if(row[3]=="restart"){pendingRestart=true;break;}
       if(pendingRestart)needsRestart=true;
       if(requestedValues.Count==0){if(pendingRestart&&title=="Tudo pronto")Result();return;}
       int bad=0,later=0,queued=0,ok=0;
       foreach(var kv in requestedValues){
          string[] a;
          if(!actual.TryGetValue(kv.Key,out a)||a[1]!=kv.Value||a[3]=="env"||a[3]=="fallback"){bad++;continue;}
          if(a[3]=="restart"){later++;continue;}
          if(a[3]=="pending"){queued++;continue;}
          if(a[2]!=kv.Value||Problem(a[4])){bad++;continue;}
          ok++;
       }
       string summary=ok+" aceitos · "+later+" reinício · "+queued+" em fila · "+bad+" com ressalva";
       if(summary==lastSummary)return;
       lastSummary=summary;Log("Motor "+token+" "+summary);
       unconfirmed=bad+queued>0;
       if(needsRestart||later>0)Status("Reinicie o jogo",summary,"FFD790");
       else if(unconfirmed)Status("Confira o estado de cada opção",summary,"FFD790");
       else Status("Valores recebidos pelo motor",summary,"56EAF6");
    }catch(IOException){}catch(UnauthorizedAccessException){}
 }
 void DrawEngine(Graphics g){
    if(tab==modsTab&&sel>=2){ModDetail(g,names[sel]);return;}
    string k=RealKey(names[sel]),a="Motor",b="Sem leitura desta opção.",color="ADB8D1";
    string[] r;
    if(tab==perfTab||IsLive(k)||k=="Resolution"||k=="gpu"){
       a="Painel";b=k=="Resolution"?"Resolução aplicada na inicialização.":k=="gpu"?"Confira os valores nas opções individuais.":tab==perfTab?"Medições da sessão e controles locais.":"Consulte o cartão de aplicação acima.";
    }else if(actual.TryGetValue(k,out r)){
       a="Motor · "+(r[3]=="fallback"?"Qualidade":r[2]);
       if(r[3]=="env")b="Valor controlado pelo launcher.";
       else if(r[3]=="restart")b="Alteração salva para a próxima inicialização.";
       else if(r[3]=="pending")b="Aguardando o próximo quadro do jogo.";
       else if(r[3]=="fallback")b="O modo nativo foi substituído por Qualidade.";
       else if(r[4]!="")b=r[4];
       else b=tab==6&&sel>=4?"Experimental. Efeito visual não verificado.":"Valor registrado pelo motor.";
       color=r[3]=="running"&&!Problem(b)?"56EAF6":"FFD790";
    }else if(!HasBridge())b="Versão sem comunicação direta. Reinicie para conferir.";
    else if(waiting)b="Consultando o motor…";
    string missing=Missing(k);
    if(missing!=null){a="Componente ausente";b=missing+" · opção indisponível";color="FF909A";}
    if(HasBridge()&&actual.ContainsKey(k)&&(DateTime.UtcNow-reportTime).TotalSeconds>16){a="Leitura antiga";color="FFD790";}
    Box(g,"1C2538",10,655,472,78);
    TextAt(g,a,21,660,14,color,true);
    using(var f=new Font("Segoe UI",12,FontStyle.Regular,GraphicsUnit.Pixel))
    using(var brush=new SolidBrush(C("E1E8FA")))
    using(var fmt=new StringFormat(){Trimming=StringTrimming.EllipsisCharacter})
       g.DrawString(b,f,brush,new RectangleF(21,683,449,46),fmt);
 }

 void Commit(){
    var keys=Changes();if(keys.Count==0)return;
    if(waiting&&requestedValues.Count>0){Feedback("Aguarde a resposta do motor.");return;}
    if(game!=null&&!Compatible(keys))return;
    if(started>=0){Feedback("Cancele o teste antes de aplicar alterações.");return;}
    bool priorityChanged=false;ProcessPriorityClass prior=ProcessPriorityClass.Normal;
    bool restartNow=false,unknown=false,controls=false;
    var before=new Dictionary<string,string>();var after=new Dictionary<string,string>();
    var done=new List<string>();cursor=-1;long offset=-1;
    try{
       if(backupDraft!=null){
          string path=video+".antes-radeon";
          before[path]=File.Exists(path)?File.ReadAllText(path):"";after[path]=backupDraft;
       }
       foreach(string k in keys){
          if(k=="speed"){
             before[speedFile]=File.Exists(speedFile)?File.ReadAllText(speedFile):"";
             after[speedFile]=values[k];continue;
          }
          if(IsMod(k)){
             if(!before.ContainsKey(modList)){before[modList]=modSnapshot;after[modList]=SelectedMods();}
             restartNow=true;continue;
          }
          if(k=="priority"||k=="refresh")continue;
          string path=k=="Resolution"?prefs:k=="counter"||k=="corner"?monitor:IsLive(k)?file:video;
          if(!before.ContainsKey(path))after[path]=before[path]=File.Exists(path)?File.ReadAllText(path):"";
          string b=after[path],v=values[k];
          if(path==monitor){
             string expected=hud+","+corner;
             if(before[path]!=expected&&!(before[path]==""&&expected=="0,0"))throw new IOException("monitor");
             after[path]=Array.IndexOf(choices["counter"],values["counter"])+","+Array.IndexOf(choices["corner"],values["corner"]);
          }else if(path==file){
             if(Value(b,k)!=initial[k])throw new IOException(k);
             after[path]=ReplaceValue(b,k,v);controls=true;
          }else if(path==prefs){
             var m=Regex.Match(b,"\"Resolution\"\\s*:\\s*([012])");
             if(!m.Success||choices[k][int.Parse(m.Groups[1].Value)]!=initial[k])throw new IOException(k);
             after[path]=b.Remove(m.Groups[1].Index,1).Insert(m.Groups[1].Index,Array.IndexOf(choices[k],v).ToString());
             restartNow=true;
          }else{
             if(Ini(b,k)!=initial[k]||Array.IndexOf(choices[k],v)<0)throw new IOException(k);
             after[path]=Regex.Replace(b,@"(?m)^"+Regex.Escape(k)+@" = [^\r\n;]+",k+" = "+v);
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
          SaveFile(p.Key,before[p.Key],p.Value);done.Add(p.Key);
          if(File.ReadAllText(p.Key)!=p.Value)throw new IOException(p.Key);
       }
    }catch(Exception e){
       bool partial=false;
       if(priorityChanged)try{statsProcess.PriorityClass=prior;}catch{partial=true;}
       foreach(string path in done)try{SaveFile(path,after[path],before[path]);}catch{partial=true;}
       Log("Erro ao aplicar: "+e.Message);
       Status(partial?"Aplicação parcial":"Falha ao aplicar","Descarte as edições e confira o perfil salvo.","FF909A");return;
    }
    cheap=values["refresh"]=="Econômico";timer.Interval=cheap?500:220;
    hud=Array.IndexOf(choices["counter"],values["counter"]);corner=Array.IndexOf(choices["corner"],values["corner"]);pinned=hud!=0;
    if(after.ContainsKey(modList))modSnapshot=after[modList];
    backupDraft=null;initial.Clear();foreach(var p in values)initial[p.Key]=p.Value;
    if(restartNow){
       needsRestart=false;
       foreach(var pair in sessionStart)if((restart.Contains(pair.Key)||pair.Key=="Resolution"||pair.Key=="frame_rate")&&values[pair.Key]!=pair.Value)needsRestart=true;
    }
    unconfirmed=unknown;
    Result();
    if(controls&&!needsRestart&&!unconfirmed){
       cursor=offset;deadline=DateTime.UtcNow.AddSeconds(8);
       Status("Controles salvos","Sem confirmação do jogo. Reinicie se necessário.","FFD790");
    }else if(!needsRestart&&!unconfirmed)Status("Aplicado agora",priorityChanged?"O Windows confirmou a prioridade do jogo.":"O painel foi atualizado.","56EAF6");
    if(waiting&&requestedValues.Count==0)waiting=false;
    SendEngine(keys);
    Log("Aplicar: "+string.Join(", ",keys.ToArray())+" / "+title);
 }

 void Edit(int dir){
   string k=names[sel],old;
   if(tab==modsTab&&sel>=2){EditMod(k);return;}
   if(k=="bench"){StartBench(clock.ElapsedMilliseconds);return;}
   if(k=="plan"){try{CyclePlan(dir);}catch{Feedback("Perfil incompatível com esta versão.");}return;}
   if(k=="priority"&&Array.IndexOf(choices[k],values[k])<0){Feedback("Prioridade gerenciada externamente.");return;}
   if(!values.TryGetValue(k,out old))return;
   try{
    if(k=="amdQuality"||k=="nvQuality"||k=="amdFG"||k=="nvFG"){BrandEdit(k,dir);return;}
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
    if(Missing(k)!=null&&next!="off"&&next!="default"){Feedback("Indisponível. Falta "+Missing(k));return;}
    values[k]=next;Pending();
   }catch(Exception e){Log(e.Message);Feedback("Não foi possível salvar. Confira o valor e tente de novo.");}
 }
 protected override bool ProcessCmdKey(ref Message m,Keys k){
   if(!opened)return base.ProcessCmdKey(ref m,k);
   switch(k){
      case Keys.Control|Keys.Enter:Commit();break;
      case Keys.Escape:ReturnGame();break;
      case Keys.Up:MoveSelection(-1);break;case Keys.Down:MoveSelection(1);break;
      case Keys.Tab:case Keys.PageDown:SetTab(tab+1);break;
      case Keys.Shift|Keys.Tab:case Keys.PageUp:SetTab(tab-1);break;
      case Keys.Left:Edit(-1);break;
      case Keys.Right:case Keys.Enter:case Keys.Space:Edit(1);break;
      default:return base.ProcessCmdKey(ref m,k);
   }
   return true;
 }
 protected override void OnMouseWheel(MouseEventArgs e){if(opened)MoveSelection(e.Delta>0?-1:1);}
 protected override void OnMouseDown(MouseEventArgs e){
   if(!opened){SetForegroundWindow(target);return;}
   int x=(int)(e.X/scale),y=(int)(e.Y/scale);
   if(y>=605&&y<646&&e.Button==MouseButtons.Left){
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
 int sel,count,head;
 float scale=1;
 IntPtr target;
 string fps="--",ms="--",message="";
 DateTime resetMsg;
 float[] graph=new float[64];
 static Color C(string hex){return ColorTranslator.FromHtml("#"+hex);}
 static void Log(string line){try{File.AppendAllText(Path.Combine(home,"painel.log"),DateTime.Now.ToString("s")+" "+line+Environment.NewLine);}catch{}}
 protected override bool ShowWithoutActivation{get{return true;}}
 readonly string consoleLabel;
 readonly Bitmap logoRemaster;
 protected override void Dispose(bool disposing){
    if(disposing && logoRemaster!=null)logoRemaster.Dispose();
    base.Dispose(disposing);
 }
 public Painel(Process proc,string bindings,string dir,string settings){
    string logoPath=Path.Combine(dir,"logo.png");
    if(File.Exists(logoPath))using(var art=new Bitmap(logoPath))using(var square=art.Clone(new Rectangle(335,34,866,866),art.PixelFormat))logoRemaster=new Bitmap(square,64,64);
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
    if(!on)Log("Aguardando foco");
    if(on){
      hotF=RegisterHotKey(Handle,41,0x4000,0x73);
      hotI=RegisterHotKey(Handle,42,0x4000,0x2D);
      Log("Atalhos F4="+hotF+" Insert="+hotI+" / foco jogo="+(GetForegroundWindow()==target)+" / painel="+(GetForegroundWindow()==Handle));
    }else{if(hotF)UnregisterHotKey(Handle,41);if(hotI)UnregisterHotKey(Handle,42);}
    registered=on;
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
      if(!active){if(started>=0){started=-1;Status("Teste cancelado","Mantenha o jogo em foco durante os 30 segundos.","FFD790");}opened=false;if(Visible)Hide();return;}
      if(!opened&&!pinned&&started<0){if(Visible)Hide();return;}
      if(pinned&&token=="")SendEngine(null);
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
 void PositionPanel(){
    Rectangle rect;Point pt=Point.Empty;
    if(!GetClientRect(target,out rect)||!ClientToScreen(target,ref pt))return;
    scale=Math.Max(.55f,Math.Min(1.55f,Math.Min((rect.Height-36f)/height,rect.Height/1050f)));
    int margin=(int)(22*scale);
    int w=(int)((opened?width:300)*scale),hh=(int)((opened?height:(hud==2?98:54))*scale);
    var next=new Rectangle(pt.X+(!opened&&(corner==1||corner==2)?rect.Width-w-margin:margin),pt.Y+(!opened&&corner>=2?rect.Height-hh-margin:margin),w,hh);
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
    if(target==IntPtr.Zero||!registered)return;
    opened=true;message="";if(Changes().Count==0)ReadValues();if(!waiting&&(DateTime.UtcNow-sent).TotalSeconds>12)SendEngine(null);PositionPanel();Show();if(!demo){Activate();SetForegroundWindow(Handle);}Poll();Log("Painel aberto");
 }
 void ReturnGame(){
    opened=false;Hide();
    if(target!=IntPtr.Zero){
       SetForegroundWindow(target);
    }
    Log("Painel fechado");
 }
 protected override void WndProc(ref Message m){
    if(m.Msg==0x312){demo=false;Toggle();return;}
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
       !double.TryParse(m.Groups[1].Value,NumberStyles.Float,inv,out factor)||factor<1||factor>4)return "--";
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
    TextAt(g,fps,14,y,23,mint,true);TextAt(g,"FPS BASE",15,y+30,10,sub,true);
    TextAt(g,FgReading(),99,y,23,warm,true);TextAt(g,"FPS COM FG · EST.",100,y+30,10,sub,true);
    TextAt(g,ms+" ms",286,y+6,16,"F2F5FF",true,true);TextAt(g,"POR QUADRO",286,y+30,10,sub,true,true);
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
        Plot(g,478,117);
    for(int i=0;i<perfTab;i++){
      int x=11+67*i;Box(g,i==tab?"27394B":"1A2030",x,132,66,34);
      if(tab==i)Box(g,mint,x,164,66,2);
      TextAt(g,tabs[i],x+4,139,12,i==2?"ACE375":i==3?"FF9292":tab==i?mint:sub,true);
    }
    for(int j=0;j<visibleRows&&j+scroll<items.Length;j++){
       int i=j+scroll,y=top+row*j;bool focus=sel==i;
       Box(g,focus?"293B51":(j%2==0?"191F31":"161B2B"),10,y,width-20,row-1);
       if(focus)Box(g,mint,10,y,3,row-1);
       TextAt(g,items[i],19,y+9,items[i].Length>28?13:15,light,focus);
       if((tab!=perfTab||i<3)&&(tab!=modsTab||i<2)){
       TextAt(g,"−",281,y+6,18,mint,true);TextAt(g,"+",453,y+6,18,mint,true);
       }
       if(tab==perfTab&&i==3)Box(g,"215057",288,y+3,177,33);
       if(tab==modsTab&&i>=2)Box(g,i>=3&&i<6?"215057":values[names[i]]=="off"?"353A4F":"215C50",288,y+3,177,33);
       string value=tab==modsTab?ModText(names[i]):tab==perfTab?ReadPerf(names[i]):Pretty(names[i]);
       string[] engineRow;
       if(actual.TryGetValue(RealKey(names[i]),out engineRow)&&engineRow[3]=="restart")Box(g,"FFD790",474,y+6,4,row-12);
       bool absent=Missing(names[i])!=null;
       if(absent&&values[names[i]]!="off"&&values[names[i]]!="default")value="Indisponível";
       using(var f=new Font("Segoe UI",value.Length>=16?12:14,FontStyle.Bold,GraphicsUnit.Pixel))
       using(var brush=new SolidBrush(C(absent?"FFBC95":mint)))
       using(var format=new StringFormat(){Alignment=StringAlignment.Center,LineAlignment=StringAlignment.Center})
          g.DrawString(value,f,brush,new RectangleF(300,y,151,38),format);
    }
    if(items.Length>8)Box(g,mint,485,top+scroll*320/items.Length,3,Math.Max(5,8*320/items.Length));
    TextAt(g,message.Length==0?Hint(names[sel]):message,16,507,13,sub);
    TextAt(g,(sel+1)+" / "+items.Length,476,507,13,mint,true,true);
    bool dirty=Changes().Count>0;
    Box(g,"1C2538",10,535,472,60);Box(g,accent,10,535,4,60);
    TextAt(g,title,22,542,16,accent,true);TextAt(g,detail,22,568,13,light);
    Box(g,dirty?"303950":"1C2538",10,605,132,41);
    TextAt(g,"Descartar",40,615,15,dirty?light:sub,true);
    Box(g,dirty?mint:"293B51",330,605,152,41);
    TextAt(g,"Aplicar",377,614,16,dirty?"111420":sub,true);
    TextAt(g,"Esc   Fechar",192,616,13,sub,true);
    DrawEngine(g);
 }
 protected override void OnPaint(PaintEventArgs e){PaintPanel(e.Graphics);}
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
 [STAThread] static void Main(string[] args){
   string stage="preparar janela";
   try{
     SetProcessDPIAware();Application.EnableVisualStyles();
     if(args.Length==2&&args[0]=="test"){
       stage="testar inicialização";
       VerifyRuntime();
       var t=new Painel(null,Path.Combine(args[1],"bindings.ini"),args[1],Path.Combine(args[1],"settings.ini"));t.opened=true;t.fps="34";t.ms="29.4";t.sel=4;t.count=64;
       for(int i=0;i<64;i++)t.graph[i]=(float)(34+Math.Sin(i*.5)*5+(i%5));
       const string pair="DLSS 2x configured, recent average 2.0x.";
       if(OutputFps("32",pair,1)!="≈64"||OutputFps("32",pair,4)!="--"||
          OutputFps("32",pair.Replace("2.0x","1.5x"),1)!="≈48"||
          OutputFps("32",pair.Replace("2.0x","1.0x"),1)!="≈32"||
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
             t.Edit(1);t.Discard();if(t.values[t.names[6]]!="off")throw new Exception("Descartar mod");
             t.Edit(1);t.Commit();t.ReadValues();
             if(!t.needsRestart||!File.ReadAllText(t.modList).Contains("Exemplo.asi"))throw new Exception("Salvar mod");
             t.PaintPanel(g);bmp.Save(Path.Combine(home,"mods.png"));
             t.sel=5;t.Edit(1);t.Commit();t.ReadValues();
             if(File.ReadAllText(t.modList)!=""||!File.Exists(mock))throw new Exception("Desativar todos");
             Log("Mods OK: selecionar, descartar, aplicar, desativar.");continue;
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
            int delta=k=="Sensitivity"&&v=="1"?-1:1;t.Edit(delta);t.Commit();t.ReadValues();if(v==t.values[k])throw new Exception("Gravar "+k);
            t.Edit(-delta);t.Commit();t.ReadValues();if(v!=t.values[k])throw new Exception("Restaurar "+k);
          }
        }
        Log("Teste OK: "+all.Count+" ajustes em arquivos isolados");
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
             Application.Run();
          }
       }
     }
   }catch(Exception e){
      Log("Falha ao "+stage+" ("+e.GetType().Name+", "+(e.TargetSite==null?"?":e.TargetSite.Name)+") "+e.Message);
      Environment.ExitCode=1;
   }
 }
}
