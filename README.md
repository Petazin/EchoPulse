# EchoPulse (WoW Forever Edition)

EchoPulse is a World of Warcraft addon (actively maintained for **WoW: Forever `16001`**) that sends periodic messages to multiple chat channels and includes a modern recruitment tracker and channel manager.

> **Note:** The previous TBC Classic Anniversary branch is frozen at **`v2.4.0`** (Git branch `anniversary-legacy`).

## Features

* **Modern Standalone Window**: Clean dark flat UI with live status header, `Mensajes`, `Reglas y Rastreador`, and `Canales` tabs.
* **Multi-Channel Picker**: Send the same message to multiple channels at once (`say`, `yell`, `guild`, `party`, `raid`, and joined global/zone channels) without duplicating rows.
* **Channel Manager (`X / 10`)**: View suggested global channels and all currently joined channels with 1-click Join/Leave buttons and automatic `LookingForGroup`/`BuscarGrupo` locale handling.
* **Recruitment Tracker**: Real-time chat scanner with modern UI, ES/EN message language detection, guild history, favorites, smart guild detection, and on-demand `/who` lookup (`Alt + Left Click`).
* **Smart Pauses & Humanization**: Auto-pause in combat, instances, AFK, city-only toggle, and RNG timing variance.

## Commands

* `/pulse [on|off]` : Start / stop sending all enabled messages.
* `/pulseconfig` (`/pulsemenu`) : Open the modern EchoPulse configuration window.
* `/pulsetracker` (`/tracker`) : Open/close the recruitment tracker.
* `/pulsechannels` (`/pulsechans`) : Report joined channels (`[GLOBAL]` / `[ZONE]`) and missing global suggestions.
* `/pulsemsg <message>` : Set the message for the first entry.
* `/pulsehelp` : Display help message.

---

# EchoPulse (Español - Edición WoW Forever)

EchoPulse es un addon para World of Warcraft (mantenido actualmente para **WoW: Forever `16001`**) que permite enviar mensajes periódicos a múltiples canales e incluye un rastreador de reclutamiento y gestor de canales con diseño moderno.

> **Nota:** La versión anterior de TBC Classic Anniversary queda congelada en **`v2.4.0`** (rama Git `anniversary-legacy`).

## Características

* **Ventana Independiente Moderna**: Interfaz oscura plana con cabecera de estado en vivo y 3 pestañas (`Mensajes`, `Reglas y Rastreador`, `Canales`).
* **Selector Multi-Canal**: Elige múltiples canales para un mismo mensaje (canales base + globales/zonales unidos) sin duplicar entradas.
* **Gestión de Canales (`X / 10`)**: Pestañas `Globales` y `Mis Canales` con botones `Entrar` / `Salir` en un clic y manejo automático de `LookingForGroup` / `BuscarGrupo` según el idioma del cliente.
* **Rastreador de Reclutamiento**: Escaneo pasivo con UI moderna, detección real de idioma (`ES`/`EN`), historial de hermandades, favoritos (`Shift + Clic Izq`) y búsqueda `/who` bajo demanda (`Alt + Clic Izq`).
* **Pausas Inteligentes y Humanización (RNG)**: Pausa automática en combate, instancias, AFK, opción solo en ciudad y variación aleatoria.

## Comandos

* `/pulse [on|off]` : Inicia / detiene el envío de todos los mensajes habilitados.
* `/pulseconfig` (`/pulsemenu`) : Abre la ventana moderna de configuración.
* `/pulsetracker` (`/tracker`) : Abre o cierra el rastreador de reclutamiento.
* `/pulsechannels` (`/pulsechans`) : Lista canales activos (`[GLOBAL]` / `[ZONA]`) y sugerencias globales.
* `/pulsemsg <mensaje>` : Establece el mensaje para la primera entrada.
* `/pulsehelp` : Muestra el mensaje de ayuda.
