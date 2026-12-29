-- Version : Spanish ( by Gemini )
-- Last Update : 22/02/2026

if (GetLocale() == "esES" or GetLocale() == "esMX") then
	ECHOPULSE_LOAD = "EchoPulse VERSION cargado. Escribe /pulsehelp para ayuda."

	ECHOPULSE_STATS = "\"MESSAGE\" se envía cada RATE segundos en el canal /CHANNEL."

	ECHOPULSE_MESSAGE = "El mensaje es ahora \"MESSAGE\"."
	ECHOPULSE_RATE = "El mensaje se envía cada RATE segundos."
	ECHOPULSE_CHANNEL = "El mensaje se envía en el canal /CHANNEL."
	ECHOPULSE_CHANNEL_LIST = "Canales activos: CHANNELS"
	ECHOPULSE_CHANNEL_ADD = "Canal /CHANNEL añadido a la lista."
	ECHOPULSE_CHANNEL_REM = "Canal /CHANNEL eliminado de la lista."

	ECHOPULSE_ACTIVE = "EchoPulse está activado."
	ECHOPULSE_INACTIVE = "EchoPulse está desactivado."

	ECHOPULSE_ERR_CHAN = "El canal /CHANNEL no existe."
	ECHOPULSE_ERR_RATE = "No puedes enviar mensajes cada menos de RATE segundos."

	ECHOPULSE_HELP = {
		"===================== Echo Pulse =====================",
		"/pulse [on|off] : Inicia / detiene el envío del mensaje.",
		"/pulsemsg <mensaje> : Define el mensaje a enviar.",
		"/pulsechan <canal> : Añade / quita el canal de la lista.",
		"/pulserate <duración> : Define el periodo (en segundos).",
		"/pulseinfo : Muestra los parámetros.",
		"/pulsehelp : Muestra este mensaje de ayuda.",
		"/pulseconfig : Abre el panel de configuración.",
	}

	ECHOPULSE_CONFIG_TITLE = "Configuración de EchoPulse"
	ECHOPULSE_CONFIG_DESC = "Gestiona múltiples mensajes y canales."
	ECHOPULSE_ADD = "Añadir Entrada"
	ECHOPULSE_DELETE = "Eliminar"
	ECHOPULSE_COL_ACTIVE = "On"
	ECHOPULSE_COL_CHAN = "Canal"
	ECHOPULSE_COL_MSG = "Mensaje"
	ECHOPULSE_COL_RATE = "Freq (s)"

	ECHOPULSE_OPT_COMBAT = "Pausar en Combate"
	ECHOPULSE_OPT_INSTANCE = "Pausar en Instancias"
	ECHOPULSE_TIP_COMBAT = "Detiene automáticamente los envíos mientras estás en combate."
	ECHOPULSE_TIP_INSTANCE = "Detiene automáticamente los envíos mientras estás dentro de una mazmorra, banda o arena."

	ECHOPULSE_OPT_AFK = "Pausar Ausente (AFK)"
	ECHOPULSE_TIP_AFK = "Detiene automáticamente los envíos cuando estás Ausente."

	ECHOPULSE_COL_CITY = "Ciudad"
	ECHOPULSE_TIP_CITY = "Si está marcado, este anuncio solo se enviará si te encuentras en una Ciudad Capital (Santuario/Posada)."

	ECHOPULSE_OPT_RNG = "Humanizar (RNG)"
	ECHOPULSE_TIP_RNG = "Añade una variación aleatoria (en segundos) a cada mensaje para simular a un humano y burlar sistemas anti-spam."
	ECHOPULSE_OPT_VARIANCE = "Varianza (s)"
	ECHOPULSE_TIP_VARIANCE = "Cantidad máxima de segundos (+ o -) que el temporizador podrá variar en cada envío."

	-- Recruitment Tracker Localizations
	ECHOPULSE_TRACKER_TITLE = "Rastreador de Reclutamiento"
	ECHOPULSE_TRACKER_TAB_ACTIVE = "Activos"
	ECHOPULSE_TRACKER_TAB_HISTORY = "Historial Guilds"
	ECHOPULSE_TRACKER_BTN = "Abrir Rastreador"
	ECHOPULSE_TRACKER_KEYWORDS = "Palabras Clave:"
	ECHOPULSE_TRACKER_TIMEOUT = "Exp. (s):"
	ECHOPULSE_TRACKER_CLEAN = "Limpiar"
	ECHOPULSE_TRACKER_CLEAN_HISTORY = "Limpiar Historial"
	ECHOPULSE_TRACKER_FILTER_LABEL = "Filtrar por texto:"
	ECHOPULSE_TRACKER_WARN_EMPTY = "No hay reclutamientos activos..."
	ECHOPULSE_TRACKER_WARN_EMPTY_HIST = "El historial está vacío."
	ECHOPULSE_TRACKER_RECRUITERS_TOOLTIP = "Reclutadores conocidos:\n"

	ECHOPULSE_OPT_MINIMAP = "Icono Minimapa"
	ECHOPULSE_TIP_MINIMAP = "Muestra u oculta el botón circular de EchoPulse en el minimapa."

	ECHOPULSE_TIP_TRACKER_KEYWORDS = "Palabras clave separadas por comas para filtrar anuncios de reclutamiento de hermandad en los chats públicos."
	ECHOPULSE_TIP_TRACKER_TIMEOUT = "Tiempo en segundos para mantener visible un anuncio en la pestaña 'Activos' antes de que expire automáticamente."

	ECHOPULSE_OPT_EXCLUDE_SELF = "Excluir mi Reclutamiento"
	ECHOPULSE_TIP_EXCLUDE_SELF = "Si está marcado, no rastreará tus propios anuncios de reclutamiento enviados por chat público."

	ECHOPULSE_CONFIRM_CLEAN_HIST_TEXT = "¿Qué deseas limpiar del Historial de Guilds?"
	ECHOPULSE_CONFIRM_CLEAN_NON_FAV = "Solo No Favoritos"
	ECHOPULSE_CONFIRM_CLEAN_ALL = "Limpiar Todo"
	ECHOPULSE_CONFIRM_CANCEL = "Cancelar"

	ECHOPULSE_CHANNELS_BTN = "Canales"
	ECHOPULSE_CHANNELS_TITLE = "Gestión de Canales"
	ECHOPULSE_CHANNELS_TAB_GLOBAL = "Globales"
	ECHOPULSE_CHANNELS_TAB_JOINED = "Mis Canales"
	ECHOPULSE_CHANNELS_JOIN = "Entrar"
	ECHOPULSE_CHANNELS_LEAVE = "Salir"
	ECHOPULSE_CHANNELS_NOT_JOINED = "No unido"
	ECHOPULSE_CHANNELS_EMPTY = "No estás unido a ningún canal."
	ECHOPULSE_CHANNELS_LIMIT_MSG = "Límite de 10 canales alcanzado. Abre 'Mis Canales' y sal de alguno para liberar espacio."
	ECHOPULSE_CHANNELS_REFRESH = "Actualizar"

	-- Help updates
	table.insert(ECHOPULSE_HELP, "/pulsetracker : Abre o cierra el rastreador de reclutamiento.")
	table.insert(ECHOPULSE_HELP, "/pulsechannels : Lista canales activos ([GLOBAL]/[ZONA]) y globales sugeridos.")
end
