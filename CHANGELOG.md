# Changelog - EchoPulse

## [29/12/2026] v3.0.0 - Edición WoW Forever y Rediseño Moderno

A partir de esta versión, **WoW Forever (`Interface: 16001`)** pasa a ser la línea principal mantenida de EchoPulse. La versión anterior para TBC Classic Anniversary queda congelada en el tag `v2.4.0` (rama `anniversary-legacy`).

- **Compatibilidad WoW Forever (`16001`):**
  - Añadido `EchoPulse_Forever.toc` (`## Interface: 16001`) y actualizado `EchoPulse.toc` (`## Interface: 16001, 120001`).
  - Protección contra *secret values* (`issecretvalue` / `canaccessvalue`) en `EchoPulseTracker:OnChatEvent`.
  - Protección contra `InChatMessagingLockdown` y `InCombatLockdown` en `EchoPulse_OnUpdate` y `EP_queueFrame`.
  - Fallback seguro `ChatFrameUtil.OpenChat` / `ChatFrame_OpenChat` al susurrar desde el rastreador.
- **Ventana independiente con diseño moderno (`EchoPulseConfigUI.lua`):**
  - Nueva interfaz oscura plana (`EchoPulseMainFrame`, `780x520`) con cabecera de estado en vivo (`ACTIVO` / `DETENIDO`), cierre con `ESC`, persistencia de posición y 3 pestañas: **Mensajes**, **Reglas y Rastreador** y **Canales**.
  - Rediseño completo de la ventana del **Rastreador de Reclutamiento (`EchoPulseTrackerFrame`)** con la misma estética oscura plana y acento dorado.
- **Selector multi-canal por mensaje:**
  - Cada entrada ahora permite elegir múltiples canales (base `say`, `yell`, `guild`, `party`, `raid` + canales numerados unidos) mediante un selector con checkboxes y botones rápidos (`Todos Globales`, `Ninguno`, `Listo`).
  - `EchoPulse_OnUpdate` envía el mismo mensaje a todos los canales seleccionados sin duplicar filas.
- **Gestión de Canales Globales y Límite `X / 10`:**
  - Gestor visual con dos pestañas (**Globales** y **Mis Canales**), contador `X / 10` en tiempo real, clasificación `[GLOBAL]` / `[ZONA]`, y botones directos **Entrar** / **Salir**.
  - Deduplicación automática de `LookingForGroup` / `BuscarGrupo` según el idioma del cliente (`GetLocale()`).
  - Nuevo comando `/pulsechannels` (alias `/pulsechans`).
- **Detección mejorada de idioma y hermandad:**
  - Heurística real de idioma (`ES` / `EN`) basada en el texto del anuncio (en vez del idioma de facción de WoW).
  - Heurística mejorada para detectar hermandades sin `<...>` (ej. `¡BERSERKERS RECLUTA!`), caché automático por reclutador y consulta `/who` bajo demanda con **`Alt + Clic Izquierdo`** en filas activas.

## [06/07/2026] v2.4.0

- Added Recruitment Tracker: Passive real-time chat scanning for recruitment advertisements based on customizable keywords (defaults: `recru, reclu, recrui, recluta`).
- Added Guild History: Persistent database storing detected guilds, their known recruiters (colored by class) and their latest advertisements.
- Added Guild Tracking (Favorites): Shift-click any guild in the history tab to toggle active monitoring. Followed guilds are sorted to the top of the history list, styled with a gold star `*` and yellow text. Active ads matching followed guilds will also be highlighted in gold.
- Added Interactive Tabbed Window: Drag-and-drop frame `EchoPulseTrackerFrame` with two views: "Active Ads" (with configurable timeout, default 2.5 minutes) and "Guild History" (with detailed hover tooltips of known recruiters and ads).
- Interactive Quick Actions: Left-click a listing to whisper the recruiter; right-click to discard active ads or delete guilds from the history list.
- Improved Clear Button: Clicking "Clear" in the history tab now shows a native confirmation popup allowing you to either "Clear Only Non-Favorites" (keeping your followed guilds intact) or "Clear All".
- Added Search Bar: Real-time text filter edit box inside the tracker frame.
- Added Window position and state persistency.
- Added slash command `/pulsetracker` (also `/tracker`).
- Added Minimap Button: Interactive and circular draggable minimap icon to quickly show/hide the tracker (left-click), open options (right-click), or open directly in the History Tab (Shift + left-click). Redesigned textures to prevent transparency issues.
- Added Exclude Self configuration checkbox: Allows you to toggle whether your own recruitment messages are tracked by the scanner.
- Added Resizable Window: Drag the bottom-right corner to freely resize the tracker window. Columns (PJ, Guild, Lang, Message, Time) will dynamically adjust their widths.
- Added 5-Column Grid Layout: Includes detailed Character Name (PJ), Guild, Message Language (ES, EN, etc.), Message Text (wrapped up to 2 lines and truncated to prevent line overlapping), and Timestamp.
- Bugfix: Fixed a global variable scope leak where `guildName` was not declared locally in the active listing code block, causing all incoming advertisements to falsely report the last globally matched guild.
- Integrated all options and tooltips inside Blizzard Options category panel.

## [06/07/2026] v2.3.2

- Bugfix: Se envolvió el despacho de mensajes en `pcall` seguro para evitar el bucle infinito de errores de Lua cuando el cliente excede los límites de velocidad del chat de WoW Classic, reportando el fallo en el chat (`DEFAULT_CHAT_FRAME`) sin romper los temporizadores globales.
- Bugfix: Corregido un fallo en el panel de opciones visuales donde las opciones de canales/mensajes no se mostraban tras el reload debido a un ancho negativo calculado (`-20` al devolver `0` la API de WoW en la carga inicial de `OnShow`), colapsando la lista de mensajes. Se agregó un ancho de fallback seguro.
- Feature: Añadido contador interactivo de caracteres restantes (se torna de color rojo suave cuando quedan 20 o menos caracteres, y rojo brillante en negativo si excede los 255 caracteres permitidos). Se emite un mensaje de advertencia proactiva en el chat de WoW al enviar un mensaje de más de 255 caracteres para alertar de un posible truncamiento por parte del juego. Se corrigió un error de tipo `anchor family connection` en su posicionamiento.

## [02/04/2026] v2.3.1

- Bugfix: Corregido un fallo donde los mensajes destinados a la Hermandad ("g") fallaban silenciosamente debido a una validación estricta de variables `nil` en la API moderna de chat (C_ChatInfo/SendChatMessage).

## [09/03/2026] v2.3.0

- Added Smart Spamming features: Auto-pause in combat, in instances, and while AFK.
- Added intelligent zone restriction: Option to only send messages while in Capital Cities (Sanctuary/Inn).
- Added Anti-Spam (Humanization) feature: Random time variance to message delays to mimic human behavior.

## [24/02/2026] v2.2.0

- Integrated internal message queuing logic.
- Removed dependency on `MessageQueue` addon.
- The addon is now fully independent.

## [24/02/2026] v2.1.1

- Complete rebranding: Addon renamed from AutoFlood to EchoPulse.
- Chat commands changed from `/flood` to `/pulse`.
- Internal code and files renamed to reflect the new identity.

## v2.0.0

- Major redesign: Multi-message support with independent timers.
- New graphical user interface (GUI) in the Interface Options menu.
- Added Full Spanish localization.
- Automatic data migration from previous versions.
- `/pulseconfig` command to open the new settings panel.

## v1.7.0

- Multi-channel support: you can now send messages to multiple channels at once.
- `/floodchan <channel>` now toggles the channel (adds it to the list or removes it).
- `/floodinfo` now displays all active channels.

## v1.6.1

- TOC bump for WoW Midnight 12.0.1 prepatch.

## v1.6.0

- TOC bump for WoW Midnight 12.0.0 prepatch.
- Added TBC classic support.

## v1.5.2

- Updated for WoW retail patch 11.2.

## v1.5.1

- Added add-on category.
- TOC bump for WoW Retail 11.1.0, WoW Classic 4.4.2 and WoW Classic Era 1.15.6.

## v1.5.0

- Updated for WoW Retail patch 10.2.7.
- Updated for WoW Cataclysm Classic patch 4.4.0.
- Updated for WoW Classic patch 1.15.2.

## v1.4.6

- Updated for WoW patch 10.1.7 and WoW Classic patch 1.14.4.

## v1.4.5

- Updated for WoW patch 10.1.

## v1.4.4

- TOC bump for WoW patch 10.0.7.

## v1.4.3

- TOC bump for WoW patch 10.0.5.
- TOC bump for WoW Classic patch 3.4.1.

## v1.4.2

- TOC bump for WoW patch 10.0.2.

## v1.4.1

- TOC bump for WoW patch 10.0.0.

## v1.4.0

- Configuration is now saved character-wide instead of account-wide. #3
- Wait for the current message to be actually sent before sending the next one. #4
- Added support for instance chat (/i).
- Improved channel setting.

## v1.3.3

- Added support for Wrath of the Lich King Classic.
- Updated for WoW Retail patch 9.2.7.

## v1.3.2

- TOC bump for WoW 9.2, WoW BC Classic 2.5.3 and WoW Classic 1.14.2.

## v1.3.1

- TOC bump for WoW 9.1.5.

## v1.3.0

- Created TOCs for WoW Retail, Classic and Burning Crusade Classic.

## v1.2.4

- Updated TOC for WoW patch 9.0.5

## v1.2.3

- Updated TOC for WoW patch 9.0.2

## v1.2.2

- Updated for WoW Shadowlands 9.0.1 prepatch

## v1.2.1

- Rewritten to use MessageQueue

## v1.2.0

- Fixed initialization issue (at last!)

## v1.1

- Fixed minor onEvent function bug

## v1.0

- Initial release
