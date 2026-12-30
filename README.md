# NITO // Polaridad Invertida — 16-Bit Pixel Art RPG Demo (Godot 4)

Demo jugable RPG 2D en **Godot 4** (PC y móvil, bilingüe **ES / EN**) con estética **100% 16-Bit Pixel Art Dark Fantasy**, adaptando fielmente los **Capítulos 1 y 2** de *Nito no Taidana Isekai Shoukougun* — desde la azotea escolar y la traición en el Salón del Trono de Greyburk, pasando por la **Sala de los 3 Cofres** y el **Imitador Nv. 500**, hasta el choque contra **La Armadura Gigante Nv. 400** y la obtención de **`[La Ira de los Santos]`**.

---

## Capturas en Tiempo Real (Godot 4 · OpenGL 3.3)

| Pantalla de Título (16-Bit Pixel Art) | Acto I — Salón del Trono & Ventana de Estado |
| :---: | :---: |
| ![Título](docs/screenshots/title.png) | ![Trono](docs/screenshots/act1_throne.png) |

| Acto II — Sala de los 3 Cofres (Antorcha + Buch CC0) | Combate 1 — Masamune vs Imitador (Nv. 500) |
| :---: | :---: |
| ![Laberinto](docs/screenshots/act2_abyss.png) | ![Imitador](docs/screenshots/act3_battle_mimic.png) |

| Combate 2 — La Armadura Gigante (Nv. 400) | Acto IV — Santuario Blanco & La Ira de los Santos |
| :---: | :---: |
| ![Armadura Gigante](docs/screenshots/act4_battle_armor.png) | ![Santuario](docs/screenshots/act4_sanctuary.png) |

---

## Características Principales
- **100% 16-Bit Pixel Art (`TEXTURE_FILTER_NEAREST`):** Paleta unificada de 32 colores estilo GBA, tilesets CC0 de `16×16` (`TileMapLayer` con colisiones físicas reales y `Y-Sort`), spritesheets animados de 4 direcciones × 4 frames (`AnimatedSprite2D`), retratos GBA `64×64` y fuentes pixel OFL (`Silkscreen` + `Pixelify Sans`).
- **Iluminación 2D Real:** `CanvasModulate` + `PointLight2D` parpadeantes en antorchas, cofres y el Laberinto del Abismo.
- **Sistema Táctico de Polaridad Invertida (2 Jefes):**
  - Canaliza **Sanar (Luz)** para sostenerte y cargar **Polaridad**.
  - Activa **Guardia de Maná / Mejorar Defensa** ante ataques pesados telegrafiados (*Fauces Devoradoras* / *Patada Demoledora*).
  - Desata la icónica esfera 360° **`¡Olas de Erosión!`** con shader `invert_screen`, zoom de cámara e hitstop para **invertir buffs enemigos** (*Caparazón Regenerativo* → *Corrosión*; *Gran Escudo* → *Armadura Rota*).
- **Fidelidad Total a Capítulos 1 y 2:** Incluye todas las ventanas de Estado canónicas (`Nv. 1`, `Síndrome de Obsesión por Otro Mundo`, `Reversión Maliciosa`, `Nv. 150`, `Nv. 212`), elección interactiva de **`Protección Divina de los Dioses`** (`[Camuflaje]`, `[Un Cofre Precioso]`, `[Medicina de Recuperación]`), erosión de las puertas gigantes, `[La Ira de los Santos]` y la escalera de salida.
- **PC + Móvil & Bilingüe ES / EN:** Joystick táctil con `safe_area` (alternable con `[T]` en PC), audio CC0 con crossfade y selector de idioma en tiempo real.

---

## Cómo Ejecutar
1. Instala **Godot 4.3+** (probado en **Godot 4.8 Stable**).
2. Abre `project.godot` desde Godot Engine o ejecuta desde terminal:
   ```bash
   godot --path .
   ```
3. Controles:
   - **PC:** `WASD` / Flechas para mover · `E` / `Espacio` / `Enter` / Clic para interactuar · `T` para alternar HUD táctil.
   - **Móvil:** Joystick táctil izquierdo + botón `ACTUAR`.

---

## Arquitectura del Proyecto
```text
├── autoload/           # GameState, AudioManager (CC0 BGM/SFX), DialogueDB (ES/EN), UITheme (Pixel)
├── data/               # dialogues.json (guion bilingüe Cap. 1 y 2)
├── assets/
│   ├── tilesets/       # 4 atlas 16x16 pixel art (rooftop, throne, abyss, sanctuary)
│   ├── spritesheets/   # 4-dir x 4-frame CC0 ArMM1998 re-paleteados al reparto del manga
│   ├── art/            # Retratos GBA 64x64, sprites 16-bit de jefes y fondos 320x180
│   ├── fonts/          # Silkscreen & Pixelify Sans (OFL 1.1)
│   └── audio/          # BGM (.ogg) y SFX (.wav) CC0
└── scenes/
    ├── zones/          # zone_base + 5 escenas jugables (Azotea, Trono, 3 Cofres, Cámara, Santuario)
    ├── battle/         # Combate dual-boss con Esfera 360° Olas de Erosión
    ├── entities/       # player_2d (antorcha + PointLight2D) y npc_2d
    └── ui/             # title_screen, dialog_box, status_overlay, touch_hud, screen_fx
```

Consulta [SPEC.md](SPEC.md) para los contratos de arquitectura y [CREDITS.md](CREDITS.md) para licencias y atribuciones.
