import { spawn, type ChildProcessWithoutNullStreams } from "node:child_process";
import { createInterface } from "node:readline";
import react from "@vitejs/plugin-react";
import { defineConfig, type Plugin } from "vite";

// Só no desenvolvimento: a mesma Ponte.ps1 do app, para ver a tela no navegador. Não entra no programa.
function ponte(): Plugin {
  return {
    name: "ponte",
    apply: "serve",
    configureServer(server) {
      const base = process.env.DIMAS_BASE;
      if (!base) return;
      let filho: ChildProcessWithoutNullStreams | undefined;
      const espera = new Map<number, (linha: string) => void>();
      let n = 0;
      const abrir = () => {
        if (filho && filho.exitCode === null) return filho;
        filho = spawn("powershell.exe", ["-NoProfile", "-ExecutionPolicy", "Bypass", "-File", `${base}\\Ponte.ps1`], { cwd: base });
        createInterface({ input: filho.stdout }).on("line", (l) => {
          const id = Number(JSON.parse(l).id);
          espera.get(id)?.(l);
          espera.delete(id);
        });
        return filho;
      };
      server.httpServer?.on("close", () => filho?.kill());
      server.middlewares.use("/ponte", (req, res) => {
        let corpo = "";
        req.on("data", (p) => (corpo += p)).on("end", () => {
          const id = ++n;
          espera.set(id, (l) => res.end(l));
          abrir().stdin.write(JSON.stringify({ ...JSON.parse(corpo), id }) + "\n");
        });
      });
    },
  };
}

export default defineConfig({
  plugins: [react(), ponte()],
  clearScreen: false,
  server: { port: 5188, strictPort: true, host: "127.0.0.1" },
  build: { target: "es2022" },
});
