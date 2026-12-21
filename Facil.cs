using System;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Windows.Forms;
using System.Diagnostics;
class Instalador {
 static bool CanOpen(string dir,string current,string minimum){
   try{
     Version installed;
     if(!File.Exists(current)||new FileInfo(current).Length>96||
        !Version.TryParse(File.ReadAllText(current).Trim(),out installed)||installed<new Version(minimum))return false;
     foreach(string relative in new[]{"Painel.exe","Estabilidade.ps1","Diagnostico.ps1","Atualizar.ps1","assinatura.pub","Transacao.ps1",
       @"motores\remaster.exe",@"runtime\dlss\nvngx_dlss.dll",@"AMD\amd_fidelityfx_upscaler_dx12.dll",
       @"AMD\amd_fidelityfx_loader_dx12.dll",@"AMD\amd_fidelityfx_framegeneration_dx12.dll"}){
         if(!File.Exists(Path.Combine(dir,relative)))return false;
     }
     return true;
   }catch(IOException){return false;}
    catch(UnauthorizedAccessException){return false;}
 }
 [STAThread] static int Main(string[] argv){
  Application.EnableVisualStyles();
#if !TESTE
  const string title="Dimas Vodka Beta";
  if(argv.Length==1 && argv[0]=="--fontes"){
   using(var save=new SaveFileDialog{FileName="Dimas-Vodka-fontes.zip",Filter="ZIP|*.zip"}){
    if(save.ShowDialog()!=DialogResult.OK)return 0;
    using(var source=Assembly.GetExecutingAssembly().GetManifestResourceStream("pacote"))
    using(var output=File.Create(save.FileName))source.CopyTo(output);
   }
   return 0;
  }
  string dir=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"VODKA-Remaster-Beta");
  string version=Path.Combine(dir,"versao.txt");
  string menu=Path.Combine(dir,"Menu.ps1");
  if(argv.Length==0 && !File.Exists(Path.Combine(dir,".dimas-transaction.json")) && File.Exists(menu) && CanOpen(dir,version,"0.9.2")){
    var open=new ProcessStartInfo(Path.Combine(Environment.SystemDirectory,@"WindowsPowerShell\v1.0\powershell.exe"),
        "-NoProfile -STA -ExecutionPolicy RemoteSigned -File \""+menu+"\"");
    open.WorkingDirectory=dir;
    open.UseShellExecute=false;
    open.CreateNoWindow=true;
    Process.Start(open);
    return 0;
  }
  if(MessageBox.Show("Instalar ou atualizar o Dimas Vodka Beta?\n\nVocê só precisa ter o jogo neste PC. AMD FSR e NVIDIA DLSS estão no mesmo painel. Feche o jogo antes de continuar.\n\nA beta é de teste. Ela cria o atalho Dimas Vodka Beta e mantém a versão anterior separada.",title,MessageBoxButtons.YesNo,MessageBoxIcon.Question)!=DialogResult.Yes)return 0;
#endif
  string temp=Path.Combine(Path.GetTempPath(),"Remaster-"+Guid.NewGuid().ToString("N"));
  try {
   Directory.CreateDirectory(temp);
   var asm=Assembly.GetExecutingAssembly();
   using(var z=new ZipArchive(asm.GetManifestResourceStream("pacote"),ZipArchiveMode.Read)){
    foreach(var e in z.Entries){
     if(!e.FullName.StartsWith("Arquivos/",StringComparison.Ordinal)&&e.FullName!="Instalar.ps1"&&e.FullName!="manifesto.json")continue;
     string path=Path.GetFullPath(Path.Combine(temp,e.FullName));
     if(!path.StartsWith(temp+Path.DirectorySeparatorChar,StringComparison.OrdinalIgnoreCase))throw new InvalidDataException();
     Directory.CreateDirectory(Path.GetDirectoryName(path));
     e.ExtractToFile(path);
    }
   }
   string script=Path.Combine(temp,"Facil.ps1");
   using(var f=File.Create(script))asm.GetManifestResourceStream("facil").CopyTo(f);
   string args="-NoProfile -STA -ExecutionPolicy RemoteSigned -File \""+script+"\"";
#if TESTE
   args+=" -Teste";
#endif
   var start=new ProcessStartInfo(Path.Combine(Environment.SystemDirectory,@"WindowsPowerShell\v1.0\powershell.exe"),args);
   start.WorkingDirectory=temp;
   start.UseShellExecute=false;
   start.CreateNoWindow=true;
   start.RedirectStandardError=true;
   using(var p=Process.Start(start)){
    string error=p.StandardError.ReadToEnd();
    p.WaitForExit();
    if(p.ExitCode!=0 && error.Length>0)throw new Exception(error);
    return p.ExitCode;
   }
  } catch(Exception e){
#if TESTE
   Console.Error.WriteLine(e.Message);
#else
   MessageBox.Show("Não foi possível concluir. Tire uma foto desta mensagem e peça ajuda.\n\n"+e.Message,title);
#endif
   return 1;
  } finally {
   try{if(Directory.Exists(temp))Directory.Delete(temp,true);}catch(IOException){}catch(UnauthorizedAccessException){}
  }
 }
}
