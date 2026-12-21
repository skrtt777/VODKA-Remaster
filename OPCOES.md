# Matriz de validação das opções do Dimas Vodka

[Voltar ao roteiro](ROADMAP.md)

**Verificação estática concluída.** O catálogo avançado tem 122 opções e 819 escolhas, contando o valor `default` de cada opção. A conferência compara os textos aceitos pelo motor com `opcoes.json` e o modelo de fábrica `Padrao/settings.ini`. As outras seis entradas do INI controlam janela, limite de FPS, upscaling, escala, geração de quadros e gerador. A resolução é escolhida separadamente na inicialização.

**Validação física pendente nesta matriz.** Nenhuma linha abaixo atesta ganho de desempenho, compatibilidade do driver ou efeito visível no jogo. Para recomendar uma opção, registre o teste com a placa, o perfil e a versão correspondentes.

| Plataforma | Perfil S | Perfil X | F4 e restauração |
|---|---|---|---|
| Radeon RX 7600 | Pendente | Pendente | Pendente |
| GeForce RTX 4090 | Pendente | Pendente | Pendente |

## O que o código indica

Uma alteração via F4 só entra na fila quando o valor salvo coincide com o pedido. Uma variável de ambiente pode prevalecer sobre o INI. Os estados `pending`, `restart`, `env` e `fallback` pedem conferência antes de marcar o resultado. Mesmo `running` pode indicar apenas que a camada encaminhou o valor.

- O grupo **Experimentais** corresponde aos 81 campos `Page::Untested`. Para `desired_fps`, `graphics_quality_preset`, `texture_quality` e `sharpen_intensity`, o próprio código informa que nenhum leitor foi identificado. Use o limite de FPS do menu Geral para testar o limitador.
- O motor também classifica seis recursos fora desse grupo como experimentais nas descrições. São o Frame Warp e cinco efeitos de tela. A renderização neural depende de placa, biblioteca e inicialização compatíveis.
- Os intervalos compactos do INI precisam virar escolhas individuais no painel. O campo de visão (`first_person_fov`) aceita 70 a 120. A gama (`gamma`) aceita 0 a 30 e a resolução dos reflexos de lente (`lens_flares_screen_res_div_exponent`) aceita 0 a 4. O motor não interpreta um texto de intervalo inteiro como um valor.
- A coluna **Fábrica** mostra o que está no modelo do instalador. O valor `default` deixa a decisão com o jogo ou com a camada. Cada sessão pode receber um ajuste diferente por perfil ou limitação de hardware.

## Como testar uma opção na partida

1. Use uma instalação de teste com cópia separada do save. Escolha uma cena repetível, desligue os mods, anote a versão, a placa ativa, o driver, o perfil S ou X e as opções iniciais.
2. Escolha um único ajuste. Respeite a condição da última coluna e use dois valores válidos. Salve, reabra o painel e confirme o valor selecionado antes de jogar.
3. Confira o valor efetivo no motor e o resultado na mesma cena. Quando aplicável, use o F4 para alterar e repetir o teste. Em caso de reinício, confira o estado pendente e abra o jogo novamente antes de julgar o efeito.
4. Restaure o valor anterior, reabra o jogo e confira a reversão. Repita com os demais perfis e placas. Registre **Aprovado**, **Falhou**, **Incompatível** ou **Inconclusivo**, sempre com motivo e evidência. Se algo não pôde ser testado, mantenha **Pendente**.
5. Guarde os arquivos brutos localmente. Compartilhe apenas um resumo revisado, sem saves, caminhos pessoais ou identificadores da máquina.

### Ferramenta offline para desenvolvimento

Use Python 3.10 ou mais recente na pasta do painel. A primeira linha confere o catálogo e o INI. As demais usam os fontes com `remaster.patch` aplicado. Ajuste o caminho conforme a pasta de compilação.

```powershell
python -I -B -X utf8 auditar_opcoes.py --sem-motor
python -I -B -X utf8 auditar_opcoes.py --upstream ..\upstream --conferir-matriz
python -I -B -X utf8 auditar_opcoes.py --upstream ..\upstream --ficha testes-locais.csv
```

A ficha contém 488 linhas, uma para cada opção nas combinações das duas placas e dos dois perfis. A ferramenta preserva fichas já existentes. Sem parâmetros, procura o motor em `upstream` e `..\upstream`. A opção `--atualizar-matriz` recompõe apenas as tabelas geradas abaixo. O resumo, as notas de teste e os resultados físicos ficam fora da área gerada.

**Referências no código do motor**

- `crates/larp-game/src/settings.rs` define `SETTINGS`, os valores oferecidos, o destino e o momento previsto de aplicação.
- `crates/larp-hle/src/settings/panels.rs` acrescenta três controles de interface via `EXTRA`. Os destinos `PanelScale` são diferenciados pela chave.
- `crates/larp-hle/src/settings.rs` une as tabelas em `definitions`, interpreta os valores em `parse` e decide o reinício em `Opt::when`. Os campos `Field` passam pelo bloco de configurações do jogo. A escala de desenho tem caminho próprio em `apply_draw_scale`.
- `crates/larp-hle/src/settings/menu/remaster.rs` recebe os pedidos do F4. O arquivo `change.rs` na mesma pasta escolhe entre a camada, a fila e a próxima abertura. O arquivo `catalog.rs` registra condições de visibilidade do menu nativo.

A auditoria reconhece os formatos de tabela usados nesta versão e verifica trechos de encaminhamento. Mudanças na sintaxe Rust podem exigir revisão do leitor. A ferramenta não executa o motor.

## Aplicação e opções por categoria

<!-- inicio-opcoes-geradas -->

| Aplicação | Quantidade | O que verificar |
|---|---:|---|
| Camada | 23 | O motor encaminha o pedido ao recurso. Confira a disponibilidade e o efeito. |
| Fila do jogo | 75 | Aguarde a aplicação. Se a atualização ao vivo estiver indisponível, reinicie. |
| Reinício | 7 | A definição original exige uma nova abertura. |
| Reinício no Dimas | 17 | O Dimas adia a recriação de recursos e o ajuste de texturas. |

### Imagem

| Ajuste e chave | Valores | Fábrica | Aplicação | Destino Rust | Observação |
|---|---:|---|---|---|---|
| HDR<br>`hdr` | 3 | `default` | Reinício | `Hdr` | Monitor e Windows em HDR |
| Pico de brilho HDR<br>`hdr_peak_brightness` | 21 | `default` | Fila do jogo | `Field` | HDR ativo |
| Nível de preto HDR<br>`hdr_black_level` | 22 | `default` | Fila do jogo | `Field` | HDR ativo |
| Brilho HDR<br>`hdr_brightness` | 22 | `default` | Fila do jogo | `Field` | HDR ativo |
| Branco do HUD<br>`hdr_paper_white` | 11 | `default` | Camada | `HdrPaperWhite` | HDR ativo |
| Profundidade de campo<br>`depth_of_field` | 3 | `default` | Reinício | `ScreenEffect` | Experimental |
| Vinheta<br>`vignette` | 3 | `default` | Reinício | `ScreenEffect` | Experimental |
| Vinheta de mira<br>`aim_vignette` | 3 | `default` | Reinício | `ScreenEffect` | Experimental |
| Bordas escuras<br>`dark_edges` | 3 | `default` | Reinício | `ScreenEffect` | Experimental |
| Ondulação de calor<br>`heat_haze` | 3 | `default` | Reinício | `ScreenEffect` | Experimental |
| Escala interna<br>`scaling_mode` | 12 | `default` | Reinício no Dimas | `Field` | Com o upscaler do jogo |
| Antisserrilhamento TAA<br>`taa` | 4 | `default` | Reinício no Dimas | `Field` | — |
| Desfoque de movimento<br>`motion_blur` | 3 | `default` | Reinício no Dimas | `Field` | — |
| Limite de desfoque<br>`motion_blur_limit` | 7 | `default` | Fila do jogo | `Field` | Desfoque ativo |
| Intensidade do desfoque<br>`motion_blur_scale` | 7 | `default` | Fila do jogo | `Field` | Desfoque ativo |
| Gama<br>`gamma` | 32 | `default` | Fila do jogo | `Field` | SDR • 0–30 |
| Intervalo de sincronização<br>`sync_interval` | 5 | `default` | Reinício no Dimas | `Field` | — |
| Correção da chuva<br>`rain_fix` | 3 | `default` | Camada | `RainFix` | — |

### Tecnologia gráfica

| Ajuste e chave | Valores | Fábrica | Aplicação | Destino Rust | Observação |
|---|---:|---|---|---|---|
| Nitidez<br>`upscaler_sharpening` | 12 | `default` | Camada | `Sharpening` | Com upscaling |
| Filtro de nitidez<br>`upscaler_sharpener` | 4 | `default` | Camada | `Sharpener` | Nitidez ativa • CAS requer DLSS |
| Reconstrução de raios<br>`ray_reconstruction` | 3 | `default` | Camada | `RayReconstruction` | Requer DLL de reconstrução |
| Renderização neural<br>`neural_rendering` | 3 | `default` | Camada | `NeuralRendering` | Experimental • conferir GPU e DLL |
| Escala neural<br>`neural_rendering_scale` | 5 | `default` | Camada | `NeuralRenderingScale` | Renderização neural ativa |
| NVIDIA Reflex<br>`reflex` | 4 | `default` | Camada | `Reflex` | NVIDIA compatível |
| Frame Warp<br>`frame_warp` | 3 | `off` | Camada | `FrameWarp` | Experimental |
| Alcance do Frame Warp<br>`frame_warp_reach` | 7 | `default` | Camada | `FrameWarpReach` | Frame Warp ativo |

### Mundo

| Ajuste e chave | Valores | Fábrica | Aplicação | Destino Rust | Observação |
|---|---:|---|---|---|---|
| Detalhe das texturas<br>`texture_detail` | 5 | `2 levels down` | Reinício no Dimas | `TextureDetail` | — |
| Distância de desenho<br>`draw_scale` | 13 | `default` | Fila do jogo | `DrawScale` | Ajustes individuais têm prioridade |
| Pedestres<br>`crowd_density` | 13 | `default` | Camada | `CrowdDensity` | — |
| Trânsito<br>`traffic_density` | 13 | `default` | Camada | `TrafficDensity` | — |

### Controles e painel

| Ajuste e chave | Valores | Fábrica | Aplicação | Destino Rust | Observação |
|---|---:|---|---|---|---|
| Primeira pessoa<br>`first_person` | 3 | `default` | Camada | `FirstPerson` | — |
| Campo de visão<br>`first_person_fov` | 52 | `default` | Camada | `FirstPersonFov` | Primeira pessoa • 70–120° |
| Escala do monitor nativo<br>`panel_scale` | 6 | `default` | Camada | `PanelScale` | F9 |
| Alertas de desempenho<br>`perf_alerts` | 4 | `default` | Camada | `PerfAlerts` | — |
| Sensibilidade esquerda<br>`left_stick_sensitivity` | 15 | `default` | Camada | `StickSensitivity` | — |
| Curva esquerda<br>`left_stick_curve` | 3 | `default` | Camada | `StickCurve` | — |
| Sensibilidade direita<br>`right_stick_sensitivity` | 15 | `default` | Camada | `StickSensitivity` | — |
| Curva direita<br>`right_stick_curve` | 3 | `default` | Camada | `StickCurve` | — |
| Posição do monitor nativo<br>`panel_position` | 5 | `default` | Camada | `PanelScale` | F9 |
| Escala do menu nativo<br>`menu_scale` | 10 | `default` | Camada | `PanelScale` | F10 |
| Opacidade do menu nativo<br>`overlay_opacity` | 14 | `default` | Camada | `PanelScale` | F9, F10 e avisos |

### Experimentais

| Ajuste e chave | Valores | Fábrica | Aplicação | Destino Rust | Observação |
|---|---:|---|---|---|---|
| Meta de FPS<br>`desired_fps` | 4 | `default` | Fila do jogo | `Field` | **Sem leitor identificado** |
| Sombras direcionais<br>`directional_shadow_quality` | 5 | `default` | Reinício no Dimas | `Field` | — |
| Iluminação global<br>`global_illumination_quality` | 5 | `default` | Reinício no Dimas | `Field` | — |
| Perfil gráfico<br>`graphics_quality_preset` | 5 | `default` | Fila do jogo | `Field` | **Sem leitor identificado** |
| Iluminação<br>`lighting_quality` | 5 | `default` | Fila do jogo | `Field` | — |
| Sombras locais<br>`local_shadow_quality` | 5 | `default` | Reinício no Dimas | `Field` | — |
| Espelhos<br>`mirror_quality` | 5 | `default` | Reinício no Dimas | `Field` | — |
| Partículas<br>`particle_quality` | 5 | `default` | Fila do jogo | `Field` | — |
| Reflexos<br>`reflection_quality` | 5 | `default` | Reinício | `Field` | Histórico de falha ao alterar em jogo |
| Dispersão subsuperficial<br>`subsurface_scatter_quality` | 5 | `default` | Reinício no Dimas | `Field` | — |
| Tesselação<br>`tessellation` | 5 | `default` | Fila do jogo | `Field` | — |
| Texturas<br>`texture_quality` | 5 | `default` | Fila do jogo | `Field` | **Sem leitor identificado** |
| Volumetria<br>`volumetrics_quality` | 5 | `default` | Fila do jogo | `Field` | — |
| Água<br>`water_quality` | 5 | `default` | Fila do jogo | `Field` | — |
| Computação assíncrona<br>`async_compute_enabled` | 3 | `default` | Fila do jogo | `Field` | — |
| Transmissão alfa<br>`alpha_transmission` | 5 | `default` | Fila do jogo | `Field` | — |
| Qualidade BVH<br>`bvh_quality` | 5 | `default` | Fila do jogo | `Field` | — |
| Modelos de dano<br>`damage_models_enabled` | 3 | `default` | Fila do jogo | `Field` | — |
| Decalques<br>`decal_quality` | 5 | `default` | Fila do jogo | `Field` | — |
| Resolução de detalhes<br>`decoration_resolution_shift` | 5 | `default` | Reinício no Dimas | `Field` | — |
| Superfícies profundas<br>`deepsurface_quality` | 5 | `default` | Reinício no Dimas | `Field` | — |
| Sombras em tela<br>`directional_screen_space_shadow_quality` | 5 | `default` | Fila do jogo | `Field` | — |
| Pelagem<br>`fur_display_quality` | 5 | `default` | Fila do jogo | `Field` | — |
| Detalhe da grama<br>`grass_lod` | 8 | `default` | Fila do jogo | `Field` | — |
| Memória de cabelo<br>`hair_gpu_memory_budget` | 5 | `default` | Fila do jogo | `Field` | — |
| Simulação de cabelo<br>`hair_simulation_quality` | 5 | `default` | Fila do jogo | `Field` | — |
| Distância de detalhe<br>`lod_scale` | 8 | `default` | Fila do jogo | `Field` | — |
| Texturas globais<br>`tex_lod_scale_global` | 8 | `default` | Fila do jogo | `Field` | — |
| Materiais altos<br>`tex_lod_scale_mat_high` | 8 | `default` | Fila do jogo | `Field` | — |
| Materiais médios<br>`tex_lod_scale_mat_med` | 8 | `default` | Fila do jogo | `Field` | — |
| Materiais baixos<br>`tex_lod_scale_mat_low` | 8 | `default` | Fila do jogo | `Field` | — |
| Texturas de prédios<br>`tex_lod_scale_buildings` | 8 | `default` | Fila do jogo | `Field` | — |
| Texturas de objetos<br>`tex_lod_scale_objects` | 8 | `default` | Fila do jogo | `Field` | — |
| Texturas HD<br>`tex_lod_scale_hd` | 8 | `default` | Fila do jogo | `Field` | — |
| Texturas HD isoladas<br>`tex_lod_scale_orphan_hd` | 8 | `default` | Fila do jogo | `Field` | — |
| Texturas LOD<br>`tex_lod_scale_lod` | 8 | `default` | Fila do jogo | `Field` | — |
| Texturas SLOD 1<br>`tex_lod_scale_slod1` | 8 | `default` | Fila do jogo | `Field` | — |
| Texturas SLOD 2<br>`tex_lod_scale_slod2` | 8 | `default` | Fila do jogo | `Field` | — |
| Texturas SLOD 3<br>`tex_lod_scale_slod3` | 8 | `default` | Fila do jogo | `Field` | — |
| Texturas SLOD 4<br>`tex_lod_scale_slod4` | 8 | `default` | Fila do jogo | `Field` | — |
| Corte de objetos pequenos<br>`small_cull_threshold` | 6 | `default` | Fila do jogo | `Field` | — |
| Texturas por quadro<br>`max_tex_upgrades_per_frame` | 7 | `default` | Fila do jogo | `Field` | — |
| Streaming de texturas<br>`texture_streaming_quality` | 5 | `default` | Fila do jogo | `Field` | — |
| Resolução dos reflexos de lente<br>`lens_flares_screen_res_div_exponent` | 6 | `default` | Fila do jogo | `Field` | 0–4 |
| Texturas de pedestres<br>`ped_max_texture_quality` | 5 | `default` | Fila do jogo | `Field` | — |
| Acessórios de pedestres<br>`ped_prop_max_texture_quality` | 5 | `default` | Fila do jogo | `Field` | — |
| Mapeamento de relevo<br>`pom_quality` | 5 | `default` | Fila do jogo | `Field` | — |
| RT direcional<br>`rt_directional_shadows` | 5 | `default` | Fila do jogo | `Field` | — |
| RT local<br>`rt_local_shadows` | 5 | `default` | Fila do jogo | `Field` | — |
| RT de luzes distantes<br>`rt_lod_light_shadows` | 3 | `default` | Fila do jogo | `Field` | — |
| RT dinâmico<br>`rt_dynamic_shadows` | 3 | `default` | Fila do jogo | `Field` | — |
| Sombras com transparência<br>`shadow_alpha_shadow_quality` | 5 | `default` | Fila do jogo | `Field` | — |
| Sombras coloridas<br>`shadow_alpha_tinted_shadows` | 3 | `default` | Fila do jogo | `Field` | — |
| Sombras da grama<br>`shadow_grass_shadows` | 5 | `default` | Fila do jogo | `Field` | — |
| Sombras longas<br>`shadow_long_shadows` | 3 | `default` | Fila do jogo | `Field` | — |
| Sombras de partículas<br>`shadow_particle_shadows` | 3 | `default` | Fila do jogo | `Field` | — |
| Sombras suaves<br>`shadow_soft_shadows` | 5 | `default` | Reinício no Dimas | `Field` | — |
| Intensidade de nitidez<br>`sharpen_intensity` | 9 | `default` | Fila do jogo | `Field` | **Sem leitor identificado** |
| Amostras SSRO<br>`ssro_sample_count` | 5 | `default` | Fila do jogo | `Field` | — |
| Filas de transferência<br>`transfer_queues_enabled` | 3 | `default` | Fila do jogo | `Field` | — |
| Árvores<br>`tree_quality` | 5 | `default` | Fila do jogo | `Field` | — |
| Tesselação de árvores<br>`tree_tessellation_enabled` | 3 | `default` | Fila do jogo | `Field` | — |
| Objetos distantes<br>`imposter_quality` | 5 | `default` | Fila do jogo | `Field` | — |
| Detalhe de veículos<br>`vehicle_lod_bias` | 6 | `default` | Fila do jogo | `Field` | — |
| Texturas de veículos<br>`vehicle_max_texture_quality` | 5 | `default` | Fila do jogo | `Field` | — |
| Veículos em HD<br>`vehicle_hd_count` | 8 | `default` | Fila do jogo | `Field` | — |
| Luz volumétrica<br>`volumetrics_lighting_quality` | 5 | `default` | Reinício no Dimas | `Field` | — |
| Resolução de raios volumétricos<br>`volumetrics_raymarch_resolution_unclamped` | 3 | `default` | Reinício no Dimas | `Field` | — |
| Iluminação da água<br>`water_lighting_quality` | 5 | `default` | Reinício no Dimas | `Field` | — |
| Reflexos na água · largura<br>`water_reflection_res_x` | 5 | `default` | Fila do jogo | `Field` | — |
| Reflexos na água · altura<br>`water_reflection_res_y` | 5 | `default` | Fila do jogo | `Field` | — |
| Reflexos SSR na água<br>`water_reflection_ssr` | 3 | `default` | Fila do jogo | `Field` | — |
| Simulação da água<br>`water_simulation_quality` | 5 | `default` | Reinício no Dimas | `Field` | — |
| Simulação de ondas<br>`water_surface_wave_sim_quality` | 5 | `default` | Fila do jogo | `Field` | — |
| Tesselação da água<br>`water_tessellation_quality` | 5 | `default` | Fila do jogo | `Field` | — |
| Texturas de armas<br>`weapon_max_texture_quality` | 5 | `default` | Fila do jogo | `Field` | — |
| Sombras do terreno<br>`world_height_shadow_quality` | 5 | `default` | Fila do jogo | `Field` | — |
| MSAA do mapa<br>`map_msaa` | 3 | `default` | Fila do jogo | `Field` | — |
| Sombreamento variável<br>`vrs_enabled` | 3 | `default` | Fila do jogo | `Field` | — |
| Ciclo de iluminação<br>`timecycle_quality` | 5 | `default` | Fila do jogo | `Field` | — |
| Ajuste de mipmap<br>`manual_mip_bias` | 7 | `default` | Fila do jogo | `Field` | — |

<!-- fim-opcoes-geradas -->
