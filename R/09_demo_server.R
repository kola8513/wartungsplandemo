# =============================================================================
# 09_demo_server.R
# Demo-Schicht fuer server() (von Hand gepflegt). Wird am ENDE von server()
# mit source(..., local = TRUE) geladen und laeuft daher in derselben
# Umgebung wie der restliche Server-Code (rv, session, output, ...). Weil sie
# zuletzt laeuft, ueberschreibt sie gezielt einzelne Ausgaben der echten App
# (z. B. den Abmelden-Link).
# =============================================================================

# Neuer Tag? -> Demo-Daten frisch erzeugen. Demo-Admin sicherstellen.
demo_session_start()

# Automatische Anmeldung als Demo-Admin -- keine Anmeldeseite.
rv$authed        <- TRUE
rv$must_reset    <- FALSE
rv$user          <- DEMO_USER
rv$user_initials <- DEMO_USER
rv$role          <- "admin"

# Statt "Abmelden": Hinweis auf den Demo-Zugang.
output$logout_ui <- renderUI({
  tags$span(style = "color:#fff; font-weight:600;",
            icon("flask"), " Demo-Zugang (Admin)")
})

# Hinweisleiste unter der Kopfzeile.
insertUI(selector = ".wp-top", where = "afterEnd", ui = tags$div(
  style = "margin:0 -15px; background:#fff4e5; color:#7a4100;
           border-bottom:1px solid #f5c27a; padding:8px 16px; font-size:13px;
           display:flex; align-items:center; gap:10px; flex-wrap:wrap;",
  tags$span(style = "font-size:16px;", icon("flask")),
  tags$span(tags$b("Demo"), " · Beispieldaten, täglich neu"),
  actionLink("demo_help", tagList(icon("circle-question"), " Hilfe"),
             style = "color:#7a4100; text-decoration:underline; font-weight:600;")
))

# Kurz und ohne Fachbegriffe: drei Dinge zum Ausprobieren.
demo_welcome <- function() {
  step <- function(ico, what, how)
    tags$div(style = "display:flex; gap:12px; align-items:center; margin:10px 0;",
             tags$span(style = "font-size:22px; width:30px; text-align:center; color:#003B73;",
                       icon(ico)),
             tags$div(tags$b(what), tags$br(), tags$span(style = "color:#555;", how)))
  showModal(modalDialog(
    title = "Willkommen zur Demo",
    tags$p("Wartungspläne für Laborgeräte – digital statt auf Papier."),
    step("square-check", "Aufgabe abhaken", "Gerät anklicken → Haken setzen"),
    step("calendar-days", "Monat ansehen", "Monatsübersicht → PDF laden"),
    step("gear", "Alles verwalten", "Menü „Verwaltung“"),
    tags$p(style = "color:#888; font-size:12px; margin-top:14px;",
           "Fiktive Daten – bitte keine echten Namen eingeben."),
    footer = actionButton("demo_start", "Los geht’s", class = "btn-primary"),
    easyClose = FALSE, size = "s"))
}
demo_welcome()
observeEvent(input$demo_help, demo_welcome())

# Keine Benutzerverwaltung in der Demo: Aufruf der Seite fuehrt zur Startseite.
observeEvent(input$tabs, {
  if (identical(input$tabs, "admin")) updateTabItems(session, "tabs", "hub")
})

# Hilfe-Menue "?": englische Anleitung zusaetzlich zur deutschen
# (zweiter Eintrag nach der Kopfzeile "Wartungsplan · Version ...").
insertUI(selector = ".wp-help .dropdown-menu li:nth-child(2)", where = "afterEnd",
         ui = tags$li(tags$a(href = WP_DOC_PDF_EN, target = "_blank", rel = "noopener",
                             icon("book"), "Guide (English, PDF)")))

# Nach dem Willkommen zur Startseite.
observeEvent(input$demo_start, {
  removeModal()
  # Kein Fenster "Offene Wartungsaufgaben heute" mehr (wie seit 1.11.0 in der
  # echten App; Wunsch 24.11.2026) -- direkt zur Startseite.
  updateTabItems(session, "tabs", "hub")
})
