# SPEC.md — NITO // Polaridad Invertida (Demo 16-Bit Capítulos 1 y 2)

## 1. Visión y Dirección Artística
- **Motor:** Godot 4 (`gl_compatibility`, viewport `1280×720`, `default_texture_filter=0` / `TEXTURE_FILTER_NEAREST` global).
- **Estética:** **100% 16-Bit Pixel Art Dark Fantasy** con paleta estricta de 32 colores estilo GBA (*Castlevania / Fire Emblem GBA / Omori*), tilesets CC0 de `16×16` escalados `4×` (`64×64` px), sprites animados 4 direcciones × 4 frames (`16×32` escalados `3×`), retratos GBA `64×64` (`2×` = `128×128`), fuentes pixel OFL (`Silkscreen` + `Pixelify Sans`) e iluminación física 2D (`CanvasModulate` + `PointLight2D`).
- **Idiomas:** Bilingüe **ES / EN** en vivo desde `res://data/dialogues.json`.
- **Plataformas:** PC (WASD/Flechas + E/Espacio/Clic) y Móvil (Joystick táctil + botón `ACTUAR` con `DisplayServer.get_display_safe_area()`, activable en PC con `[T]`).

## 2. Flujo Canónico (Capítulos 1 y 2 Completos)
1. **Prólogo (`zone_act0_rooftop.tscn`):** Azotea escolar bajo cielo gris → caminar a la baranda → caída → placa negra *"Ese día, Hidaka Masamune murió."*
2. **Acto I (`zone_act1_throne.tscn`):** Salón del Trono de Greyburk (piso ajedrezado blanco/negro, alfombra real CC0, antorchas y caballeros). Invocación por el 47º Rey **Johannes Greyburk**, Ventana de Estado (`Nv. 1 · Curador · Reencarnado · Vita 60 / Maná 50`), burla de **Saeki Kenta** (`Sabio`), activación del *"Sistema de Seguridad"* por **Princesa Aries** y juramento de venganza de Masamune.
3. **Acto II (`zone_act2_labyrinth.tscn`):** Oscuridad del Laberinto del Abismo con antorcha (`PointLight2D`) → Ventana **`«Estado» Síndrome de Obsesión por Otro Mundo`** → **Sala de los 3 Cofres de Madera**:
   - **Cofre 1:** Vacío.
   - **Cofre 2:** Botella pequeña (**Medicina Secreta del Dios de la Venganza**) + voz del Abismo → mejora de visión nocturna.
   - **Cofre 3:** Emboscada del **Imitador (Mimic Nv. 500)** → mordida en el brazo izquierdo (`Vita 42/60`) → descubrimiento de **`[Malicia del Dios de la Venganza] · Reversión Maliciosa (Avanzada)`** → **`Olas de Erosión (360°)`**.
4. **Acto III — Combate 1 (`battle_scene.tscn`, `&"imitador_lv500"`):** Combate táctico por turnos en la caverna abismal con **Polaridad Curar / Drenar**, **Guardia de Maná**, **Desborde de Rencor** y **Esfera 360° `¡Olas de Erosión!`** (invierte el *Caparazón Regenerativo* en *Corrosión*).
5. **Acto IV — Santuario Blanco y Jefe Final (`zone_act4_epilogue.tscn` + Combate 2 `&"giant_armor_lv400"`):**
   - Modal interactivo de **`Protección Divina de los Dioses`** (`[Camuflaje]`, `[Un Cofre Precioso]`, `[Medicina de Recuperación]`) → salto **`Nv. 1 → Nv. 150`** (`Vita 9000 / Maná 7500`, desbloquea **`Mejorar Defensa`**).
   - **Puertas Gigantes de la Catedral:** Erosionar un agujero circular con `Ola de Erosión` sin tocarlas.
   - **Santuario de Mármol Blanco:** Bastón flotante **`[La Ira de los Santos]`** → el techo se rompe y cae **La Armadura Gigante (Nv. 400)** → **Combate 2** (con `Mejorar Defensa` para resistir su *Patada Demoledora* y `Olas de Erosión 360°` para corroer su *Gran Escudo*).
   - **Epílogo Exacto del Capítulo 2:** **`¡Imitación de la Vida recibida!`** → **`Nivel 212`** (`Vita 12720 / Maná 10600`) → recoger **`Herramienta Mágica: [La Ira de los Santos]`** → acercarse a la **escalera hacia arriba** (*"...Bien. Algún día será útil."*) → Placa final con revancha para ambos jefes.

## 3. Contratos de Autoloads y Señales
- `GameState` (`res://autoload/game_state.gd`): estado global, progresión (`Nv. 1 → 150 → 212`), elección de Protección Divina, Polaridad, modo táctil e idioma. Señales: `zone_changed`, `player_state_changed`, `reversal_awakened`, `fx_requested`, `battle_started(enemy_id)`, `battle_finished(victory, enemy_id)`, `touch_mode_changed`, `language_changed`.
- `AudioManager` (`res://autoload/audio_manager.gd`): crossfade BGM `.ogg` CC0, pool de 8 `AudioStreamPlayer` para SFX `.wav` CC0 y síntesis procedural para Inversión.
- `DialogueDB` (`res://autoload/dialogue_db.gd`): carga bilingüe `res://data/dialogues.json`.
- `UITheme` (`res://autoload/ui_theme.gd`): aplica `Silkscreen-Bold` + `PixelifySans` y paneles pixel-art sin desenfoque.
