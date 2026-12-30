#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]
//! Dimas Vodka Online: a janela. Tudo o que mexe com o jogo passa pela Ponte.ps1 da instalação.
use serde_json::{json, Value};
use std::io::{BufRead, BufReader, Write};
use std::os::windows::process::CommandExt;
use std::path::{Path, PathBuf};
use std::process::{Child, ChildStdin, Command, Stdio};
use std::sync::mpsc::{channel, Receiver, RecvTimeoutError};
use std::sync::Mutex;
use std::time::{Duration, Instant};
use tauri::Manager;

const PEDIDOS: [&str; 14] = [
    "hello", "state", "search", "name", "look", "join", "leave", "ready", "create", "configure", "close", "forget", "update", "diagnose",
];
const SEM_JANELA: u32 = 0x0800_0000;

struct Ponte {
    filho: Child,
    entrada: ChildStdin,
    saida: Receiver<String>,
    n: u64,
}

impl Drop for Ponte {
    fn drop(&mut self) {
        let _ = self.filho.kill();
        let _ = self.filho.wait();
    }
}

impl Ponte {
    fn abrir(base: &Path) -> Result<Self, String> {
        let raiz = std::env::var_os("SystemRoot").ok_or("O Windows não informou a própria pasta.")?;
        let mut filho = Command::new(Path::new(&raiz).join(r"System32\WindowsPowerShell\v1.0\powershell.exe"))
            .args(["-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File"])
            .arg(base.join("Ponte.ps1"))
            .current_dir(base)
            .creation_flags(SEM_JANELA)
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .stderr(Stdio::null())
            .spawn()
            .map_err(|e| format!("Não consegui abrir a ponte com o jogo: {e}"))?;
        let entrada = filho.stdin.take().unwrap();
        let leitor = BufReader::new(filho.stdout.take().unwrap());
        let (tx, saida) = channel();
        std::thread::spawn(move || {
            for linha in leitor.lines().map_while(Result::ok) {
                if tx.send(linha).is_err() {
                    break;
                }
            }
        });
        Ok(Self { filho, entrada, saida, n: 0 })
    }

    fn pedir(&mut self, mut pedido: Value, prazo: Duration) -> Result<Result<Value, String>, String> {
        self.n += 1;
        pedido["id"] = json!(self.n);
        writeln!(self.entrada, "{pedido}").map_err(|_| "A ponte com o jogo fechou.".to_string())?;
        let fim = Instant::now() + prazo;
        loop {
            let linha = match self.saida.recv_timeout(fim.saturating_duration_since(Instant::now())) {
                Ok(l) => l,
                Err(RecvTimeoutError::Timeout) => return Err("A ponte com o jogo demorou demais.".into()),
                Err(_) => return Err("A ponte com o jogo fechou.".into()),
            };
            let Ok(mut r) = serde_json::from_str::<Value>(&linha) else { continue };
            if r["id"] != self.n {
                continue;
            }
            return Ok(if r["ok"] == true {
                Ok(r["data"].take())
            } else {
                Err(r["error"].as_str().unwrap_or("Não deu certo.").to_owned())
            });
        }
    }
}

#[derive(Default)]
struct Ligacao(Mutex<Option<Ponte>>);

fn instalacao() -> Result<PathBuf, String> {
    let ao_lado = std::env::current_exe().ok().and_then(|e| e.parent().map(Path::to_path_buf));
    let padrao = std::env::var_os("LOCALAPPDATA").map(|p| Path::new(&p).join("VODKA-Remaster-Beta"));
    [ao_lado, padrao]
        .into_iter()
        .flatten()
        .find(|p| p.join("Ponte.ps1").is_file() && p.join("RP.ps1").is_file())
        .ok_or_else(|| "Não achei o Dimas Vodka neste PC. Instale ou atualize a beta e abra de novo.".into())
}

#[tauri::command(async)]
fn pedir(app: tauri::AppHandle, ligacao: tauri::State<Ligacao>, pedido: Value) -> Result<Value, String> {
    let fazer = pedido["do"].as_str().unwrap_or_default().to_owned();
    if !PEDIDOS.contains(&fazer.as_str()) {
        return Err("Pedido desconhecido.".into());
    }
    let mut vaga = ligacao.0.lock().unwrap_or_else(|e| e.into_inner());
    if vaga.is_none() {
        *vaga = Some(Ponte::abrir(&instalacao()?)?);
    }
    match vaga.as_mut().unwrap().pedir(pedido, Duration::from_secs(40)) {
        Ok(r) => {
            // O painel vai trocar os arquivos, este programa entre eles: sai da frente.
            if fazer == "update" && r.is_ok() && std::env::var_os("DIMAS_ONLINE_TESTE").is_none() {
                app.exit(0);
            }
            r
        }
        Err(e) => {
            // Ponte presa ou fechada: a próxima vez abre outra. O pedido não é repetido sozinho.
            *vaga = None;
            Err(e)
        }
    }
}

fn main() {
    tauri::Builder::default()
        .plugin(tauri_plugin_single_instance::init(|app, _, _| {
            if let Some(j) = app.get_webview_window("main") {
                let _ = j.unminimize();
                let _ = j.set_focus();
            }
        }))
        .manage(Ligacao::default())
        .invoke_handler(tauri::generate_handler![pedir])
        .run(tauri::generate_context!())
        .expect("a janela não abriu");
}
