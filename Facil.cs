using System;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Windows.Forms;
using System.Diagnostics;
class Instalador {
 [STAThread] static int Main(){
  Application.EnableVisualStyles();
  const string title="Dimas Vodka  |  RX 7600";
#if !TESTE
  if(MessageBox.Show("Instalar ou atualizar o Dimas Vodka para a RX 7600?\n\nVocê só precisa ter o jogo neste PC. O motor Dimas Vodka 0.5.0 já está incluído. Feche o jogo antes de continuar.\n\nO instalador cria o atalho Dimas Vodka - RX 7600. A campanha original fica separada.",title,MessageBoxButtons.YesNo,MessageBoxIcon.Question)!=DialogResult.Yes)return 0;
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
