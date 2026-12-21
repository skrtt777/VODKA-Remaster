# Opções da 0.5.6 • matriz de validação

[Voltar ao roteiro](ROADMAP.md)

As 122 chaves estão no INI padrão. A coluna Reinício reproduz o sinalizador do catálogo. Um traço nas colunas de teste indica ausência de evidência registrada nesta matriz. A presença da chave não garante efeito no jogo.

Para cada opção, comparar o valor padrão e outro valor válido, salvar, conferir o estado do motor e o efeito na cena, testar o F4 e restaurar. Registrar versão, perfil S/X e evidência em um link na célula. Usar aprovado, falhou ou incompatível com o motivo.

## Imagem

| Opção | Chave | Valores | Reinício | RX 7600 | RTX 4090 | F4 |
|---|---|---:|---|---|---|---|
| HDR | `hdr` | 3 | Sim | — | — | — |
| Pico de brilho HDR | `hdr_peak_brightness` | 21 | Não | — | — | — |
| Nível de preto HDR | `hdr_black_level` | 22 | Não | — | — | — |
| Brilho HDR | `hdr_brightness` | 22 | Não | — | — | — |
| Branco do HUD | `hdr_paper_white` | 11 | Não | — | — | — |
| Profundidade de campo | `depth_of_field` | 3 | Sim | — | — | — |
| Vinheta | `vignette` | 3 | Sim | — | — | — |
| Vinheta de mira | `aim_vignette` | 3 | Sim | — | — | — |
| Bordas escuras | `dark_edges` | 3 | Sim | — | — | — |
| Ondulação de calor | `heat_haze` | 3 | Sim | — | — | — |
| Escala interna | `scaling_mode` | 12 | Sim | — | — | — |
| Antisserrilhamento TAA | `taa` | 4 | Sim | — | — | — |
| Desfoque de movimento | `motion_blur` | 3 | Sim | — | — | — |
| Limite de desfoque | `motion_blur_limit` | 7 | Não | — | — | — |
| Intensidade do desfoque | `motion_blur_scale` | 7 | Não | — | — | — |
| Gama | `gamma` | 2 | Não | — | — | — |
| Intervalo de sincronização | `sync_interval` | 5 | Sim | — | — | — |
| Correção da chuva | `rain_fix` | 3 | Não | — | — | — |

## Tecnologia gráfica

| Opção | Chave | Valores | Reinício | RX 7600 | RTX 4090 | F4 |
|---|---|---:|---|---|---|---|
| Nitidez | `upscaler_sharpening` | 12 | Não | — | — | — |
| Filtro de nitidez | `upscaler_sharpener` | 4 | Não | — | — | — |
| Reconstrução de raios | `ray_reconstruction` | 3 | Não | — | — | — |
| Renderização neural | `neural_rendering` | 3 | Não | — | — | — |
| Escala neural | `neural_rendering_scale` | 5 | Não | — | — | — |
| NVIDIA Reflex | `reflex` | 4 | Não | — | — | — |
| Frame Warp | `frame_warp` | 3 | Não | — | — | — |
| Alcance do Frame Warp | `frame_warp_reach` | 7 | Não | — | — | — |

## Mundo

| Opção | Chave | Valores | Reinício | RX 7600 | RTX 4090 | F4 |
|---|---|---:|---|---|---|---|
| Detalhe das texturas | `texture_detail` | 4 | Sim | — | — | — |
| Distância de desenho | `draw_scale` | 12 | Não | — | — | — |
| Pedestres | `crowd_density` | 12 | Não | — | — | — |
| Trânsito | `traffic_density` | 12 | Não | — | — | — |

## Controles e painel

| Opção | Chave | Valores | Reinício | RX 7600 | RTX 4090 | F4 |
|---|---|---:|---|---|---|---|
| Primeira pessoa | `first_person` | 3 | Não | — | — | — |
| Campo de visão | `first_person_fov` | 2 | Não | — | — | — |
| Escala do monitor nativo | `panel_scale` | 6 | Não | — | — | — |
| Alertas de desempenho | `perf_alerts` | 4 | Não | — | — | — |
| Sensibilidade esquerda | `left_stick_sensitivity` | 15 | Não | — | — | — |
| Curva esquerda | `left_stick_curve` | 3 | Não | — | — | — |
| Sensibilidade direita | `right_stick_sensitivity` | 15 | Não | — | — | — |
| Curva direita | `right_stick_curve` | 3 | Não | — | — | — |
| Posição do monitor nativo | `panel_position` | 5 | Não | — | — | — |
| Escala do menu nativo | `menu_scale` | 10 | Não | — | — | — |
| Opacidade do menu nativo | `overlay_opacity` | 14 | Não | — | — | — |

## Experimentais

| Opção | Chave | Valores | Reinício | RX 7600 | RTX 4090 | F4 |
|---|---|---:|---|---|---|---|
| Meta de FPS | `desired_fps` | 4 | Não | — | — | — |
| Sombras direcionais | `directional_shadow_quality` | 5 | Sim | — | — | — |
| Iluminação global | `global_illumination_quality` | 5 | Sim | — | — | — |
| Perfil gráfico | `graphics_quality_preset` | 5 | Não | — | — | — |
| Iluminação | `lighting_quality` | 5 | Não | — | — | — |
| Sombras locais | `local_shadow_quality` | 5 | Sim | — | — | — |
| Espelhos | `mirror_quality` | 5 | Sim | — | — | — |
| Partículas | `particle_quality` | 5 | Não | — | — | — |
| Reflexos | `reflection_quality` | 5 | Sim | — | — | — |
| Dispersão subsuperficial | `subsurface_scatter_quality` | 5 | Sim | — | — | — |
| Tesselação | `tessellation` | 5 | Não | — | — | — |
| Texturas | `texture_quality` | 5 | Não | — | — | — |
| Volumetria | `volumetrics_quality` | 5 | Não | — | — | — |
| Água | `water_quality` | 5 | Não | — | — | — |
| Computação assíncrona | `async_compute_enabled` | 3 | Não | — | — | — |
| Transmissão alfa | `alpha_transmission` | 5 | Não | — | — | — |
| Qualidade BVH | `bvh_quality` | 5 | Não | — | — | — |
| Modelos de dano | `damage_models_enabled` | 3 | Não | — | — | — |
| Decalques | `decal_quality` | 5 | Não | — | — | — |
| Resolução de detalhes | `decoration_resolution_shift` | 5 | Sim | — | — | — |
| Superfícies profundas | `deepsurface_quality` | 5 | Sim | — | — | — |
| Sombras em tela | `directional_screen_space_shadow_quality` | 5 | Não | — | — | — |
| Pelagem | `fur_display_quality` | 5 | Não | — | — | — |
| Detalhe da grama | `grass_lod` | 8 | Não | — | — | — |
| Memória de cabelo | `hair_gpu_memory_budget` | 5 | Não | — | — | — |
| Simulação de cabelo | `hair_simulation_quality` | 5 | Não | — | — | — |
| Distância de detalhe | `lod_scale` | 8 | Não | — | — | — |
| Texturas globais | `tex_lod_scale_global` | 8 | Não | — | — | — |
| Materiais altos | `tex_lod_scale_mat_high` | 8 | Não | — | — | — |
| Materiais médios | `tex_lod_scale_mat_med` | 8 | Não | — | — | — |
| Materiais baixos | `tex_lod_scale_mat_low` | 8 | Não | — | — | — |
| Texturas de prédios | `tex_lod_scale_buildings` | 8 | Não | — | — | — |
| Texturas de objetos | `tex_lod_scale_objects` | 8 | Não | — | — | — |
| Texturas HD | `tex_lod_scale_hd` | 8 | Não | — | — | — |
| Texturas HD isoladas | `tex_lod_scale_orphan_hd` | 8 | Não | — | — | — |
| Texturas LOD | `tex_lod_scale_lod` | 8 | Não | — | — | — |
| Texturas SLOD 1 | `tex_lod_scale_slod1` | 8 | Não | — | — | — |
| Texturas SLOD 2 | `tex_lod_scale_slod2` | 8 | Não | — | — | — |
| Texturas SLOD 3 | `tex_lod_scale_slod3` | 8 | Não | — | — | — |
| Texturas SLOD 4 | `tex_lod_scale_slod4` | 8 | Não | — | — | — |
| Corte de objetos pequenos | `small_cull_threshold` | 6 | Não | — | — | — |
| Texturas por quadro | `max_tex_upgrades_per_frame` | 7 | Não | — | — | — |
| Streaming de texturas | `texture_streaming_quality` | 5 | Não | — | — | — |
| Resolução dos reflexos de lente | `lens_flares_screen_res_div_exponent` | 2 | Não | — | — | — |
| Texturas de pedestres | `ped_max_texture_quality` | 5 | Não | — | — | — |
| Acessórios de pedestres | `ped_prop_max_texture_quality` | 5 | Não | — | — | — |
| Mapeamento de relevo | `pom_quality` | 5 | Não | — | — | — |
| RT direcional | `rt_directional_shadows` | 5 | Não | — | — | — |
| RT local | `rt_local_shadows` | 5 | Não | — | — | — |
| RT de luzes distantes | `rt_lod_light_shadows` | 3 | Não | — | — | — |
| RT dinâmico | `rt_dynamic_shadows` | 3 | Não | — | — | — |
| Sombras com transparência | `shadow_alpha_shadow_quality` | 5 | Não | — | — | — |
| Sombras coloridas | `shadow_alpha_tinted_shadows` | 3 | Não | — | — | — |
| Sombras da grama | `shadow_grass_shadows` | 5 | Não | — | — | — |
| Sombras longas | `shadow_long_shadows` | 3 | Não | — | — | — |
| Sombras de partículas | `shadow_particle_shadows` | 3 | Não | — | — | — |
| Sombras suaves | `shadow_soft_shadows` | 5 | Sim | — | — | — |
| Intensidade de nitidez | `sharpen_intensity` | 9 | Não | — | — | — |
| Amostras SSRO | `ssro_sample_count` | 5 | Não | — | — | — |
| Filas de transferência | `transfer_queues_enabled` | 3 | Não | — | — | — |
| Árvores | `tree_quality` | 5 | Não | — | — | — |
| Tesselação de árvores | `tree_tessellation_enabled` | 3 | Não | — | — | — |
| Objetos distantes | `imposter_quality` | 5 | Não | — | — | — |
| Detalhe de veículos | `vehicle_lod_bias` | 6 | Não | — | — | — |
| Texturas de veículos | `vehicle_max_texture_quality` | 5 | Não | — | — | — |
| Veículos em HD | `vehicle_hd_count` | 8 | Não | — | — | — |
| Luz volumétrica | `volumetrics_lighting_quality` | 5 | Sim | — | — | — |
| Resolução de raios volumétricos | `volumetrics_raymarch_resolution_unclamped` | 3 | Sim | — | — | — |
| Iluminação da água | `water_lighting_quality` | 5 | Sim | — | — | — |
| Reflexos na água · largura | `water_reflection_res_x` | 5 | Não | — | — | — |
| Reflexos na água · altura | `water_reflection_res_y` | 5 | Não | — | — | — |
| Reflexos SSR na água | `water_reflection_ssr` | 3 | Não | — | — | — |
| Simulação da água | `water_simulation_quality` | 5 | Sim | — | — | — |
| Simulação de ondas | `water_surface_wave_sim_quality` | 5 | Não | — | — | — |
| Tesselação da água | `water_tessellation_quality` | 5 | Não | — | — | — |
| Texturas de armas | `weapon_max_texture_quality` | 5 | Não | — | — | — |
| Sombras do terreno | `world_height_shadow_quality` | 5 | Não | — | — | — |
| MSAA do mapa | `map_msaa` | 3 | Não | — | — | — |
| Sombreamento variável | `vrs_enabled` | 3 | Não | — | — | — |
| Ciclo de iluminação | `timecycle_quality` | 5 | Não | — | — | — |
| Ajuste de mipmap | `manual_mip_bias` | 7 | Não | — | — | — |
