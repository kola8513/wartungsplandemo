# =============================================================================
# Wartungsplan -- Demo (oeffentlich, ohne Anmeldung)
# Erzeugt von make_demo.R aus ../wartungsplan-test/app.R (v1.13.0) -- nicht von Hand aendern.
# Demo-Code: R/08_demo.R und R/09_demo_server.R.
# =============================================================================

# 1. Load modules
source(file.path("R", "00_config.R"), local = FALSE)
source(file.path("R", "01_date_helpers.R"), local = FALSE)
source(file.path("R", "02_theme.R"), local = FALSE)
source(file.path("R", "03_database.R"), local = FALSE)
source(file.path("R", "04_device_templates.R"), local = FALSE)
source(file.path("R", "05_data_helpers.R"), local = FALSE)
source(file.path("R", "06_pdf_helpers.R"), local = FALSE)
source(file.path("R", "07_table_helpers.R"), local = FALSE)
source(file.path("R", "08_demo.R"), local = FALSE)   # Demo: Datenbank (Demo_DB_*), Beispieldaten

# 2. UI definition


# ----------------------------- DASHBOARD UI -----------------------------------
# Kopf- und Navigationsleiste sind eigene Elemente oben im Body (wie in
# IVDCheckR / LabTools-Portal). Der Dashboard-Header wird nicht mehr gezeigt.
header <- dashboardHeader(disable = TRUE)

sidebar <- dashboardSidebar(
  sidebarMenuOutput("sidebar_menu")
)

body <- dashboardBody(
  useShinyjs(),
  use_theme(apptheme),
  # ---- Kopfleiste + Navigationsleiste (ersetzen die Seitenleiste) ----------
  # Wie in IVDCheckR: oben der Name, darunter eine Leiste mit allen Seiten,
  # die beim Scrollen stehen bleibt. Die alte Seitenleiste bleibt unsichtbar
  # im Hintergrund, weil das Seitenwechseln (updateTabItems) ueber ihr Menue
  # laeuft -- so funktioniert jede bestehende Navigation unveraendert.
  tags$header(
    class = "wp-top",
    tags$div(class = "brand",
             tags$strong("Wartungsplan"),
             tags$span("Zentrallabor \u00b7 Universit\u00e4tsinstitut f\u00fcr Klinische Chemie und Laboratoriumsmedizin")),
    tags$div(
      class = "wp-top-right",
      uiOutput("logout_ui", inline = TRUE),
      # Hilfe-Menue "?" -- auch auf der Anmeldeseite sichtbar
      tags$div(
        class = "dropdown wp-help",
        tags$a(href = "#", class = "dropdown-toggle", `data-toggle` = "dropdown",
               role = "button", `aria-haspopup` = "true", `aria-expanded` = "false",
               title = "Hilfe", `aria-label` = "Hilfe",
               icon("circle-question")),
        tags$ul(
          class = "dropdown-menu dropdown-menu-right",
          tags$li(class = "dropdown-header", paste("Wartungsplan · Version", APP_VERSION,
                                                  if (APP_IS_TEST) "· TESTUMGEBUNG" else "")),
          tags$li(tags$a(href = WP_DOC_PDF, target = "_blank", rel = "noopener",
                         icon("book"), "Dokumentation (PDF)")),
          tags$li(tags$a(href = WP_GITHUB, target = "_blank", rel = "noopener",
                         icon("github"), "GitHub")),
          tags$li(role = "separator", class = "divider"),
          tags$li(tags$a(href = WP_PRIVACY, target = "_blank", rel = "noopener",
                         icon("shield-halved"), "Datenschutz")),
          tags$li(tags$a(href = WP_IMPRINT, target = "_blank", rel = "noopener",
                         icon("scale-balanced"), "Impressum"))
        )
      )
    )
  ),
  # Navigationsleiste erst nach der Anmeldung
  conditionalPanel(
    condition = "output.is_authed", class = "wp-nav-wrap",
    tags$nav(class = "wp-nav", `aria-label` = "Navigation", uiOutput("top_nav"))
  ),
  tags$script(HTML("
    $(document).on('click', '[data-goto]', function (e) {
      e.preventDefault();
      $(this).closest('.dropdown').removeClass('open');
      Shiny.setInputValue('goto', this.dataset.goto, {priority: 'event'});
    });
    $(document).on('click', '.info-edit', function (e) {
      e.preventDefault();
      Shiny.setInputValue('info_edit', this.dataset.id, {priority: 'event'});
    });
    $(document).on('click', '.info-del', function (e) {
      e.preventDefault();
      Shiny.setInputValue('info_delete', this.dataset.id, {priority: 'event'});
    });
  ")),
  tags$style(HTML(paste0("
    .btn.btn-primary { color: #fff !important; }
    .btn.btn-primary{ background:", DARK_BLUE, "; border-color:", DARK_BLUE, "; }
    .btn.btn-primary:hover{ filter:brightness(0.9); }
    .badge{ background:", DARK_BLUE, "; }
    h1,h2,h3,h4{ color:", DARK_BLUE, "; }

    /* Groessen in px statt rem: das Dashboard (Bootstrap 3) setzt die Basis-
       Schriftgroesse der Seite auf 10px, rem-Werte aus dem Portal (Basis 16px)
       wurden dadurch viel zu klein. */
    /* ---- Kopf- und Navigationsleiste statt Seitenleiste (wie IVDCheckR) ---- */
    .main-sidebar { left: -320px !important; }
    .content-wrapper, .right-side, .main-footer { margin-left: 0 !important; }
    .content-wrapper { padding-top: 0 !important; }
    .content { padding-top: 0; }
    /* z-index above the sticky nav (1020), so the open help menu lies on top */
    .wp-top { margin: 0 -15px; position: relative; z-index: 1030; }
    /* date picker calendar above dialogs (modal 1050, backdrop 1040) and the
       sticky nav -- it used to open behind the Nachtrag dialog */
    .datepicker.dropdown-menu { z-index: 1060 !important; }
    .wp-nav-wrap { position: sticky; top: 0; z-index: 1020; margin: 0 -15px 15px; }
    /* sticky only works when no parent box scrolls on its own */
    .wrapper, .content-wrapper { overflow: visible !important; }
    .wp-top { display: flex; align-items: center; justify-content: space-between; gap: 16px; min-height: 64px;
              padding: 0 16px; background: #40668d; }
    .wp-top .brand { color: #ced7e0; font-size: 12.8px; line-height: 1.3; }
    .wp-top .brand strong { display: block; color: #fff; font-size: 20px; font-weight: 660; letter-spacing: -.02em; line-height: 1.25; }
    .wp-top #logout_ui { white-space: nowrap; }
    .wp-top-right { display: flex; align-items: center; gap: 18px; }
    .wp-help > .dropdown-toggle { color: #fff; font-size: 22px; line-height: 1; text-decoration: none; opacity: .9; }
    .wp-help > .dropdown-toggle:hover, .wp-help > .dropdown-toggle:focus { opacity: 1; color: #fff; }
    .wp-help .dropdown-menu { border-radius: 9.6px; border: 1px solid rgba(16,24,40,.09); padding: 6px 0; min-width: 220px;
                              box-shadow: 0 6px 16px -6px rgba(16,24,40,.25); font-size: 14px; }
    .wp-help .dropdown-menu > li > a { padding: 7px 16px; color: #1d2733; }
    .wp-help .dropdown-menu > li > a:hover { background: #f4f6fa; color: #00406b; }
    .wp-help .dropdown-menu i { width: 1.3em; color: #40668d; margin-right: 4px; }
    .wp-help .dropdown-header { font-size: 12px; color: #40444c; }
    .wp-nav { background: #40668d; min-height: 44px;
              border-top: 1px solid rgba(255,255,255,.12); box-shadow: 0 2px 6px rgba(16,24,40,.15); }
    .wp-nav-inner { display: flex; align-items: center; justify-content: space-between; gap: 16px; padding: 0 16px; }
    .wp-nav ul.wp-links { display: flex; flex-wrap: wrap; gap: 4px; list-style: none; margin: 0; padding: 0; }
    .wp-nav a.wp-link { display: inline-flex; align-items: center; gap: 7.2px; white-space: nowrap; font-size: 15px;
                        padding: 11.2px 7.2px 8.8px; color: #ced7e0; border-bottom: 2px solid transparent; text-decoration: none; }
    .wp-nav a.wp-link:hover, .wp-nav a.wp-link:focus, .wp-nav a.wp-link.active { color: #fff; border-bottom-color: #fff; text-decoration: none; }
    .wp-nav a.wp-link.active { font-weight: 600; }
    .wp-nav .dropdown-menu { border-radius: 9.6px; border: 1px solid rgba(16,24,40,.09);
                             box-shadow: 0 6px 16px -6px rgba(16,24,40,.25); padding: 5.6px 0; }
    .wp-nav .dropdown-menu > li > a { padding: 7.2px 16px; color: #1d2733; }
    .wp-nav .dropdown-menu > li > a:hover { background: #f4f6fa; color: #00406b; }
    .wp-nav .dropdown-menu > li > a.active { color: #00406b; font-weight: 600; }
    .wp-nav .dropdown-menu i { width: 1.2em; color: #40668d; margin-right: 4.8px; }
    .wp-nav a.wp-legal { color: #ced7e0; font-size: 14px; text-decoration: none; white-space: nowrap; }
    .wp-nav a.wp-legal:hover { color: #fff; text-decoration: underline; }

    /* ---- Startseite (Geraete-Uebersicht) im Stil des LabTools-Portals ----
       Eine Farbfamilie Blau: #40668d (Primaer), #00406b (dunkel),
       #ced7e0 (hell), #e8ecf1 (Icon-Flaeche), #f4f6fa (Hover). */
    .wp-hub { background: #ced7e0; margin: -15px -15px 0 -15px; padding: 0 0 24px 0; min-height: calc(100vh - 110px); }
    .wp-hub > * { margin-left: 16px; margin-right: 16px; }
    .wp-hub > .shiny-html-output:first-child { margin: 0; }
    .wp-band { display: flex; align-items: center; justify-content: space-between; gap: 16px; flex-wrap: wrap;
               background: linear-gradient(135deg, #40668d, #00406b); color: #ced7e0; padding: 22.4px 25.6px;
               margin: 16px 16px 18px 16px; border-radius: 12px; box-shadow: 0 6px 16px -6px rgba(16,24,40,.3); }
    .wp-band .brand { font-size: 12.8px; line-height: 1.3; }
    .wp-band .brand strong { display: block; color: #fff; font-size: 21.6px; font-weight: 660;
                             letter-spacing: -.02em; line-height: 1.25; }
    .wp-band .hello { text-align: right; font-size: 13.6px; line-height: 1.4; }
    .wp-band .hello strong { color: #fff; font-weight: 600; }
    .wp-card { background: #fff; border: 1px solid rgba(16,24,40,.09); border-radius: 12px; overflow: hidden;
               box-shadow: 0 1px 2px rgba(16,24,40,.04), 0 6px 16px -6px rgba(16,24,40,.1); }
    .wp-card-header { display: flex; align-items: center; justify-content: space-between; gap: 8px;
                      padding: 9.6px 16px; font-weight: 600; letter-spacing: -.005em; color: #1d2733;
                      border-bottom: 1px solid rgba(16,24,40,.09); }
    .wp-card-header .sub { font-weight: 400; font-size: 12.8px; color: #40444c; }
    .wp-kpis { display: grid; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr)); gap: 14px; margin-bottom: 14px; }
    .wp-kpi { display: flex; align-items: center; gap: 14.4px; padding: 14.4px 16px; }
    .wp-kpi.clickable { cursor: pointer; }
    .wp-kpi.clickable:hover { background: #f4f6fa; }
    .wp-kpi .num { font-size: 25.6px; font-weight: 700; color: #00406b; line-height: 1.1; }
    .wp-kpi .lbl { font-weight: 600; color: #1d2733; font-size: 14.4px; }
    .wp-kpi .hint { font-size: 12.8px; color: #40444c; }
    .wp-kpi.alert-blue .ico { background: #40668d; color: #fff; }
    .wp-progress { padding: 12.8px 16px; margin-bottom: 18px; }
    .wp-progress .head { display: flex; justify-content: space-between; font-size: 13.6px; color: #40444c; margin-bottom: 6px; }
    .wp-progress .head strong { color: #1d2733; }
    .wp-progress .track { height: 8px; background: #e8ecf1; border-radius: 99px; overflow: hidden; }
    .wp-progress .fill { height: 100%; background: #40668d; border-radius: 99px; }
    .wp-ap-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(340px, 1fr)); gap: 16px; align-items: start; }
    .wp-hub .ico { display: grid; place-items: center; flex: none; width: 40px; height: 40px; border-radius: 9.6px;
                   background: #e8ecf1; color: #00406b; font-size: 16px; }
    a.wp-tool { display: flex; align-items: center; gap: 14.4px; padding: 12px 16px; color: inherit;
                text-decoration: none; line-height: 1.4; }
    a.wp-tool + a.wp-tool { border-top: 1px solid rgba(16,24,40,.09); }
    a.wp-tool:hover, a.wp-tool:focus { background: #f4f6fa; color: inherit; text-decoration: none; }
    a.wp-tool:focus-visible { outline: 2px solid #40668d; outline-offset: -2px; }
    a.wp-tool > .txt { flex: 1; min-width: 0; }
    a.wp-tool strong { font-weight: 600; color: #1d2733; }
    a.wp-tool .txt > div { font-size: 13.6px; color: #40444c; }
    a.wp-tool > .chev { font-size: 12.8px; color: #ced7e0; }
    a.wp-tool:hover > .chev { color: #40668d; }
    a.wp-tool:hover .ico { background: #40668d; color: #fff; }
    .wp-pill { flex: none; font-size: 12px; font-weight: 600; border-radius: 99px; padding: 2.4px 9.6px; }
    .wp-pill.open { background: #40668d; color: #fff; }
    .wp-pill.done { background: #e8ecf1; color: #00406b; }
    /* Arbeitsplatz-Karten in den Deckelfarben (--ap / --ap-bg je Karte) */
    .wp-ap { border-top: 4px solid var(--ap); }
    .wp-ap .wp-card-header { background: var(--ap-bg); color: var(--ap); font-weight: 700; }
    .wp-ap .wp-card-header .ap-ico { display: inline-grid; place-items: center; width: 28.8px; height: 28.8px;
                                     border-radius: 8px; background: var(--ap); color: #fff; margin-right: 4.8px; }
    .wp-ap a.wp-tool .ico { background: var(--ap-bg); color: var(--ap); }
    .wp-ap a.wp-tool:hover .ico { background: var(--ap); color: #fff; }
    .wp-ap a.wp-tool:hover > .chev { color: var(--ap); }
    .wp-ap a.wp-tool:focus-visible { outline-color: var(--ap); }
    .wp-ap .wp-pill.open { background: var(--ap); color: #fff; }
    .wp-ap .wp-pill.done { background: var(--ap-bg); color: var(--ap); }
    /* Vorankuendigung auf der Startseite */
    .wp-soon { display: inline-flex; align-items: center; gap: 4.8px; margin-top: 4.8px; font-size: 12.5px;
               font-weight: 600; color: #7a5d00; background: #fff4c2; border-left: 3px solid #f0b400;
               border-radius: 5.6px; padding: 1.6px 8px; }
    /* Tagesliste: vorzeitig erledigt / demnaechst faellig */
    .early-badge { margin-left: 8px; font-size: 11px; font-weight: 700; color: #1b5e20; background: #dff3e3;
                   padding: 1px 8px; border-radius: 999px; }
    .soon-badge { margin-left: 8px; font-size: 11px; font-weight: 600; color: #7a5d00; background: #fff4c2;
                  padding: 1px 8px; border-radius: 999px; }
    details.soon-section { margin-top: 14px; padding: 8px 12px; border: 1px dashed #f0b400; border-radius: 8px; background: #fffdf3; }
    details.soon-section > summary { cursor: pointer; font-weight: 700; color: #7a5d00; }
    .soon-controls { display: flex; gap: 10px; align-items: center; flex-wrap: wrap; }
    .soon-controls .task-remark { flex: 1 1 260px; }
    /* Monatsuebersicht: Legende der Faelligkeits-Farben */
    .due-legend { display: flex; flex-wrap: wrap; align-items: center; gap: 4px 6px; font-size: 12px; color: #455a64; margin: 0 0 8px; }
    .due-legend .sw { display: inline-block; width: 14px; height: 14px; border-radius: 3px; border: 1px solid rgba(16,24,40,.15); margin-left: 10px; }
    .due-legend .sw:first-child { margin-left: 0; }
    /* Farben der Kaestchen kommen aus due_legend_ui() (= Tabellenfarben) */
    .wp-footer { display: flex; gap: 14px; flex-wrap: wrap; align-items: center; justify-content: center;
                 padding: 12px 16px; font-size: 12px; color: #40444c; border-top: 1px solid rgba(16,24,40,.09);
                 background: #f4f6fa; }
    .wp-footer a { color: #40668d; font-weight: 600; text-decoration: none; }
    .wp-footer a:hover { text-decoration: underline; }

    /* Monatsuebersicht: Tageszahl mit Wochentag darunter (wie im PDF) */
    #tableRH .handsontable thead th { height: 38px; line-height: 1.15; vertical-align: middle; }
    #tableRH .handsontable thead th .colHeader { white-space: normal; }

    /* yellow highlight for header rows in the handsontable */
    .header-yellow {
      background-color: #fff7b2 !important;
      font-weight: 600;
    }

    .handsontable td.htYellowHeader {
      background-color: #fff7b2 !important;
      font-weight: 700 !important;
    }

    /* Split screen layout */
    .split-container {
      display: flex;
      gap: 20px;
      height: calc(100vh - 200px);
      margin-top: 20px;
    }

    .left-panel {
      flex: 0 0 550px;
      background: white;
      border-radius: 8px;
      box-shadow: 0 2px 8px rgba(0,0,0,0.1);
      padding: 20px;
      overflow-y: auto;
      border: 2px solid #3c8dbc;
    }

    .right-panel {
      flex: 1;
      background: white;
      border-radius: 8px;
      box-shadow: 0 2px 8px rgba(0,0,0,0.1);
      padding: 20px;
      overflow: auto;
      border: 2px solid #00a65a;
    }

    /* Task list styling */
    .task-header {
      background: linear-gradient(135deg, #FFC000 0%, #FFD700 100%);
      padding: 12px;
      margin: -5px 0 10px 0;
      border-radius: 5px;
      font-weight: 700;
      font-size: 14px;
      color: #333;
      box-shadow: 0 2px 4px rgba(0,0,0,0.1);
      border-left: 4px solid #FF8C00;
    }

    .task-header.device-header {
      background: linear-gradient(135deg, #003B73 0%, #136377 100%);
      color: white;
      border-left: 4px solid #003B73;
    }

    .task-header.device-header {
      background: linear-gradient(135deg, #003B73 0%, #136377 100%);
      color: white;
      border-left: 4px solid #003B73;
    }

    /* Click-to-expand section (currently used for the Cobas 8100 devices Bei Bedarf tasks): the header becomes a summary the user clicks to
       reveal the tasks underneath instead of them always taking up space. */
    .task-collapse { margin-bottom: 4px; }
    .task-collapse > summary {
      cursor: pointer;
      list-style: none;
      position: relative;
    }
    .task-collapse > summary::-webkit-details-marker { display: none; }
    .task-collapse > summary .task-header::after {
      content: \"▸\";
      float: right;
      font-size: 16px;
      transition: transform 0.15s ease;
    }
    .task-collapse[open] > summary .task-header::after { transform: rotate(90deg); }
    .task-collapse > summary .task-header {
      display: flex;
      align-items: center;
      justify-content: space-between;
    }

    .task-item {
      background: #f9f9f9;
      border-left: 3px solid #3c8dbc;
      margin-bottom: 12px;
      padding: 15px;
      border-radius: 5px;
      transition: all 0.3s ease;
    }

    .task-item:hover {
      background: #f0f8ff;
      box-shadow: 0 2px 6px rgba(60, 141, 188, 0.2);
      transform: translateX(3px);
    }

    .task-item.completed {
      border-left-color: #00a65a;
      background: #f0fff4;
    }

    .task-item.nicht-erledigt {
      border-left-color: #d32f2f !important;
      background: #fdecea;
    }
    .task-item.nicht-erledigt .task-name {
      color: #a02218;
    }

    .task-name {
      font-weight: 600;
      color: #333;
      margin-bottom: 10px;
      font-size: 13px;
    }

    .task-controls {
      display: flex;
      gap: 10px;
      align-items: center;
      flex-wrap: nowrap;
    }

    /* Ablauf je Aufgabe (Rueckmeldung aus dem Labor: der Ablauf war fuer
       die Nutzer nicht klar). Drei Zustaende, vom Server beim Aufbau und
       per JS sofort beim Klicken gesetzt:
         state-open    : nur 'Erledigt' oder 'Nicht erledigt' waehlen
         state-done    : erledigt -> optionales Kommentarfeld zur Erledigung
         state-notdone : nicht erledigt -> Grund (Pflicht) + Bemerkung      */
    .task-controls.state-open .task-select,
    .task-controls.state-open .task-remark { display: none; }
    .task-controls.state-done .task-select { display: none; }
    /* Grund noch nicht gewaehlt -> Auswahlfeld rot hervorheben */
    .task-controls.state-notdone .task-select.needs-reason select.form-control {
      border: 2px solid #d9534f;
      background-color: #fff5f5;
      box-shadow: 0 0 0 3px rgba(217, 83, 79, 0.15);
    }

    /* Compact dropdown so it doesn't dominate the row or visually
       clash with the rows below when the menu pops open. */
    .task-checkbox { flex: 0 0 auto; padding-left: 12px; padding-right: 8px; }
    .task-checkbox .form-group { margin-bottom: 0; }
    .task-nicht    { flex: 0 0 auto; }
    .task-select   { flex: 0 1 220px; min-width: 140px; }
    .task-select .form-group { margin-bottom: 0; }
    .task-remark   { flex: 1 1 110px; min-width: 0; display: flex; gap: 4px; align-items: center; }
    .task-remark .form-group { margin-bottom: 0; flex: 1; min-width: 0; }
    .task-remark input[type=text] {
      font-size: 13px;
      padding: 6px 10px;
      height: 36px;
    }
    .btn.btn-nicht-erledigt {
      background: #fff;
      color: #d9534f;
      border: 1px solid #d9534f;
      font-weight: 600;
      height: 36px;
      padding: 4px 8px;
      font-size: 12px;
      white-space: nowrap;
    }
    .btn.btn-nicht-erledigt:hover {
      background: #d9534f;
      color: #fff;
    }
    /* Active state: this task is currently marked NE. The button stays
       filled red so the open item is impossible to miss, and keeps that
       look until somebody sets the task to erledigt. */
    .btn.btn-nicht-erledigt.is-ne,
    .btn.btn-nicht-erledigt.is-ne:hover,
    .btn.btn-nicht-erledigt.is-ne:focus {
      background: #d32f2f;
      color: #fff;
      border-color: #b71c1c;
      box-shadow: 0 0 0 3px rgba(211, 47, 47, 0.22);
    }
    .btn.btn-save-remark {
      background: #28a745;
      color: #fff;
      border: 1px solid #218838;
      font-weight: 600;
      height: 36px;
      padding: 4px 8px;
      font-size: 12px;
      white-space: nowrap;
      flex: 0 0 auto;
    }
    .btn.btn-save-remark:hover { background: #218838; color: #fff; }

    /* Native <select> (selectize = FALSE) — opens the OS picker on
       tablets, so the menu can never overlap rows below. */
    .task-select select.form-control {
      height: 36px;
      padding: 4px 28px 4px 10px;
      font-size: 13px;
      line-height: 1.2;
      background-color: #fff;
      border: 1px solid #ccd5e0;
      border-radius: 4px;
      cursor: pointer;
      appearance: none;
      -webkit-appearance: none;
      background-image: url(\"data:image/svg+xml;utf8,<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 16 16'><path fill='%23555' d='M4 6l4 5 4-5z'/></svg>\");
      background-repeat: no-repeat;
      background-position: right 8px center;
      background-size: 14px;
    }
    .task-select select.form-control:focus {
      border-color: #3c8dbc;
      outline: 0;
      box-shadow: 0 0 0 2px rgba(60,141,188,0.2);
    }

    /* When the user picks 'Nicht erledigt', highlight the remark box
       to make it obvious where the reason should be typed. */
    .task-remark.needs-remark input[type=text] {
      border: 2px solid #d9534f !important;
      background: #fff5f5;
      box-shadow: 0 0 0 3px rgba(217, 83, 79, 0.15);
    }
    .task-remark.needs-remark::before {
      content: \"Grund:\";
      font-size: 11px;
      color: #d9534f;
      font-weight: 600;
      margin-right: 4px;
      white-space: nowrap;
      flex: 0 0 auto;
    }
    .recent-remarks-alert {
      background: #fff3cd;
      border-left: 4px solid #f0ad4e;
      padding: 10px 14px;
      margin: 8px 0 14px 0;
      border-radius: 4px;
      font-size: 13px;
      color: #6b4f00;
    }
    .recent-remarks-alert h4 {
      margin: 0 0 6px 0;
      font-size: 13px;
      font-weight: 700;
      color: #8a6d00;
    }
    .recent-remarks-alert ul { margin: 0; padding-left: 20px; }
    .recent-remarks-alert li { margin-bottom: 2px; }

    .task-item input[type=checkbox] {
      width: 14px;
      height: 14px;
      cursor: pointer;
    }

    .task-item .checkbox {
      margin-top: 0;
      margin-bottom: 0;
      min-height: 0;
    }

    .task-item .checkbox label {
      font-size: 11px;
      font-weight: 500;
      color: #00a65a;
      padding-left: 4px;
      min-height: 0;
    }

    /* Date header styling */
    .date-header {
      background: linear-gradient(135deg, #3c8dbc 0%, #5dade2 100%);
      color: white;
      padding: 15px;
      border-radius: 8px;
      text-align: center;
      margin-bottom: 20px;
      box-shadow: 0 3px 6px rgba(0,0,0,0.15);
      font-size: 16px;
      font-weight: 700;
    }

    .visualization-header {
      background: linear-gradient(135deg, #00a65a 0%, #00c16e 100%);
      color: white;
      padding: 15px;
      border-radius: 8px;
      text-align: center;
      margin-bottom: 20px;
      box-shadow: 0 3px 6px rgba(0,0,0,0.15);
      font-size: 16px;
      font-weight: 700;
      position: relative;
    }

    /* Open-remarks dropdown anchored top-right of Monatsübersicht header */
    .open-remarks-wrap {
      position: absolute;
      top: 8px;
      right: 10px;
      z-index: 10;
    }
    .open-remarks-btn {
      background: rgba(255,255,255,0.18);
      color: #fff;
      border: 1px solid rgba(255,255,255,0.45);
      border-radius: 6px;
      padding: 5px 12px;
      font-size: 12px;
      font-weight: 600;
      cursor: pointer;
      display: inline-flex;
      align-items: center;
      gap: 6px;
      transition: background 0.2s ease;
    }
    .open-remarks-btn:hover { background: rgba(255,255,255,0.32); }
    .open-remarks-btn .badge-count {
      background: #d9534f;
      color: #fff;
      border-radius: 10px;
      padding: 1px 8px;
      font-size: 11px;
      font-weight: 700;
    }
    .open-remarks-panel {
      display: none;
      position: absolute;
      top: 38px;
      right: 0;
      width: 380px;
      max-height: 60vh;
      overflow-y: auto;
      background: #fff;
      color: #333;
      border: 1px solid #ccd5e0;
      border-radius: 8px;
      box-shadow: 0 8px 24px rgba(0,0,0,0.18);
      padding: 0;
      text-align: left;
      font-weight: 400;
      font-size: 12px;
    }
    .open-remarks-wrap.open .open-remarks-panel { display: block; }
    .open-remarks-section { border-bottom: 1px solid #eef1f5; }
    .open-remarks-section:last-child { border-bottom: none; }
    .open-remarks-section > .sec-head {
      padding: 8px 12px;
      font-weight: 700;
      font-size: 12px;
      color: #003B73;
      background: #f5f8fb;
      display: flex;
      justify-content: space-between;
      align-items: center;
      cursor: pointer;
      user-select: none;
    }
    .open-remarks-section > .sec-head .sec-count {
      background: #d9534f; color: #fff; border-radius: 10px;
      padding: 1px 7px; font-size: 11px;
    }
    .open-remarks-section > .sec-head .sec-count.zero {
      background: #b5bdc7;
    }
    .open-remarks-section .sec-body { padding: 6px 12px 10px 12px; }
    .open-remarks-section.collapsed .sec-body { display: none; }
    .open-remarks-section ul { margin: 0; padding-left: 18px; }
    .open-remarks-section li { margin-bottom: 3px; line-height: 1.35; }
    .open-remarks-empty { color: #888; font-style: italic; font-size: 11px; }

    .table-container {
      overflow: hidden;              /* Handsontable scrollt selbst -> Kopfzeile bleibt fixiert */
      border: 1px solid #ddd;
      border-radius: 5px;
    }

    /* Fixierte Aufgabenspalte und Tages-Kopfzeile optisch vom Rest abheben,
       damit erkennbar ist, dass sie beim Scrollen stehen bleiben.
       WICHTIG: hier KEIN background setzen. Die Aufgabenspalte wird von
       Handsontable in den Klon .ht_clone_left gespiegelt; eine Hintergrund-
       regel mit !important wuerde die Rubrikfarbe ueberschreiben, die der
       Zell-Renderer inline setzt (Rubriken erschienen sonst weiss). */
    .table-container .ht_clone_left td,
    .table-container .ht_clone_top_left_corner td {
      border-right: 2px solid #b0bec5 !important;
    }
    .table-container .ht_clone_top th {
      border-bottom: 2px solid #b0bec5 !important;
    }

    .quick-actions {
      display: flex;
      gap: 10px;
      margin-bottom: 15px;
      flex-wrap: wrap;
    }

    .quick-actions button {
      flex: 1;
      min-width: 150px;
    }

    .stats-bar {
      display: flex;
      gap: 15px;
      margin-bottom: 20px;
      flex-wrap: wrap;
    }

    .stat-box {
      flex: 1;
      background: linear-gradient(135deg, #f5f5f5 0%, #e8e8e8 100%);
      padding: 15px;
      border-radius: 8px;
      text-align: center;
      min-width: 100px;
      border: 2px solid #ddd;
    }

    .stat-number {
      font-size: 28px;
      font-weight: 700;
      color: #3c8dbc;
      display: block;
    }

    .stat-label {
      font-size: 11px;
      color: #666;
      text-transform: uppercase;
      font-weight: 600;
      margin-top: 5px;
    }

    /* Device Info Area Styling */
    .device-info-container {
      background: white;
      border-radius: 12px;
      box-shadow: 0 4px 12px rgba(0,0,0,0.08);
      padding: 25px;
      margin-bottom: 25px;
      border: 1px solid #e0e0e0;
    }

    .device-info-header {
      background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
      color: white;
      padding: 15px 20px;
      border-radius: 8px;
      margin: -25px -25px 20px -25px;
      display: flex;
      justify-content: space-between;
      align-items: center;
      box-shadow: 0 2px 8px rgba(102, 126, 234, 0.3);
    }

    .device-info-title {
      font-size: 18px;
      font-weight: 700;
      margin: 0;
    }

    .device-info-badge {
      background: rgba(255,255,255,0.2);
      padding: 5px 12px;
      border-radius: 20px;
      font-size: 11px;
      font-weight: 600;
      text-transform: uppercase;
    }

    .serial-section {
      background: #f8f9fa;
      border-radius: 8px;
      padding: 20px;
      margin-bottom: 20px;
      border: 1px solid #dee2e6;
    }

    .serial-section-title {
      color: #495057;
      font-size: 15px;
      font-weight: 700;
      margin-bottom: 15px;
      display: flex;
      align-items: center;
      gap: 8px;
    }

    .serial-grid {
      display: grid;
      grid-template-columns: repeat(auto-fit, minmax(250px, 1fr));
      gap: 15px;
    }

    .serial-input-wrapper {
      background: white;
      padding: 12px;
      border-radius: 6px;
      border: 1px solid #ced4da;
      transition: all 0.3s ease;
    }

    .serial-input-wrapper:hover {
      border-color: #667eea;
      box-shadow: 0 2px 8px rgba(102, 126, 234, 0.15);
    }

    .serial-input-wrapper label {
      color: #495057;
      font-weight: 600;
      font-size: 12px;
      margin-bottom: 5px;
    }

    .serial-input-wrapper input {
      border: 1px solid #e0e0e0;
      border-radius: 4px;
      font-family: 'Courier New', monospace;
      font-weight: 600;
      letter-spacing: 1px;
    }

    .info-section {
      background: #fff;
      border-radius: 8px;
      padding: 15px;
      margin-bottom: 15px;
    }

    .info-section label {
      color: #495057;
      font-weight: 600;
      font-size: 13px;
    }

    .device-image-preview {
      background: #f8f9fa;
      border-radius: 8px;
      padding: 15px;
      text-align: center;
      margin-bottom: 15px;
      border: 2px dashed #dee2e6;
    }

    .device-image-preview img {
      max-height: 120px;
      border-radius: 6px;
      box-shadow: 0 2px 8px rgba(0,0,0,0.1);
    }

    .action-buttons {
      display: flex;
      gap: 10px;
      flex-wrap: wrap;
      margin-top: 20px;
    }

    .action-buttons button {
      flex: 1;
      min-width: 150px;
      font-weight: 600;
      padding: 10px 20px;
      border-radius: 6px;
      transition: all 0.3s ease;
    }

    .action-buttons .btn-primary {
      background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
      border: none;
    }

    .action-buttons .btn-primary:hover {
      transform: translateY(-2px);
      box-shadow: 0 4px 12px rgba(102, 126, 234, 0.4);
    }

    .action-buttons .btn-info {
      background: linear-gradient(135deg, #3c8dbc 0%, #5dade2 100%);
      border: none;
      color: white;
    }

    .action-buttons .btn-info:hover {
      transform: translateY(-2px);
      box-shadow: 0 4px 12px rgba(60, 141, 188, 0.4);
    }

    .update-timestamp {
      color: #6c757d;
      font-size: 11px;
      font-style: italic;
      margin-top: 15px;
      padding-top: 15px;
      border-top: 1px solid #e0e0e0;
      text-align: right;
    }

    /* Scrollbar styling */
    .left-panel::-webkit-scrollbar,
    .right-panel::-webkit-scrollbar,
    .table-container::-webkit-scrollbar {
      width: 8px;
    }

    .left-panel::-webkit-scrollbar-track,
    .right-panel::-webkit-scrollbar-track,
    .table-container::-webkit-scrollbar-track {
      background: #f1f1f1;
      border-radius: 10px;
    }

    .left-panel::-webkit-scrollbar-thumb,
    .right-panel::-webkit-scrollbar-thumb,
    .table-container::-webkit-scrollbar-thumb {
      background: #888;
      border-radius: 10px;
    }

    .left-panel::-webkit-scrollbar-thumb:hover,
    .right-panel::-webkit-scrollbar-thumb:hover,
    .table-container::-webkit-scrollbar-thumb:hover {
      background: #555;
    }

    @media (max-width: 1200px) {
      .split-container {
        flex-direction: column;
        height: auto;
      }
      .left-panel {
        flex: 1;
        max-height: 600px;
      }
      .right-panel {
        flex: 1;
        min-height: 500px;
      }
    }

    /* -------- Tablet (portrait / landscape) tweaks -------- */
    @media (max-width: 1024px) {
      /* Stack the task controls so the dropdown and the remark
         textbox each get the full row width and the dropdown
         popup no longer visually overlaps the next row. */
      .task-controls {
        flex-direction: row;
        align-items: center;
        flex-wrap: nowrap;
        gap: 6px;
      }
      .task-checkbox { flex: 0 0 auto; padding-left: 10px; padding-right: 4px; }
      .task-nicht    { flex: 0 0 auto; }
      .task-select   { flex: 0 1 190px; min-width: 130px; }
      .task-remark   { flex: 1 1 100px; min-width: 0; }

      /* Bigger tap targets for finger use. */
      .task-select select.form-control {
        height: 46px;
        font-size: 15px;
        padding: 6px 32px 6px 12px;
      }
      .task-remark input[type=text] {
        height: 46px;
        font-size: 15px;
        padding: 8px 12px;
      }
      .btn.btn-nicht-erledigt,
      .btn.btn-save-remark { height: 46px; font-size: 14px; padding: 6px 14px; }
      .task-item input[type=checkbox] { width: 20px; height: 20px; }
      .task-item .checkbox label { font-size: 14px; padding-left: 8px; }

      /* Tighter card padding so more content fits on a tablet. */
      .task-item { padding: 12px; margin-bottom: 10px; }
      .task-name { font-size: 14px; }

      /* Hub grid: 2 columns instead of many on tablets. */
      .hub-grid { grid-template-columns: repeat(2, minmax(0, 1fr)) !important; }
      .sum-card { font-size: 14px; }

      /* Generic button tap targets. */
      .btn { min-height: 40px; }
    }

    .app-header, .app-footer { 
      text-align:center; 
      padding:8px 0; 
      background: #ffffff; 
    }
    
    .app-header img, .app-footer img { 
      max-height:100px; 
      display:inline-block; 
      margin:4px; 
    }

    /* ---------------- Login screen ---------------- */
    /* ---- Login: single brand accent -------------------------------------
       One place to change the look of the whole left panel. The wordmark
       and every icon use the same colour so the page reads as one brand
       rather than a collection of highlights. */
    .login-wrapper {
      --login-accent: #ffffff;
      min-height: calc(100vh - 100px);
      display: flex;
      align-items: flex-start;
      justify-content: center;
      padding: 30px 15px;
      background:
        radial-gradient(circle at 20% 20%, rgba(19,99,119,0.12), transparent 60%),
        radial-gradient(circle at 80% 80%, rgba(0,59,115,0.18), transparent 60%),
        linear-gradient(135deg, #eef3f8 0%, #dbe6f0 100%);
    }
    .login-card {
      width: 100%;
      max-width: 1000px;
      display: grid;
      grid-template-columns: 1.1fr 1fr;
      gap: 0;
      background: #ffffff;
      border-radius: 16px;
      overflow: hidden;
      box-shadow: 0 20px 50px rgba(0, 59, 115, 0.18);
    }
    .login-left {
      background: linear-gradient(160deg, #003B73 0%, #136377 100%);
      color: #ffffff;
      padding: 40px 36px;
      display: flex;
      flex-direction: column;
      justify-content: space-between;
    }
    /* Wordmark: both lines in the same colour. They are told apart by
       size, weight and letter-spacing instead of by colour or opacity. */
    .login-left .brand-mark {
      display: flex; align-items: center; gap: 14px; margin-bottom: 18px;
    }
    .login-left .brand-logo {
      width: 48px; height: 48px; border-radius: 12px; flex-shrink: 0;
      display: flex; align-items: center; justify-content: center;
      background: rgba(255,255,255,0.14);
      border: 1px solid rgba(255,255,255,0.22);
    }
    .login-left .brand-logo i {
      font-size: 22px;
      color: var(--login-accent);
    }
    .login-left .brand-eyebrow {
      font-size: 11px;
      letter-spacing: 2.5px;
      text-transform: uppercase;
      font-weight: 600;
      color: var(--login-accent);
      opacity: 1;
    }
    .login-left h2 {
      color: var(--login-accent);
      margin: 2px 0 0 0;
      font-weight: 700;
      letter-spacing: -0.3px;
      line-height: 1.1;
    }
    .login-left .subtitle {
      opacity: 0.85;
      font-size: 14px;
      margin-bottom: 24px;
    }
    .login-left ul.feature-list {
      list-style: none;
      padding: 0;
      margin: 0 0 20px 0;
    }
    .login-left ul.feature-list li {
      padding: 8px 0;
      font-size: 14px;
      display: flex;
      align-items: flex-start;
      gap: 12px;
    }
    /* Every icon on the panel -- feature bullets and the footer note --
       shares the single accent colour. */
    .login-left i.fa,
    .login-left i.fas,
    .login-left i.far,
    .login-left svg {
      color: var(--login-accent);
      flex-shrink: 0;
    }
    .login-left ul.feature-list li i.fa,
    .login-left ul.feature-list li svg {
      margin-top: 3px;
      width: 18px;
      text-align: center;
      opacity: 0.9;
    }
    .login-left .login-foot {
      font-size: 12px;
      opacity: 0.75;
      margin-top: 24px;
      border-top: 1px solid rgba(255,255,255,0.18);
      padding-top: 14px;
    }
    .login-left .login-version {
      font-size: 11px;
      opacity: 0.6;
      margin-top: 8px;
      letter-spacing: 0.5px;
    }

    .audit-hint {
      background: #eef5fb;
      border-left: 4px solid #003B73;
      border-radius: 6px;
      padding: 10px 14px;
      margin-bottom: 14px;
      font-size: 13px;
      color: #24425f;
    }

    /* ---- Änderungsprotokoll: Verlaufsansicht ---- */
    .audit-chips {
      display: flex; flex-wrap: wrap; gap: 10px; margin-bottom: 14px;
    }
    .audit-chip {
      background: #fff; border-radius: 10px; padding: 8px 14px;
      box-shadow: 0 2px 6px rgba(0,0,0,0.06);
      font-size: 13px; color: #6c757d;
      display: flex; align-items: center; gap: 7px;
    }
    .audit-chip b { color: #2c3e50; font-size: 16px; }
    .audit-chip i { color: #003B73; }

    .audit-timeline { font-size: 13px; }
    .au-daysep {
      display: flex; align-items: center; gap: 8px;
      font-weight: 700; color: #003B73; font-size: 13px;
      margin: 16px 0 8px 0; padding-bottom: 6px;
      border-bottom: 1px solid #e3ecf3;
    }
    .au-daycount {
      margin-left: auto; font-weight: 600; color: #8a949e; font-size: 12px;
    }
    .au-list {
      list-style: none; margin: 0; padding: 0 0 0 6px;
      border-left: 2px solid #e3ecf3;
    }
    .au-item {
      position: relative; padding: 10px 0 10px 30px;
    }
    .au-item + .au-item { border-top: 1px solid #f1f4f7; }
    .au-dot {
      position: absolute; left: -13px; top: 12px;
      width: 24px; height: 24px; border-radius: 50%;
      display: flex; align-items: center; justify-content: center;
      font-size: 11px; color: #fff; border: 2px solid #fff;
    }
    .au-dot.sl-ok      { background: #00b894; }
    .au-dot.sl-warn    { background: #f0932b; }
    .au-dot.sl-danger  { background: #d63031; }
    .au-dot.sl-info    { background: #0984e3; }
    .au-dot.sl-muted   { background: #b2bec3; }
    .au-dot.sl-version { background: #6c5ce7; }

    .au-head {
      display: flex; align-items: center; gap: 8px; flex-wrap: wrap;
    }
    .au-avatar {
      width: 22px; height: 22px; border-radius: 50%;
      background: linear-gradient(135deg, #003B73 0%, #136377 100%);
      color: #fff; font-size: 10px; font-weight: 700;
      display: flex; align-items: center; justify-content: center;
      flex-shrink: 0;
    }
    .au-title { color: #2c3e50; }
    .au-time  { margin-left: auto; color: #8a949e; font-size: 12px; cursor: help; }

    .au-meta { display: flex; flex-wrap: wrap; gap: 6px; margin: 5px 0 0 30px; }
    .au-badge {
      background: #eef2f7; color: #24425f; border-radius: 999px;
      padding: 1px 9px; font-size: 11px; font-weight: 700;
    }
    .au-chip {
      background: #f7f9fb; color: #6c757d; border: 1px solid #e8edf2;
      border-radius: 999px; padding: 1px 9px; font-size: 11px;
    }

    .au-diff {
      margin: 7px 0 0 30px; display: flex; align-items: center;
      gap: 8px; flex-wrap: wrap;
    }
    .au-old, .au-new {
      font-family: Consolas, Monaco, monospace; font-size: 12px;
      border-radius: 5px; padding: 2px 8px;
    }
    .au-old { background: #ffeaea; color: #a52626; text-decoration: line-through; }
    .au-new { background: #e7f8f0; color: #17694a; font-weight: 600; }
    .au-arrow { color: #b2bec3; }

    .au-details {
      margin: 6px 0 0 30px; font-size: 12px; color: #6c757d;
    }
    .au-release {
      margin: 7px 0 0 30px; padding-left: 18px; color: #4a4a68; font-size: 12.5px;
    }
    .au-release li { margin-bottom: 2px; }

    @media (max-width: 700px) {
      .au-time { margin-left: 0; }
      .au-meta, .au-diff, .au-details, .au-release { margin-left: 0; }
    }

    .login-right {
      padding: 40px 36px;
      background: #ffffff;
      display: flex;
      flex-direction: column;
      justify-content: center;
    }
    .login-right h3 {
      color: #003B73;
      margin: 0 0 4px 0;
      font-weight: 700;
    }
    .login-right .login-sub {
      color: #6c757d;
      font-size: 13px;
      margin-bottom: 22px;
    }
    .login-right .form-group label {
      font-weight: 600;
      color: #2c3e50;
      font-size: 13px;
    }
    .login-right .form-control {
      height: 42px;
      border-radius: 8px;
      border: 1px solid #d6dde4;
      transition: border-color .2s, box-shadow .2s;
    }
    .login-right .form-control:focus {
      border-color: #136377;
      box-shadow: 0 0 0 3px rgba(19,99,119,0.15);
    }
    .login-right .btn-login {
      width: 100%;
      height: 44px;
      font-weight: 700;
      border-radius: 8px;
      background: linear-gradient(135deg, #003B73 0%, #136377 100%);
      border: none;
      color: #fff;
      letter-spacing: 0.3px;
      margin-top: 6px;
      transition: transform .15s ease, box-shadow .2s ease, filter .2s ease;
    }
    .login-right .btn-login:hover {
      filter: brightness(1.05);
      transform: translateY(-1px);
      box-shadow: 0 6px 16px rgba(0,59,115,0.25);
    }
    .login-right .forgot-row {
      display: flex;
      justify-content: flex-end;
      margin: -6px 0 12px 0;
    }
    .login-right .forgot-row a {
      color: #136377;
      font-size: 12px;
      font-weight: 600;
      text-decoration: none;
    }
    .login-right .forgot-row a:hover { text-decoration: underline; }

    .login-help {
      margin-top: 18px;
      background: #f5f9fc;
      border: 1px solid #e3ecf3;
      border-radius: 10px;
      padding: 14px 16px;
      font-size: 13px;
      color: #2c3e50;
    }
    .login-help .login-help-title {
      font-weight: 700;
      color: #003B73;
      margin-bottom: 6px;
      display: flex;
      align-items: center;
      gap: 8px;
    }
    .login-help ol { padding-left: 18px; margin: 6px 0 0 0; }
    .login-help li { margin-bottom: 4px; }

    @media (max-width: 900px) {
      .login-card { grid-template-columns: 1fr; }
      .login-left { padding: 28px 24px; }
      .login-right { padding: 28px 24px; }
    }

    /* ---------------- Geräte-Übersicht (Hub) ---------------- */
    .hub-intro {
      background: linear-gradient(135deg, #003B73 0%, #136377 100%);
      color: #fff;
      border-radius: 16px;
      padding: 26px 30px;
      margin-bottom: 22px;
      box-shadow: 0 8px 22px rgba(0,59,115,0.18);
    }
    .hub-intro .hub-eyebrow {
      font-size: 12px; letter-spacing: 2px; text-transform: uppercase;
      opacity: 0.85; margin-bottom: 6px;
    }
    .hub-intro h2 {
      color: #fff; margin: 0 0 6px 0; font-weight: 800; font-size: 26px;
    }
    .hub-intro p {
      margin: 0; opacity: 0.92; font-size: 15px; max-width: 720px;
    }

    .hub-summary {
      display: grid;
      grid-template-columns: repeat(auto-fit, minmax(210px, 1fr));
      gap: 14px;
      margin-bottom: 14px;
    }
    .hub-summary .sum-card {
      background: #fff; border-radius: 14px;
      padding: 18px 20px;
      box-shadow: 0 4px 12px rgba(0,0,0,0.06);
      border-left: 5px solid #003B73;
      display: flex; align-items: center; gap: 14px;
    }
    .hub-summary .sum-card.warn   { border-left-color: #ff6a3d; }
    .hub-summary .sum-card.ok     { border-left-color: #00b894; }
    .hub-summary .sum-card.danger { border-left-color: #d32f2f; }
    .hub-summary .sum-card.clickable {
      transition: transform .15s ease, box-shadow .2s ease;
    }
    .hub-summary .sum-card.clickable:hover {
      transform: translateY(-2px);
      box-shadow: 0 8px 18px rgba(0,0,0,0.12);
    }
    .hub-summary .sum-icon {
      width: 44px; height: 44px; border-radius: 12px;
      display: flex; align-items: center; justify-content: center;
      font-size: 20px; color: #fff; flex-shrink: 0;
      background: linear-gradient(135deg, #003B73 0%, #136377 100%);
    }
    .hub-summary .sum-card.warn .sum-icon {
      background: linear-gradient(135deg, #ff6a3d 0%, #c0392b 100%);
    }
    .hub-summary .sum-card.ok .sum-icon {
      background: linear-gradient(135deg, #00b894 0%, #00897b 100%);
    }
    .hub-summary .sum-card.danger .sum-icon {
      background: linear-gradient(135deg, #e53935 0%, #8e0000 100%);
    }
    .hub-summary .sum-num {
      font-size: 26px; font-weight: 800; color: #2c3e50; line-height: 1;
    }
    .hub-summary .sum-card.danger .sum-num { color: #b71c1c; }
    .hub-summary .sum-lbl {
      font-size: 12px; color: #6c757d; text-transform: uppercase;
      letter-spacing: 1px; font-weight: 600; margin-top: 4px;
    }
    .hub-summary .sum-hint {
      font-size: 11.5px; color: #8a949e; margin-top: 3px; line-height: 1.35;
    }

    .hub-progress {
      background: #fff; border-radius: 14px; padding: 14px 18px 16px 18px;
      box-shadow: 0 4px 12px rgba(0,0,0,0.06);
      margin-bottom: 22px;
    }
    .hub-progress .hp-head {
      display: flex; align-items: center; justify-content: space-between;
      gap: 12px; flex-wrap: wrap; margin-bottom: 9px;
    }
    .hub-progress .hp-title {
      font-size: 12px; font-weight: 700; color: #6c757d;
      text-transform: uppercase; letter-spacing: 1px;
    }
    .hub-progress .hp-val {
      font-size: 13px; font-weight: 700; color: #2c3e50;
    }
    .hub-progress .hp-track {
      height: 12px; border-radius: 999px; background: #eceff1; overflow: hidden;
    }
    .hub-progress .hp-fill {
      height: 100%; border-radius: 999px;
      background: linear-gradient(90deg, #ff6a3d 0%, #f6b93b 100%);
      transition: width .45s ease;
      min-width: 3px;
    }
    .hub-progress .hp-fill.full {
      background: linear-gradient(90deg, #00b894 0%, #00897b 100%);
    }

    /* The Checkliste tab is reached by clicking a device card on the hub,
       so it does not need its own sidebar entry. The menu item itself must
       stay in the DOM because updateTabItems() targets it. */
    .sidebar-menu > li > a[href='#shiny-tab-checklist'] { display: none !important; }

    .hub-section-title {
      font-size: 13px; font-weight: 700; color: #6c757d;
      letter-spacing: 1.5px; text-transform: uppercase;
      margin: 6px 4px 12px 4px; display: flex; align-items: center; gap: 8px;
    }

    .hub-grid {
      display: grid;
      grid-template-columns: repeat(auto-fill, minmax(280px, 1fr));
      gap: 14px;
    }
    /* The actionButton inside each card -> make the button itself look like the card */
    .hub-grid .hub-card-btn {
      all: unset;
      box-sizing: border-box;
      cursor: pointer;
      display: block;
      width: 100%;
      background: #fff;
      border-radius: 14px;
      padding: 18px;
      box-shadow: 0 4px 14px rgba(0,0,0,0.06);
      border: 1px solid #eef1f4;
      border-left: 5px solid #003B73;
      transition: transform .15s ease, box-shadow .2s ease, border-color .2s ease;
      min-height: 120px;
    }
    .hub-grid .hub-card-btn:hover {
      transform: translateY(-3px);
      box-shadow: 0 10px 24px rgba(0,59,115,0.15);
      border-color: #cfd8e3;
    }
    .hub-grid .hub-card-btn.warn { border-left-color: #ff6a3d; }
    .hub-grid .hub-card-btn.ok   { border-left-color: #00b894; }

    .hub-card .hc-row {
      display: flex; align-items: flex-start; gap: 12px;
    }
    .hub-card .hc-icon {
      width: 44px; height: 44px; border-radius: 12px;
      background: linear-gradient(135deg, #003B73 0%, #136377 100%);
      color: #fff; display: flex; align-items: center; justify-content: center;
      font-size: 18px; flex-shrink: 0;
    }
    .hub-card .hc-text { min-width: 0; flex: 1; text-align: left; }
    .hub-card .hc-name {
      font-weight: 700; color: #003B73; font-size: 15px; line-height: 1.25;
    }
    .hub-card .hc-id {
      font-size: 11px; color: #6c757d; letter-spacing: 1px;
      text-transform: uppercase; margin-top: 2px;
    }
    .hub-card .hc-bottom {
      display: flex; align-items: center; justify-content: space-between;
      margin-top: 12px;
    }
    .hub-card .hc-status {
      display: inline-flex; align-items: center; gap: 6px;
      padding: 6px 12px; border-radius: 999px;
      font-size: 12px; font-weight: 700;
    }
    .hub-card .hc-status.ok    { background: #e6f8f1; color: #00897b; }
    .hub-card .hc-status.warn  { background: #fff1ec; color: #c0392b; }
    .hub-card .hc-cta {
      font-size: 13px; font-weight: 600; color: #003B73;
      display: inline-flex; align-items: center; gap: 6px;
    }

    @media (max-width: 600px) {
      .hub-intro { padding: 20px 18px; }
      .hub-intro h2 { font-size: 22px; }
    }

    /* ---- 1.10.0 Taegliche Aufgaben: Liste + Seitenleiste ---------------- */
    /* Kompakt (Rueckmeldung Test 1.10.0: Liste zu breit, Kalender weit
       rechts): Liste hoechstens 820 px, Kalender direkt daneben. */
    .daily-layout { display: flex; gap: 16px; align-items: flex-start; max-width: 1120px; }
    .daily-main   { flex: 1 1 auto; min-width: 0; max-width: 820px; }
    .daily-side   { flex: 0 0 280px; position: sticky; top: 0; padding-top: 0; }
    @media (max-width: 900px) {
      .daily-layout { flex-direction: column; }
      .daily-side   { flex: none; width: 100%; max-width: 820px; position: static; }
    }
    /* Aufgabe und Knoepfe in einer Zeile, weniger Abstand */
    .daily-main .task-item { display: flex; flex-wrap: wrap; align-items: center;
                             column-gap: 12px; row-gap: 6px;
                             padding: 8px 12px; margin-bottom: 6px; }
    .daily-main .task-item:hover { transform: none; }
    .daily-main .task-item > .task-name { flex: 1 1 220px; margin: 0; }
    .daily-main .task-item > .task-controls { flex: 0 1 auto; gap: 6px; }
    .daily-main .task-item > div:not(.task-name):not(.task-controls) { flex-basis: 100%; }
    .daily-main .task-controls.state-done .task-remark { flex: 1 1 200px; }
    .daily-main .task-header { padding: 8px 12px !important; margin: 10px 0 6px !important;
                               font-size: 13.5px !important; }
    .daily-main .date-header { margin-bottom: 8px; }
    .side-card { background: #fff; border: 1px solid #dbe4ee; border-radius: 8px;
                 padding: 12px 14px; margin-bottom: 12px;
                 box-shadow: 0 1px 3px rgba(0,0,0,0.05); }
    .side-card h4 { font-size: 14px; font-weight: 700; color: #1e3a5c; margin: 0 0 8px;
                    display: flex; justify-content: space-between; align-items: center; gap: 6px; }
    .side-sub { font-size: 12.5px; font-weight: 600; color: #455a64; }
    /* eigene Klasse: .wp-progress ist die Karte Tagesfortschritt der Startseite */
    .wp-bulk-done { float: right; margin: -3px 0 0 8px; padding: 3px 10px;
                    border-radius: 999px; border: 1px solid #5cb874;
                    background: #d9f2df; color: #1b5e20; font-weight: 700;
                    font-size: 12.5px; cursor: pointer; }
    .wp-bulk-done:hover { background: #c4ebcd; }
    .wp-next-grp { color: #5f6b7a; font-size: 12px; }
    .side-progress { height: 8px; background: #e8eef4; border-radius: 999px; overflow: hidden; }
    .side-progress > span { display: block; height: 100%; background: #003b73; }
    .wp-cal { display: grid; grid-template-columns: repeat(7, 1fr); gap: 3px;
              text-align: center; font-size: 12px; }
    .wp-cal .dow { font-weight: 700; color: #5f6b7a; font-size: 11px; padding: 2px 0; }
    .wp-cal .day { border-radius: 6px; padding: 5px 0; line-height: 1.2; color: #263238; }
    .wp-cal .day.we  { color: #a0aab4; }
    .wp-cal .day.due { color: #fff; font-weight: 700; }
    .wp-cal .day.past.due { opacity: .5; }
    .wp-cal .day.today { outline: 2px solid #003b73; outline-offset: 1px; font-weight: 800; }
    .wp-cal-nav { background: none; border: 1px solid transparent; border-radius: 6px;
                  color: #1e3a5c; font-size: 18px; line-height: 1; padding: 2px 8px; cursor: pointer; }
    .wp-cal-nav:hover { border-color: #dbe4ee; background: #f5f8fb; }
    .wp-cal-today { font-size: 12px; color: #1565c0; background: none; border: none;
                    padding: 6px 0 0; cursor: pointer; }
    .wp-legend { font-size: 11.5px; color: #455a64; margin-top: 8px; line-height: 1.8; }
    .wp-sw { display: inline-block; width: 12px; height: 12px; border-radius: 3px;
             vertical-align: -2px; margin-right: 5px; flex: 0 0 auto; }
    .wp-next { list-style: none; padding: 0; margin: 0; font-size: 12.5px; }
    .wp-next li { padding: 5px 0; border-bottom: 1px solid #eef2f6;
                  display: flex; gap: 6px; align-items: center; }
    .wp-next li:last-child { border-bottom: none; }

    /* ---- 1.10.0 Vorschlag A: Erledigt / Nicht erledigt als Knoepfe ------ */
    .task-controls { flex-wrap: wrap; row-gap: 8px; }
    .task-controls .task-checkbox { padding-left: 0; padding-right: 0; }
    .task-controls .task-checkbox .checkbox { margin: 0; }
    .task-controls .task-checkbox label {
      display: inline-flex; align-items: center; height: 36px; margin: 0;
      padding: 4px 12px !important; border: 1px solid #b8c4d0; border-radius: 8px;
      background: #fff; color: #263238; font-weight: 600; font-size: 13px;
      cursor: pointer; white-space: nowrap; }
    .task-controls .task-checkbox input[type=checkbox] {
      position: absolute; opacity: 0; width: 1px; height: 1px; margin: 0; }
    .task-controls .task-checkbox label > span::before { content: '✓ '; }
    .task-controls .task-checkbox label:hover { background: #f5f8fb; }
    .task-controls.state-done .task-checkbox label {
      background: #d9f2df; border-color: #5cb874; color: #1b5e20; }
    .task-controls.state-notdone .task-checkbox label {
      border-style: dashed; color: #90a4ae; background: #fff; }
    .task-controls .btn.btn-nicht-erledigt {
      background: #fff; color: #263238; border: 1px solid #b8c4d0; border-radius: 8px;
      font-size: 13px; padding: 4px 12px; }
    .task-controls .btn.btn-nicht-erledigt:hover { background: #f5f8fb; color: #263238; }
    .task-controls.state-done .btn.btn-nicht-erledigt {
      border-style: dashed; color: #90a4ae; }
    .task-controls .btn.btn-nicht-erledigt.is-ne,
    .task-controls .btn.btn-nicht-erledigt.is-ne:hover,
    .task-controls .btn.btn-nicht-erledigt.is-ne:focus {
      background: #fbd5d5; color: #b71c1c; border: 1px solid #e57373; box-shadow: none; }
    .task-controls.state-notdone .task-remark { flex-basis: 100%; }
    .task-change { display: none; background: none; border: none; color: #1565c0;
                   font-size: 13px; font-weight: 600; padding: 4px 6px; cursor: pointer;
                   white-space: nowrap; }
    .task-change:hover { text-decoration: underline; }
    .task-controls.state-done .task-change,
    .task-controls.state-notdone .task-change { display: inline-block; }
    @media (max-width: 1024px) {
      .task-controls .task-checkbox label { height: 46px; font-size: 14px; }
      .task-controls .btn.btn-nicht-erledigt { height: 46px; font-size: 14px; }
      .task-change { font-size: 14px; padding: 8px; }
    }
  "))),
  
  # JS: when a task dropdown is changed to "Nicht erledigt", highlight
  # the sibling Bemerkung box and focus it so the user is prompted to
  # type the reason.
  tags$script(HTML("
    // ---- Ablauf je Aufgabe: offen -> erledigt / nicht erledigt ----------
    // Rueckmeldung aus dem Labor: der Ablauf war unklar. Pro Aufgabe gibt es
    // jetzt drei Zustaende (CSS-Klassen an .task-controls):
    //   state-open    : nur 'Erledigt' oder 'Nicht erledigt' sichtbar
    //   state-done    : Kommentarfeld zur Erledigung (optional)
    //   state-notdone : Grund-Auswahl (Pflicht) + Bemerkung zum Grund
    // Der Server setzt den Zustand beim Aufbau; hier wird er beim Klicken
    // sofort umgeschaltet, ohne auf den Server zu warten.
    window.wpSetTaskState = function(ctrls, st) {
      ctrls.removeClass('state-open state-done state-notdone').addClass('state-' + st);
      var inp = ctrls.find('.task-remark input[type=text]');
      if (st === 'done') {
        inp.attr('placeholder', 'Kommentar zur Erledigung (optional) ...');
      } else if (st === 'notdone') {
        inp.attr('placeholder', 'Bemerkung zum Grund (bei NE bitte ausfüllen) ...');
      }
      ctrls.find('.btn-nicht-erledigt').toggleClass('is-ne', st === 'notdone');
      ctrls.closest('.task-item').toggleClass('completed', st === 'done');
      var sel = ctrls.find('.task-select select');
      ctrls.find('.task-select').toggleClass('needs-reason',
        st === 'notdone' && !(sel.val() || ''));
      if (st !== 'notdone') ctrls.find('.task-remark').removeClass('needs-remark');
    };
    // Grund gewaehlt -> Zustand 'nicht erledigt'; bei NE ist die Bemerkung
    // Pflicht und wird hervorgehoben.
    $(document).on('change', '.task-select select', function() {
      var ctrls = $(this).closest('.task-controls');
      var label = $(this).find('option:selected').text() || '';
      var hasVal = !!($(this).val() || '');
      if (hasVal) wpSetTaskState(ctrls, 'notdone');
      ctrls.find('.task-select').toggleClass('needs-reason', !hasVal);
      var remark = ctrls.find('.task-remark');
      if (hasVal && label.indexOf('Nicht erledigt') !== -1) {
        remark.addClass('needs-remark');
        setTimeout(function(){ remark.find('input[type=text]').focus(); }, 50);
      } else {
        remark.removeClass('needs-remark');
      }
    });
    // 'Nicht erledigt' oeffnet die Grund-Auswahl. Gespeichert wird erst,
    // wenn ein Grund gewaehlt ist.
    $(document).on('click', '.btn-nicht-erledigt', function() {
      var ctrls = $(this).closest('.task-controls');
      ctrls.find('.task-checkbox input[type=checkbox]').prop('checked', false);
      wpSetTaskState(ctrls, 'notdone');
      setTimeout(function(){ ctrls.find('.task-select select').focus(); }, 50);
    });
    // 'Erledigt' an -> Kommentarfeld zur Erledigung; aus -> wieder offen
    // (ausser es wurde gerade 'Nicht erledigt' gewaehlt).
    $(document).on('change', '.task-checkbox input[type=checkbox]', function() {
      var ctrls = $(this).closest('.task-controls');
      if ($(this).is(':checked')) {
        wpSetTaskState(ctrls, 'done');
      } else if (!ctrls.hasClass('state-notdone')) {
        wpSetTaskState(ctrls, 'open');
      }
    });
    // 1.10.0 'Aendern': die Wahl von heute zuruecksetzen (Server loescht den
    // Eintrag, falls er der Person gehoert bzw. fuer Admins) und neu waehlen.
    $(document).on('click', '.task-change', function() {
      var ctrls = $(this).closest('.task-controls');
      ctrls.find('.task-checkbox input[type=checkbox]').prop('checked', false);
      ctrls.find('.task-select select').val('');
      wpSetTaskState(ctrls, 'open');
      Shiny.setInputValue('task_reset', {row: $(this).data('row'),
                                         due: $(this).attr('data-due') || '',
                                         n: Date.now()},
                          {priority: 'event'});
    });
    // 1.10.0 'Alle erledigt' (COBAS Pro Wochenwartung): einmal nachfragen.
    $(document).on('click', '.wp-bulk-done', function() {
      var n = $(this).data('n');
      if (!window.confirm('Alle ' + n + ' Aufgaben dieses Blocks als erledigt eintragen?\\n' +
                          'Einzelne lassen sich danach mit „Ändern“ zurücknehmen.')) return;
      Shiny.setInputValue('bulk_done', {row: $(this).data('row'), n: Date.now()},
                          {priority: 'event'});
    });
    // Apply on initial render too (e.g. when reopening a device).
    $(document).on('shiny:value', function(e) {
      if (e.name === 'today_tasks') {
        setTimeout(function() {
          $('.task-select select').each(function() {
            var label = $(this).find('option:selected').text() || '';
            var ctrls = $(this).closest('.task-controls');
            if (label.indexOf('Nicht erledigt') !== -1) {
              ctrls.find('.task-remark').addClass('needs-remark');
              ctrls.find('.btn-nicht-erledigt').addClass('is-ne');
            }
          });
        }, 80);
      }
    });
    // Server -> client: focus a remark textbox after Nicht erledigt click.
    Shiny.addCustomMessageHandler('focusTaskRemark', function(msg) {
      setTimeout(function() {
        var el = document.getElementById(msg.id);
        if (el) { el.focus(); el.select && el.select(); }
      }, 60);
    });
    // Enter-to-login: pressing Enter in the username or password field should
    // trigger the Einloggen button, so users don't have to reach for the
    // mouse. Delegated so it works even though the login form is rendered
    // dynamically.
    // Shiny sends typed text to the server with a short delay. Pressing
    // Enter right after typing therefore clicked the button while the server
    // still had the OLD (empty) password -- login only worked on the second
    // try. So: first send the current field values, then click.
    function wpSubmitOnEnter(fieldIds, btnId) {
      fieldIds.forEach(function(id) {
        var el = document.getElementById(id);
        if (el) Shiny.setInputValue(id, el.value, {priority: 'event'});
      });
      setTimeout(function() {
        var btn = document.getElementById(btnId);
        if (btn) btn.click();
      }, 60);
    }
    $(document).on('keydown', '#login_user, #login_pass', function(e) {
      if (e.key === 'Enter' || e.keyCode === 13) {
        e.preventDefault();
        wpSubmitOnEnter(['login_user', 'login_pass'], 'login_btn');
      }
    });
    // Enter-to-submit for the set-new-password fields on first login.
    $(document).on('keydown', '#new_pass, #new_pass2', function(e) {
      if (e.key === 'Enter' || e.keyCode === 13) {
        e.preventDefault();
        wpSubmitOnEnter(['new_pass', 'new_pass2'], 'set_pass_btn');
      }
    });
    // Eye button in every password field: show / hide what was typed.
    function wpAddEyes() {
      $('input[type=password]').not('[data-eye]').each(function() {
        var inp = $(this).attr('data-eye', '1');
        var wrap = $('<span class=pw-field></span>');
        inp.wrap(wrap);
        var btn = $('<button type=button class=pw-eye tabindex=-1></button>')
          .attr('aria-label', 'Passwort anzeigen').attr('title', 'Passwort anzeigen')
          .append($('<i></i>').addClass('fa fa-eye'));
        inp.after(btn);
      });
    }
    $(document).on('click', '.pw-eye', function() {
      var inp = $(this).siblings('input');
      var show = inp.attr('type') === 'password';
      inp.attr('type', show ? 'text' : 'password');
      $(this).find('i').toggleClass('fa-eye', !show).toggleClass('fa-eye-slash', show);
      $(this).attr('aria-label', show ? 'Passwort verbergen' : 'Passwort anzeigen')
             .attr('title', show ? 'Passwort verbergen' : 'Passwort anzeigen');
      inp.focus();
    });
    $(function() { wpAddEyes(); });
    $(document).on('shiny:value shiny:connected', function() { setTimeout(wpAddEyes, 50); });
    // Dialogs (Passwort aendern, Passwort vergessen) are not outputs and fire
    // no shiny:value -- add the eye when a dialog opens.
    $(document).on('shown.bs.modal', function() { wpAddEyes(); });
    // Bemerkung fields auto-save while typing (debounced, silent). We only
    // want the save-confirmation toast once the user actually leaves the
    // field, not on every typing pause, so track blur separately here.
    $(document).on('blur', '.task-remark input[type=text]', function() {
      var id = $(this).attr('id');
      if (id) Shiny.setInputValue(id + '_blur', Math.random());
    });
    // Server -> client: scroll to a task row in 'Taegliche Aufgaben' and
    // briefly highlight it so the user can find the affected Bemerkung.
    Shiny.addCustomMessageHandler('scrollToTaskRow', function(msg) {
      var tryScroll = function(attempts) {
        var el = document.getElementById('task_row_' + msg.row);
        if (el) {
          // Make sure the Taegliche-Aufgaben tab is active.
          var tabLink = $('a[data-toggle=\"tab\"]:contains(\"T\u00e4gliche Aufgaben\")').first();
          if (tabLink.length && !tabLink.parent().hasClass('active')) {
            tabLink.tab('show');
          }
          el.scrollIntoView({behavior: 'smooth', block: 'center'});
          el.style.transition = 'box-shadow .3s ease, background-color .3s ease';
          var prevBg = el.style.backgroundColor;
          el.style.boxShadow = '0 0 0 3px #d32f2f';
          el.style.backgroundColor = '#fff5f5';
          setTimeout(function(){
            el.style.boxShadow = '';
            el.style.backgroundColor = prevBg;
          }, 2200);
        } else if (attempts > 0) {
          setTimeout(function(){ tryScroll(attempts - 1); }, 120);
        }
      };
      tryScroll(20);
    });
  ")),
  
  
  
  conditionalPanel(
    condition = "!output.is_authed",
    
    tags$div(class = "login-wrapper",
             tags$div(class = "login-card",
                      
                      # ---- Left: branding & app description ----
                      tags$div(class = "login-left",
                               tags$div(
                                 tags$div(class = "brand-mark",
                                          tags$div(class = "brand-logo",
                                                   tags$i(class = "fa fa-tools")
                                          ),
                                          tags$div(
                                            tags$div(class = "brand-eyebrow",
                                                     "Diagnostikzentrum"),
                                            tags$h2("Wartungsplan")
                                          )
                                 ),
                                 tags$p(class = "subtitle",
                                        "Digitale Wartungsplanung für die Geräte des Zentrallabors. ",
                                        "Aufgaben dokumentieren, Verantwortlichkeiten nachvollziehen und ",
                                        "Berichte erzeugen – an einem Ort."
                                 ),
                                 tags$ul(class = "feature-list",
                                         tags$li(tags$i(class = "fa fa-th-large"),
                                                 tags$span(tags$b("Übersicht: "),
                                                           "Alle Geräte auf einen Blick mit offenen Aufgaben des Tages.")),
                                         tags$li(tags$i(class = "fa fa-tasks"),
                                                 tags$span(tags$b("Checkliste: "),
                                                           "Tägliche Aufgaben abhaken und im Monatsplan dokumentieren.")),
                                         
                                         tags$li(tags$i(class = "fa fa-file-pdf"),
                                                 tags$span(tags$b("Export: "),
                                                           "Monatsplan als PDF oder CSV herunterladen.")),
                                         
                                         tags$li(tags$i(class = "fa fa-user-shield"),
                                                 tags$span(tags$b("Sicher: "),
                                                           "Persönlicher Zugang mit Initialen-Nachverfolgung pro Eintrag."))
                                 )
                               ),
                               tags$div(class = "login-foot",
                                        tags$i(class = "fa fa-info-circle"), " ",
                                        "Bei Fragen oder Zugangsproblemen wenden Sie sich an ",
                                        tags$b(admin_contact_text()), ".",
                                        tags$div(class = "login-version",
                                                 sprintf("Version %s \u00b7 Stand %s%s",
                                                         APP_VERSION,
                                                         format(as.Date(APP_RELEASE_DATE), "%d.%m.%Y"),
                                                         if (APP_IS_TEST) " \u00b7 TESTUMGEBUNG (Testdatenbank)" else ""))
                               )
                      ),
                      
                      # ---- Right: login form ----
                      tags$div(class = "login-right",
                               tags$h3("Willkommen zurück"),
                               tags$div(class = "login-sub",
                                        "Bitte melden Sie sich mit Ihrem Benutzernamen und Passwort an."),
                               
                               textInput("login_user", "Benutzername",
                                         placeholder = "z. B. Ihre Initialen"),
                               passwordInput("login_pass", "Passwort",
                                             placeholder = "Bei Erstanmeldung leer lassen"),
                               
                               tags$div(class = "forgot-row",
                                        actionLink("forgot_pw_link", "Passwort vergessen?")),
                               
                               actionButton("login_btn",
                                            label = tagList(tags$i(class = "fa fa-sign-in-alt"),
                                                            " Einloggen"),
                                            class = "btn btn-login"),
                               
                               # Kurzanleitung Erstanmeldung
                               tags$div(class = "login-help",
                                        tags$div(class = "login-help-title",
                                                 tags$i(class = "fa fa-key"),
                                                 "Erstanmeldung – so legen Sie Ihr Passwort fest"
                                        ),
                                        tags$ol(
                                          tags$li("Benutzernamen eingeben (Initialen, die Ihnen mitgeteilt wurden)."),
                                          tags$li("Passwortfeld ", tags$b("leer lassen"), " und auf ",
                                                  tags$b("„Einloggen“"), " klicken."),
                                          tags$li("Im erscheinenden Feld zweimal ein neues Passwort ",
                                                  sprintf("(mindestens %d Zeichen) eingeben und speichern.", PASSWORD_MIN_CHARS))
                                        )
                               ),
                               
                               uiOutput("password_setup_panel")
                      )
             )
    )
    
  ),
  conditionalPanel(
    condition = "output.is_authed",
    tabItems(
      tabItem(tabName = "hub",
              # Startseite im Stil des LabTools-Portals (eine Farbe: Blau).
              tags$div(class = "wp-hub",
                       uiOutput("hub_header_image"),
                       uiOutput("hub_intro"),
                       uiOutput("hub_summary"),
                       uiOutput("hub_buttons"),
                       uiOutput("hub_table_area"))
      ),
      tabItem(
        tabName = "checklist",
        
        # Back button: returns to the previous page (usually the device hub).
        tags$div(style = "margin-bottom: 8px;",
                 actionButton("nav_back_btn",
                              label = tagList(icon("arrow-left"), " Zurück"),
                              class = "btn btn-default btn-sm")),
        
        # Compact device header (always visible, slim)
        uiOutput("device_info_header_slim"),
        
        # Tabbed interface for tasks and visualization (THIS is what the user
        # should see first when opening a device)
        tabsetPanel(
          id = "checklist_tabs",
          tabPanel(
            "Tägliche Aufgaben",
            value = "daily",
            tags$div(
              class = "left-panel",
              style = "flex: none; width: auto; height: calc(100vh - 200px); margin-top: 20px;",
              # 1.10.0: Aufgaben links, Fortschritt + Kalender rechts
              tags$div(class = "daily-layout",
              tags$div(class = "daily-main",
              box(width = 12, collapsible = TRUE, collapsed = FALSE,
                  title = "Tägliche Aufgaben",
                  
                  # Stats bar
                  uiOutput("task_stats"),
                  
                  tags$hr(),
                  
                  # Task list
                  uiOutput("today_tasks")
              ),

              # Info / Wartung bei Bedarf: Freitext für Arbeiten außerhalb
              # des Plans (Nadelreinigung, Messzellwechsel, ...).
              box(width = 12, collapsible = TRUE, collapsed = FALSE,
                  title = tagList(icon("circle-info"), " Info / Wartung bei Bedarf"),
                  uiOutput("info_notes_ui")
              ),
              
              # Legend explaining the option symbols (collapsible).
              box(width = 12, collapsible = TRUE, collapsed = TRUE,
                  title = "Legende \u2013 Erklärung der Symbole",
                  status = "info",
                  tags$table(
                    class = "legend-table",
                    style = "width:100%; border-collapse:collapse; font-size:13px;",
                    tags$tbody(
                      lapply(
                        list(
                          c("WE",   "Wochenende"),
                          c("FT",   "Feiertag"),
                          c("\u00d8",    "An diesem Tag wurden keine Analysen gestartet"),
                          c("W.e.", "Wartungspunkt ist in einer größeren Wartung enthalten"),
                          c("ne",   "Nicht erforderlich (für die Rubrik „bei Bedarf“)"),
                          c("D",    "Gerät / Modul defekt"),
                          c("NE",   "Nicht erledigt"),
                          c("sB",   "Siehe Bemerkungen"),
                          c("sQ",   "Siehe Quasi")
                        ),
                        function(pair) tags$tr(
                          tags$td(style = "padding:4px 10px 4px 0; white-space:nowrap;
                                           vertical-align:top;",
                                  tags$span(style = "display:inline-block; min-width:32px;
                                                     text-align:center; background:#003B73;
                                                     color:#fff; padding:1px 8px;
                                                     border-radius:4px; font-weight:700;",
                                            pair[1])),
                          tags$td(style = "padding:4px 0; vertical-align:top;", pair[2])
                        )
                      )
                    )
                  )
              )
              ),  # daily-main
              tags$aside(class = "daily-side", uiOutput("daily_side"))
              )   # daily-layout
            )
          ),
          # Eigener Tab fuer versaeumte Eintraege der letzten 14 Tage; der Titel
          # zeigt die Anzahl live: "Ueberfaellige Aufgaben (offen: N)".
          tabPanel(
            title = uiOutput("overdue_tab_title", inline = TRUE),
            value = "overdue",
            tags$div(
              class = "left-panel",
              style = "flex: none; width: auto; height: calc(100vh - 200px); margin-top: 20px;",
              uiOutput("overdue_tasks")
            )
          ),
          tabPanel(
            "Monatsübersicht",
            value = "monthly",
            tags$div(
              class = "right-panel",
              style = "flex: none; width: auto; height: calc(100vh - 200px); margin-top: 20px;",
              
              # Visualization header
              tags$div(class = "visualization-header",
                       icon("table"),
                       " Monatsübersicht - Wartungsplan",
                       uiOutput("monthly_remarks_dropdown", inline = TRUE)
              ),
              
              # Controls row
              fluidRow(
                column(3,
                       selectInput("month", "Monat:", 
                                   choices = setNames(1:12, unname(.DE_MONTHS)),
                                   selected = as.integer(format(Sys.Date(), "%m")))
                ),
                column(3,
                       numericInput("year", "Jahr:", 
                                    value = as.integer(format(Sys.Date(), "%Y")),
                                    min = 2020, max = 2030, step = 1)
                ),
                column(6,
                       tags$div(
                         style = "margin-top: 25px;",
                         downloadButton("download_table_pdf", "📄 PDF", 
                                        class = "btn btn-primary btn-sm",
                                        style = "margin-right: 5px;"),
                         actionButton("open_nachtrag", 
                                      label = tagList(icon("clock-rotate-left"), " Nachtrag"),
                                      class = "btn btn-warning btn-sm",
                                      title = "Eintrag für einen früheren Tag nachtragen")
                       )
                )
              ),
              
              tags$hr(),
              
              # Legende zu den Faelligkeits-Farben
              due_legend_ui(),

              # Table container
              tags$div(
                class = "table-container",
                rHandsontableOutput("tableRH", height = "100%")
              ),
              
              # Info / Wartung bei Bedarf des Monats (Freitext-Notizen)
              uiOutput("monthly_info_list"),

              # Alle Bemerkungen des Monats als lesbare Liste (Rueckmeldung:
              # Kommentare zu erledigt / nicht erledigt sollen in der
              # Monatsuebersicht sichtbar sein, nicht nur beim Darauf-Zeigen).
              uiOutput("monthly_remarks_list")
            )
          )
        ),
        
        # Device footer
        uiOutput("device_footer_ui"),
        
        # Editable device info (collapsed at the bottom — admin / power-user only)
        tags$div(style = "margin-top: 30px;", uiOutput("device_info_area"))
      ),
      tabItem(tabName = "layout",
              h3("Kopf- / Fußzeile ändern"),
              fluidRow(
                column(width = 6,
                       box(width = 12, title = "Gerätespezifische Fußzeile (Admin)", status = "primary", solidHeader = TRUE,
                           selectInput("layout_device", "Gerät wählen:", choices = NULL),
                           textInput("layout_title", "Gerätetitel (wird in Checkliste angezeigt)"),
                           textInput("layout_footer_text", "Fußzeilentext"),
                           textInput("layout_version", "Version"),
                           dateInput("layout_valid_from", "Gültig ab", format = "yyyy-mm-dd"),
                           # 1.13.0: Geraetebild direkt hochladen (statt Datei in www/uploads/)
                           tags$hr(),
                           tags$label("Gerätebild"),
                           uiOutput("layout_device_image_preview"),
                           fileInput("layout_device_image", NULL,
                                     accept = c("image/png", "image/jpeg", ".png", ".jpg", ".jpeg"),
                                     buttonLabel = "Bild wählen …",
                                     placeholder = "PNG oder JPEG, max. 1 MB"),
                           actionButton("layout_device_image_remove", "Gerätebild entfernen",
                                        class = "btn btn-default btn-sm"),
                           helpText("Das Bild erscheint beim Gerät unter „Geräte-Informationen & Bild“."),
                           if (isTRUE(IMAGE_SESSION_ONLY)) helpText(IMAGE_SESSION_NOTE)
                       )
                ),
                column(width = 6,
                       box(width = 12, title = "Übersicht Header (global)", status = "primary", solidHeader = TRUE,
                           # 1.13.0: Logo hochladen statt Pfad in www/ eintragen
                           uiOutput("hub_logo_preview"),
                           fileInput("hub_logo_upload", "Eigenes Logo hochladen",
                                     accept = c("image/png", "image/jpeg", ".png", ".jpg", ".jpeg"),
                                     buttonLabel = "Bild wählen …",
                                     placeholder = "PNG oder JPEG, max. 1 MB"),
                           helpText("Erscheint oben auf der Übersicht. Empfohlen: PNG mit ",
                                    "transparentem Hintergrund, etwa 600 × 120 Pixel."),
                           actionButton("hub_logo_reset", "Standard-Logo wiederherstellen",
                                        class = "btn btn-default"),
                           if (isTRUE(IMAGE_SESSION_ONLY)) helpText(IMAGE_SESSION_NOTE)
                       ),
                       # save controls for admin
                       uiOutput("layout_save_controls")
                )
              )
      ),
      tabItem(tabName = "add_task",
              h3("Neue Aufgabe hinzufügen"),
              uiOutput("admin_add_task_box"),
              uiOutput("admin_edit_task_box"),
              uiOutput("admin_diag_box"),
              uiOutput("admin_rebuild_box")
      ),
      tabItem(tabName = "empty_plan",
              h3("Ungefülltes Wartungsplan herunterladen"),
              uiOutput("empty_plan_box")
      ),
      tabItem(tabName = "all_tasks",
              h3("Alle Aufgaben \u2013 Gesamtübersicht"),
              uiOutput("admin_all_tasks_box")
      ),
      tabItem(tabName = "feedback",
              h3("Feedback / Problem melden"),
              uiOutput("feedback_form_box")
      ),
      tabItem(tabName = "feedback_admin",
              h3("Feedback \u2013 Eingegangene Meldungen"),
              uiOutput("feedback_admin_box")
      ),
      tabItem(tabName = "audit",
              h3(icon("clipboard-list"), " \u00c4nderungsprotokoll (Audit-Trail)"),
              uiOutput("audit_panel")
      ),
      tabItem(tabName = "admin",
              uiOutput("admin_panel")
      )
    )
  ),
  # Startseite: Anmeldung und Kopfzeile im Blau des LabTools-Portals. Alle
  # anderen Bereiche (Seitenleiste, Checkliste, Arbeitsplatz-Farben) bleiben
  # unveraendert. Steht am Ende, damit diese Regeln die aelteren ueberschreiben.
  tags$style(HTML("
    .login-wrapper { background: #ced7e0 !important; }
    .login-left { background: #40668d !important; }
    .login-left .login-foot { border-top-color: rgba(255,255,255,.25) !important; }
    .login-right h3 { color: #00406b !important; }
    .login-right .btn-login { background: #40668d !important; }
    .login-right .btn-login:hover { background: #00406b !important; }
    .login-right .form-control:focus { border-color: #40668d !important; box-shadow: 0 0 0 3px rgba(64,102,141,.18) !important; }
    .login-right .forgot-row a { color: #40668d !important; }
    .pw-field { position: relative; display: block; }
    .pw-field input { padding-right: 40px !important; }
    .pw-eye { position: absolute; right: 6px; top: 50%; transform: translateY(-50%); border: 0; background: none;
              color: #6c757d; padding: 4px 6px; line-height: 1; cursor: pointer; }
    .pw-eye:hover, .pw-eye:focus { color: #40668d; outline: none; }
    .login-card { box-shadow: 0 1px 2px rgba(16,24,40,.04), 0 6px 16px -6px rgba(16,24,40,.1) !important;
                  border: 1px solid rgba(16,24,40,.09); }
    .skin-blue .main-header .navbar, .skin-blue .main-header .logo { background: #40668d !important; }
    .skin-blue .main-header .logo:hover,
    .skin-blue .main-header .navbar .sidebar-toggle:hover { background: #00406b !important; }
  ")),
  # Fusszeile mit Impressum auf allen Seiten -- gleiche Adresse wie in der
  # Peer-Review-App und im LabTools-Portal.
  tags$footer(
    class = "wp-footer",
    tags$a(href = WP_IMPRINT, target = "_blank", rel = "noopener", "Impressum"),
    tags$a(href = WP_PRIVACY, target = "_blank", rel = "noopener", "Datenschutz"),
    tags$span(paste0("\u00a9 ", format(Sys.Date(), "%Y"),
                     " Wartungsplan \u00b7 Universit\u00e4tsinstitut f\u00fcr Klinische ",
                     "Chemie und Laboratoriumsmedizin, Universit\u00e4tsmedizin Oldenburg"))
  )
)

ui <- dashboardPage(header, sidebar, body, title = "Wartungsplan")
ui <- demo_wrap_ui(ui)   # Demo: Anmeldeseite ausblenden

# Run schema setup (table creation/migrations, device seeding, and the
# one-off "force rebuild from template" deletes) exactly ONCE when the R
# process starts -- NOT inside server(), which runs fresh for every new
# browser session. Calling it per-session meant every single login wiped
# and rebuilt every device's task-table row from the hardcoded template,
# silently discarding any admin edits (add/edit/delete task) made since
# the last login by anyone, and re-stamping updated_by/updated_at with
# whichever session happened to trigger the rebuild first.
ensure_schema()
demo_after_schema()      # Demo: fiktive Benutzer, taegliche Beispieldaten

# ----------------------------- SERVER -----------------------------------------
server <- function(input, output, session) {
  
  
  
  # ── Reminder helpers ──────────────────────────────────────────────────────────
  
  # Extract the first HH:MM time found in a task string e.g. "(6:00)" -> "06:00"
  extract_task_time <- function(task_text) {
    m <- regmatches(task_text,
                    regexpr("\\b([01]?[0-9]|2[0-3]):[0-5][0-9]\\b", task_text))
    if (!length(m) || !nzchar(m)) return(NA_character_)
    # normalise to HH:MM
    parts <- strsplit(m, ":")[[1]]
    sprintf("%02d:%02d", as.integer(parts[1]), as.integer(parts[2]))
  }
  
  # Given a task's time string and the current time, return one of:
  #   "overdue"  – window passed (> 60 min ago)
  #   "due_now"  – within ±60 min of the target time
  #   "upcoming" – within the next 120 min
  #   "later"    – more than 120 min away
  #   NA         – no time in task
  classify_task_urgency <- function(task_time_str,
                                    now = Sys.time(),
                                    tz  = "Europe/Berlin") {
    if (is.na(task_time_str)) return(NA_character_)
    today_str <- format(as.POSIXct(now, tz = tz), "%Y-%m-%d")
    target    <- as.POSIXct(paste(today_str, task_time_str),
                            format = "%Y-%m-%d %H:%M", tz = tz)
    diff_min  <- as.numeric(difftime(target, now, units = "mins"))
    if      (diff_min < -60)              "overdue"
    else if (diff_min >= -60 && diff_min <= 60) "due_now"
    else if (diff_min >  60  && diff_min <= 120) "upcoming"
    else                                  "later"
  }
  
  # Is a schedule header due today?
  is_header_due_today <- function(header) {
    # English weekday name, locale-independent (weekdays() is German here)
    today_wd  <- c("Monday", "Tuesday", "Wednesday", "Thursday", "Friday",
                   "Saturday", "Sunday")[as.integer(format(Sys.Date(), "%u"))]
    wd_de_map <- c(Monday="Montag", Tuesday="Dienstag", Wednesday="Mittwoch",
                   Thursday="Donnerstag", Friday="Freitag",
                   Saturday="Samstag", Sunday="Sonntag")
    today_de  <- wd_de_map[[today_wd]]
    
    switch(header,
           "Täglich"                       = TRUE,
           "Täglich (ZL)"                  = TRUE,
           "Täglich (Ablesen zwischen 12:00 und 14:00 Uhr)" = TRUE,
           "Wöchentlich"                   = (today_wd == "Monday"),
           "Wöchentlich (Montag)"          = (today_wd == "Monday"),
           "Wöchentlich (Dienstag)"        = (today_wd == "Tuesday"),
           "Wöchentlich (Mittwoch)"        = (today_wd == "Wednesday"),
           "Wöchentlich (Mittwoch, TD)"    = (today_wd == "Wednesday"),
           "Wöchentlich (Donnerstag)"      = (today_wd == "Thursday"),
           "Wöchentlich (Freitag)"         = (today_wd == "Friday"),
           "Wöchentlich (Freitag, ZL)"     = (today_wd == "Friday"),
           "14-tägig"                      = is_biweekly_monday(),
           "14-tägig (Mittwoch)"           = is_biweekly_wednesday(),
           "Montag und Donnerstag"         = (today_wd %in% c("Monday", "Thursday")),
           "Montag"                        = (today_wd == "Monday"),
           "Dienstag"                      = (today_wd == "Tuesday"),
           "Mittwoch"                      = (today_wd == "Wednesday"),
           "Donnerstag"                    = (today_wd == "Thursday"),
           "Freitag"                       = (today_wd == "Friday"),
           "Samstag"                       = (today_wd == "Saturday"),
           "Sonntag"                       = (today_wd == "Sunday"),
           "Monatlich"                     = is_due_28day_cycle(Sys.Date(), MONTHLY_CYCLE_ANCHOR),
           "Monatlich (Freitag)"           = (today_wd == "Friday" && is_first_workday_of_month()),
           "Monatlich oder alle 2500 Proben" = is_due_28day_cycle(Sys.Date(), MONTHLY_CYCLE_ANCHOR),
           "Quartalsweise"                 = is_first_workday_of_quarter(),
           "Am ersten Dienstag im Monat"   = is_first_weekday_of_month(Sys.Date(), 2L),
           "Am ersten Freitag im Monat"    = is_first_weekday_of_month(Sys.Date(), 5L),
           "Monatlich (Freitag, alle 4 Wochen)"  = is_due_28day_cycle(Sys.Date(), PHADIA_FRIDAY_ANCHOR),
           "Monatlich (Dienstag, alle 4 Wochen)" = is_due_28day_cycle(Sys.Date(), ANALYZER_TUESDAY_ANCHOR),
           "Monatlich (Mittwoch, alle 4 Wochen)" = is_due_28day_cycle(Sys.Date(), COBAS_WEDNESDAY_ANCHOR),
           "Monatlich (Mittwoch, mit Wochenwartung)" = is_due_28day_cycle(Sys.Date(), CS1_MONTHLY_ANCHOR),
           "Monatlich (Donnerstag, mit Wochenwartung)" = is_due_28day_cycle(Sys.Date(), CS2_MONTHLY_ANCHOR),
           "Alle 3 Monate oder alle 7500 Proben" = is_first_workday_of_quarter(),
           "Nach jeder Migration:"         = TRUE,
           FALSE   # Bei Bedarf / Wartung bei Bedarf / unknown -> never auto-flagged
    )
  }
  
  # Same logic as is_header_due_today() but for an arbitrary date `d`. Used by
  # the "Vortagsaufgaben" banner to decide which schedule blocks were actually
  # expected on the previous workday.
  is_header_due_on <- function(header, d) {
    d <- as.Date(d)
    if (is.na(d)) return(FALSE)
    # Locale-independent weekday detection: %u -> 1=Mon..7=Sun. Avoids the
    # weekdays() trap where a German locale returns "Dienstag" and an English
    # name lookup fails with "subscript out of bounds".
    iso  <- as.integer(format(d, "%u"))
    en   <- c("Monday","Tuesday","Wednesday","Thursday","Friday","Saturday","Sunday")
    wd_en <- if (!is.na(iso) && iso >= 1L && iso <= 7L) en[iso] else ""
    
    switch(header,
           "Täglich"                       = TRUE,
           "Täglich (ZL)"                  = TRUE,
           "Täglich (Ablesen zwischen 12:00 und 14:00 Uhr)" = TRUE,
           "Wöchentlich"                   = (wd_en == "Monday"),
           "Wöchentlich (Montag)"          = (wd_en == "Monday"),
           "Wöchentlich (Dienstag)"        = (wd_en == "Tuesday"),
           "Wöchentlich (Mittwoch)"        = (wd_en == "Wednesday"),
           "Wöchentlich (Mittwoch, TD)"    = (wd_en == "Wednesday"),
           "Wöchentlich (Donnerstag)"      = (wd_en == "Thursday"),
           "Wöchentlich (Freitag)"         = (wd_en == "Friday"),
           "Wöchentlich (Freitag, ZL)"     = (wd_en == "Friday"),
           "14-tägig"                      = is_biweekly_monday(d),
           "14-tägig (Mittwoch)"           = is_biweekly_wednesday(d),
           "Montag und Donnerstag"         = (wd_en %in% c("Monday", "Thursday")),
           "Montag"                        = (wd_en == "Monday"),
           "Dienstag"                      = (wd_en == "Tuesday"),
           "Mittwoch"                      = (wd_en == "Wednesday"),
           "Donnerstag"                    = (wd_en == "Thursday"),
           "Freitag"                       = (wd_en == "Friday"),
           "Samstag"                       = (wd_en == "Saturday"),
           "Sonntag"                       = (wd_en == "Sunday"),
           "Monatlich"                     = is_due_28day_cycle(d, MONTHLY_CYCLE_ANCHOR),
           "Monatlich (Freitag)"           = (wd_en == "Friday" && is_first_workday_of_month(d)),
           "Monatlich oder alle 2500 Proben" = is_due_28day_cycle(d, MONTHLY_CYCLE_ANCHOR),
           "Quartalsweise"                 = is_first_workday_of_quarter(d),
           "Am ersten Dienstag im Monat"   = is_first_weekday_of_month(d, 2L),
           "Am ersten Freitag im Monat"    = is_first_weekday_of_month(d, 5L),
           "Monatlich (Freitag, alle 4 Wochen)"  = is_due_28day_cycle(d, PHADIA_FRIDAY_ANCHOR),
           "Monatlich (Dienstag, alle 4 Wochen)" = is_due_28day_cycle(d, ANALYZER_TUESDAY_ANCHOR),
           "Monatlich (Mittwoch, alle 4 Wochen)" = is_due_28day_cycle(d, COBAS_WEDNESDAY_ANCHOR),
           "Monatlich (Mittwoch, mit Wochenwartung)" = is_due_28day_cycle(d, CS1_MONTHLY_ANCHOR),
           "Monatlich (Donnerstag, mit Wochenwartung)" = is_due_28day_cycle(d, CS2_MONTHLY_ANCHOR),
           "Alle 3 Monate oder alle 7500 Proben" = is_first_workday_of_quarter(d),
           "Nach jeder Migration:"         = TRUE,
           FALSE
    )
  }
  
  # Every header text that represents an actual schedule (used to decide,
  # while scanning rv$data top to bottom, whether a header row starts a new
  # schedule section or is just a device sub-grouping label that keeps
  # whatever schedule was active above it). Kept in sync with the switch
  # statements above and with the sched_styles map in the daily task list.
  # SCHEDULE_HEADER_NAMES / SCHEDULE_HEADERS_NO_DUE_DATE: see top level,
  # next to cells_readonly_for_headers().
  
  # Whether a task under `header` is something the user is actually expected
  # to act on for date `d` -- mirrors exactly what the daily checklist shows
  # (see the skip_section logic in the main render loop): a real schedule
  # that's due on `d`, or a non-schedule/always-visible header (device
  # sub-heading, standalone note). "Bei Bedarf"/"Wartung bei Bedarf" never
  # count here, since they have no due date and are shown purely for the
  # user's own judgement, not because they're "open" for today.
  is_task_relevant_on <- function(header, d) {
    if (!nzchar(header)) return(FALSE)
    # O neg-Konserven: no daily task -- only the return date matters
    # (Rueckmeldung: der Block wirkte, als sei er jeden Tag faellig).
    if (is_oneg_task("", header)) return(FALSE)
    if (!(header %in% SCHEDULE_HEADER_NAMES)) return(TRUE)
    if (header %in% SCHEDULE_HEADERS_NO_DUE_DATE) return(FALSE)
    isTRUE(is_header_due_on(header, d))
  }
  
  # ---- Vorzeitig erledigt / Vorschau auf Faelligkeiten -------------------
  # Rueckmeldung aus dem Labor: Wartungen, die ein paar Tage VOR dem Termin
  # gemacht werden (z. B. Optilite am ersten Freitag statt am angezeigten
  # Montag), liessen sich nicht abhaken. Regel: ein Haken an einem Tag E zaehlt
  # fuer den naechsten Faelligkeitstermin D derselben Rubrik, wenn
  #   * E hoechstens EARLY_WINDOW_DAYS Tage vor D liegt,
  #   * die Rubrik an E selbst nicht faellig war und
  #   * zwischen E und D kein weiterer Termin liegt.
  # Gilt in der Tagesliste, bei den ueberfaelligen Aufgaben, in den Zahlen
  # der Startseite und in der Monatsuebersicht.
  EARLY_WINDOW_DAYS <- 7L
  # Rubriken, die jeden Tag faellig sind: kein "vorzeitig", keine Markierung.
  ALWAYS_DUE_HEADERS <- c("Täglich", "Täglich (ZL)",
                          "Täglich (Ablesen zwischen 12:00 und 14:00 Uhr)",
                          "Nach jeder Migration:")
  # Rubriken, an die die Startseite 4 Tage vorher erinnert.
  REMINDER_DAYS <- 4L
  REMINDER_HEADERS <- c("Monatlich", "Monatlich (Freitag)", "Monatlich oder alle 2500 Proben",
                        "Am ersten Dienstag im Monat", "Am ersten Freitag im Monat",
                        "Monatlich (Freitag, alle 4 Wochen)", "Monatlich (Dienstag, alle 4 Wochen)",
                        "Monatlich (Mittwoch, alle 4 Wochen)",
                        "Monatlich (Mittwoch, mit Wochenwartung)", "Monatlich (Donnerstag, mit Wochenwartung)",
                        "Quartalsweise", "Alle 3 Monate oder alle 7500 Proben")

  has_due_dates <- function(header) {
    nzchar(header %||% "") && header %in% SCHEDULE_HEADER_NAMES &&
      !(header %in% ALWAYS_DUE_HEADERS) && !(header %in% SCHEDULE_HEADERS_NO_DUE_DATE)
  }

  # First date in [from, from + n_days] on which `header` is due (NA if none).
  next_due_within <- function(header, from, n_days) {
    from <- as.Date(from)
    for (i in 0:n_days) if (isTRUE(is_header_due_on(header, from + i))) return(from + i)
    as.Date(NA)
  }

  # Early completion of one task row for due date `due`: returns
  # list(date, who) or NULL. `ent` = that row's entries (load_entries_between).
  early_entry_for <- function(header, due, ent) {
    if (!has_due_dates(header) || is.null(ent) || !nrow(ent)) return(NULL)
    due <- as.Date(due)
    ok <- !is.na(ent$date) & ent$date < due & ent$date >= due - EARLY_WINDOW_DAYS &
      startsWith(trimws(as.character(ent$value_text)), "✓")
    ent <- ent[ok, , drop = FALSE]
    if (!nrow(ent)) return(NULL)
    ent <- ent[order(ent$date, decreasing = TRUE), , drop = FALSE]
    for (i in seq_len(nrow(ent))) {
      e <- ent$date[i]
      days <- seq(e, due - 1L, by = "day")
      if (!any(vapply(days, function(x) isTRUE(is_header_due_on(header, x)), logical(1))))
        return(list(date = e, who = as.character(ent$updated_by[i] %||% "")))
    }
    NULL
  }

  # Schedule header governing each row: the nearest header above it if that
  # is a known schedule, otherwise "" (notes, device sub-headings).
  schedule_header_of_rows <- function(df) {
    hdrs <- as.character(df$Header); hdrs[is.na(hdrs)] <- ""
    out <- character(length(hdrs)); cur <- ""
    for (i in seq_along(hdrs)) {
      if (nzchar(hdrs[i])) { cur <- if (hdrs[i] %in% SCHEDULE_HEADER_NAMES) hdrs[i] else ""; next }
      out[i] <- cur
    }
    out
  }

  # Monatsuebersicht: every cell on which a task's schedule is due ->
  # its family ("weekly", "monthly", ... -> light family colour; "due" if
  # the schedule has no family) or "done" (green; also when done early). Rows of daily
  # schedules are not marked (they are due every day).
  due_cells_for_month <- function(df, m, y, status, ent) {
    out <- list()
    if (is.null(df) || !nrow(df)) return(out)
    hdr_of <- schedule_header_of_rows(df)
    month_start <- as.Date(sprintf("%04d-%02d-01", y, m))
    n_days <- 31L - length(calc_invalid_days(y, m))
    dates <- month_start + 0:(n_days - 1L)
    by_row <- if (is.data.frame(ent) && nrow(ent)) split(ent, ent$row_index) else list()
    val_of <- function(r, d) {
      if (!is.data.frame(status) || !nrow(status)) return("")
      v <- status$value_text[status$row_index == r & status$day == d]
      if (length(v)) trimws(as.character(v[1])) else ""
    }
    due_tab <- list()
    for (h in unique(hdr_of[nzchar(hdr_of)])) if (has_due_dates(h))
      due_tab[[h]] <- vapply(dates, function(x) isTRUE(is_header_due_on(h, x)), logical(1))
    for (r in which(nzchar(hdr_of))) {
      dd <- due_tab[[hdr_of[r]]]
      if (is.null(dd)) next
      tk <- as.character(df$Task[r]); if (is.na(tk) || !nzchar(tk)) next
      for (k in which(dd)) {
        v <- val_of(r, k)
        st <- if (startsWith(v, "✓")) "done"
              else if (!nzchar(v) && !is.null(early_entry_for(hdr_of[r], dates[k], by_row[[as.character(r)]]))) "done"
              else { f <- schedule_family(hdr_of[r]); if (is.na(f)) "due" else f }
        out[[paste0(r - 1L, "_", k)]] <- st
      }
    }
    out
  }

  # Start page: "Monatliche Wartung in 3 Tagen (Fr, 06.11.)" per device.
  device_reminders <- function(df, device_id, ent = NULL, expiry = NULL, lamp = NULL) {
    if (is.null(df) || !nrow(df)) return("")
    hdrs <- as.character(df$Header); hdrs[is.na(hdrs)] <- ""
    tsk  <- as.character(df$Task);   tsk[is.na(tsk)] <- ""
    by_row <- if (is.data.frame(ent) && nrow(ent)) {
      e <- ent[ent$device_id == device_id, , drop = FALSE]
      if (nrow(e)) split(e, e$row_index) else list()
    } else list()
    out <- character(0)
    for (h in intersect(unique(hdrs[nzchar(hdrs)]), REMINDER_HEADERS)) {
      nd <- next_due_within(h, Sys.Date(), REMINDER_DAYS)
      if (is.na(nd)) next
      rows <- integer(0)
      for (i in which(hdrs == h)) {
        j <- i + 1L
        while (j <= length(hdrs) && !nzchar(hdrs[j])) { if (nzchar(tsk[j])) rows <- c(rows, j); j <- j + 1L }
      }
      if (!length(rows)) next
      done <- vapply(rows, function(r) {
        e <- by_row[[as.character(r)]]
        !is.null(early_entry_for(h, nd, e)) ||
          (!is.null(e) && any(e$date == nd & startsWith(trimws(as.character(e$value_text)), "✓")))
      }, logical(1))
      if (all(done)) next
      kind <- if (grepl("Quartal|3 Monate", h)) "Quartalswartung" else "Monatliche Wartung"
      n <- as.integer(nd - Sys.Date())
      when <- if (n == 0L) "heute" else if (n == 1L) "morgen" else sprintf("in %d Tagen", n)
      out <- c(out, sprintf("%s %s (%s)", kind, when, format_de_short(nd)))
    }
    # O neg-Konserven: Ruecksendung an das DRK in <= 4 Tagen (oder ueberfaellig)
    if (is.data.frame(expiry) && nrow(expiry)) {
      ex <- expiry[expiry$device_id == device_id, , drop = FALSE]
      for (i in seq_len(nrow(ex))) {
        r <- as.integer(ex$row_index[i])
        if (r < 1 || r > nrow(df)) next
        hdr_above <- { h <- hdrs[seq_len(r)]; h <- h[nzchar(h)]; if (length(h)) tail(h, 1) else "" }
        if (!is_oneg_task(tsk[r], hdr_above)) next
        exp_d <- as.Date(ex$expiry_date[i])
        if (is.na(exp_d) || exp_d < Sys.Date()) next
        ret <- oneg_return_date(exp_d)
        n <- as.integer(ret - Sys.Date())
        # Rueckmeldung: Ruecksendetermin immer auf der Geraetekarte zeigen,
        # nicht erst 4 Tage vorher.
        when <- if (n < 0L) "überfällig" else if (n == 0L) "heute" else if (n == 1L) "morgen" else sprintf("in %d Tagen", n)
        out <- c(out, sprintf("O neg-Konserven – Rücksendung an das DRK: %s (%s)",
                              format_de_short(ret), when))
      }
    }
    # Fotometerlampe (CS 2): naechster Wechsel immer auf der Geraetekarte
    if (is.data.frame(lamp) && nrow(lamp)) {
      lp <- lamp[lamp$device_id == device_id, , drop = FALSE]
      for (i in seq_len(nrow(lp))) {
        r <- as.integer(lp$row_index[i])
        if (r < 1 || r > nrow(df) || !is_lamp_task(device_id, tsk[r])) next
        ch <- as.Date(lp$changed[i]); if (is.na(ch)) next
        nxt <- lamp_next_due(ch)
        out <- c(out, sprintf("Fotometerlampe – nächster Wechsel: %s (%s)",
                              format_de_short(nxt), due_when_text(as.integer(nxt - Sys.Date()))))
      }
    }
    paste(unique(out), collapse = " · ")
  }

  # Row shown on the due date when the task was already done early.
  early_done_row <- function(r, task_text, ea, due_date) {
    tags$div(
      class = "task-item completed", id = paste0("task_row_", r),
      tags$div(class = "task-name", icon("clipboard-check"), " ", task_text,
               tags$span(class = "early-badge", icon("forward"),
                         sprintf(" Vorzeitig erledigt am %s%s", format(ea$date, "%d.%m.%Y"),
                                 if (nzchar(ea$who)) paste0(" (", ea$who, ")") else ""))),
      tags$div(style = "font-size:11px; color:#5f6b7a; margin-top:4px;",
               sprintf("Zählt für den Termin %s. Korrektur bei Bedarf über „Nachtrag“ in der Monatsübersicht.",
                       format_de_short(due_date)))
    )
  }

  # Most recent date <= d on which `header`'s schedule was due. Used to find
  # the last time a (non-today) section should have been completed, so an
  # unfinished task from that date is surfaced no matter how long ago it
  # became due -- not just "yesterday". Returns NA if nothing found within
  # max_lookback days (covers even the quarterly cadence with headroom).
  last_due_on_or_before <- function(header, d, max_lookback = 400L) {
    d <- as.Date(d)
    if (is.na(d) || header %in% SCHEDULE_HEADERS_NO_DUE_DATE) return(as.Date(NA))
    for (i in 0:max_lookback) {
      cand <- d - i
      if (isTRUE(is_header_due_on(header, cand))) return(cand)
    }
    as.Date(NA)
  }
  
  # Human-readable description of WHEN a schedule header is due (frequency +
  # weekday), for the admin "Alle Aufgaben" overview. Returns a short German
  # phrase; unknown/device-grouping headers return "" (caller shows the raw
  # header). Kept in sync with is_header_due_on's switch.
  schedule_when_text <- function(header) {
    switch(header,
           "Täglich"                          = "Täglich",
           "Täglich (ZL)"                     = "Täglich",
           "Täglich (Ablesen zwischen 12:00 und 14:00 Uhr)" = "Täglich (12:00–14:00 Uhr)",
           "Arbeitstäglich"                   = "Jeden Arbeitstag",
           "Montag und Donnerstag"            = "Wöchentlich – Mo & Do",
           "Wöchentlich"                      = "Wöchentlich – Montag",
           "Wöchentlich (Montag)"             = "Wöchentlich – Montag",
           "Wöchentlich (Dienstag)"           = "Wöchentlich – Dienstag",
           "Wöchentlich (Mittwoch)"           = "Wöchentlich – Mittwoch",
           "Wöchentlich (Mittwoch, TD)"       = "Wöchentlich – Mittwoch",
           "Wöchentlich (Donnerstag)"         = "Wöchentlich – Donnerstag",
           "Wöchentlich (Freitag)"            = "Wöchentlich – Freitag",
           "Wöchentlich (Freitag, ZL)"        = "Wöchentlich – Freitag",
           "14-tägig"                         = "Alle 2 Wochen – Montag",
           "14-tägig (Mittwoch)"              = "Alle 2 Wochen – Mittwoch",
           "Monatlich"                        = "Monatlich (alle 4 Wochen)",
           "Monatlich (Freitag)"              = "Monatlich – 1. Freitag",
           "Monatlich (Freitag, alle 4 Wochen)"  = "Alle 4 Wochen – Freitag",
           "Monatlich (Dienstag, alle 4 Wochen)" = "Alle 4 Wochen – Dienstag",
           "Monatlich (Mittwoch, alle 4 Wochen)" = "Alle 4 Wochen – Mittwoch",
           "Monatlich (Mittwoch, mit Wochenwartung)" = "Alle 4 Wochen – Mittwoch (mit Wochenwartung)",
           "Monatlich (Donnerstag, mit Wochenwartung)" = "Alle 4 Wochen – Donnerstag (mit Wochenwartung)",
           "Monatlich oder alle 2500 Proben"  = "Monatlich / alle 2500 Proben",
           "Quartalsweise"                    = "Quartalsweise",
           "Alle 3 Monate oder alle 7500 Proben" = "Alle 3 Monate / 7500 Proben",
           "Am ersten Dienstag im Monat"      = "Erster Dienstag im Monat",
           "Am ersten Freitag im Monat"       = "Erster Freitag im Monat",
           "Bei Bedarf"                       = "Bei Bedarf",
           "Wartung bei Bedarf"               = "Bei Bedarf",
           "Nach jeder Migration:"            = "Nach jeder Migration",
           "Montag"                           = "Wöchentlich – Montag",
           "Dienstag"                         = "Wöchentlich – Dienstag",
           "Mittwoch"                         = "Wöchentlich – Mittwoch",
           "Donnerstag"                       = "Wöchentlich – Donnerstag",
           "Freitag"                          = "Wöchentlich – Freitag",
           "Samstag"                          = "Wöchentlich – Samstag",
           "Sonntag"                          = "Wöchentlich – Sonntag",
           ""
    )
  }
  
  # Next due date for a schedule header (or NA if none / on-demand). Reuses the
  # same anchors/logic as the daily list's "fällig am" badges.
  schedule_next_due <- function(header) {
    if (header %in% SCHEDULE_HEADERS_NO_DUE_DATE) return(as.Date(NA))
    nd <- switch(header,
                 "Monatlich"                        = next_28day_due(Sys.Date(), MONTHLY_CYCLE_ANCHOR),
                 "Monatlich oder alle 2500 Proben"  = next_28day_due(Sys.Date(), MONTHLY_CYCLE_ANCHOR),
                 "Am ersten Dienstag im Monat"      = next_first_weekday_of_month(Sys.Date(), 2L),
                 "Am ersten Freitag im Monat"       = next_first_weekday_of_month(Sys.Date(), 5L),
                 "Monatlich (Freitag, alle 4 Wochen)"  = next_28day_due(Sys.Date(), PHADIA_FRIDAY_ANCHOR),
                 "Monatlich (Dienstag, alle 4 Wochen)" = next_28day_due(Sys.Date(), ANALYZER_TUESDAY_ANCHOR),
                 "Monatlich (Mittwoch, alle 4 Wochen)" = next_28day_due(Sys.Date(), COBAS_WEDNESDAY_ANCHOR),
                 "Monatlich (Mittwoch, mit Wochenwartung)" = next_28day_due(Sys.Date(), CS1_MONTHLY_ANCHOR),
                 "Monatlich (Donnerstag, mit Wochenwartung)" = next_28day_due(Sys.Date(), CS2_MONTHLY_ANCHOR),
                 "14-tägig (Mittwoch)"              = next_biweekly_wednesday(Sys.Date()),
                 "Wöchentlich"                      = next_monday(Sys.Date()),
                 "Wöchentlich (Montag)"             = next_monday(Sys.Date()),
                 "Wöchentlich (Mittwoch)"           = next_wednesday(Sys.Date()),
                 "Wöchentlich (Mittwoch, TD)"       = next_wednesday(Sys.Date()),
                 "Wöchentlich (Donnerstag)"         = next_thursday(Sys.Date()),
                 NA
    )
    if (is.na(nd) || !inherits(nd, "Date")) {
      for (i in 0:400) {
        cand <- Sys.Date() + i
        if (isTRUE(is_header_due_on(header, cand))) return(cand)
      }
      return(as.Date(NA))
    }
    nd
  }
  
  # Build the urgency badge tag shown next to a task name
  urgency_badge <- function(urgency, task_time_str) {
    if (is.na(urgency)) return(NULL)
    cfg <- list(
      due_now  = list(bg = "#d32f2f", icon = "bell",       label = sprintf("Jetzt fällig (%s)", task_time_str)),
      upcoming = list(bg = "#f57c00", icon = "clock",      label = sprintf("Bald fällig (%s)", task_time_str)),
      overdue  = list(bg = "#6d1a1a", icon = "circle-exclamation", label = sprintf("Überfällig (%s)", task_time_str)),
      later    = list(bg = "#1565c0", icon = "hourglass-start",    label = sprintf("Heute (%s)",    task_time_str))
    )
    c <- cfg[[urgency]]
    if (is.null(c)) return(NULL)
    tags$span(
      style = sprintf(
        "display:inline-flex; align-items:center; gap:4px;
       background:%s; color:#fff; border-radius:999px;
       padding:2px 10px; font-size:11px; font-weight:700;
       margin-left:8px; vertical-align:middle;",
        c$bg),
      icon(c$icon), c$label
    )
  }
  
  
  # Task statistics
  # output$task_stats <- renderUI({
  #   req(rv$current_device, rv$data)
  #   today <- as.integer(format(Sys.Date(), "%d"))
  
  #   # Calculate statistics
  #   data_rows <- which(rv$data$Header == "")
  #   total_tasks <- length(data_rows)
  
  #   cs <- rv$table_status %||% data.frame()
  #   done_rows <- unique(cs$row_index[cs$day == today])
  #   completed_tasks <- length(done_rows)
  #   pending_tasks <- total_tasks - completed_tasks
  #   completion_pct <- if (total_tasks > 0) round((completed_tasks / total_tasks) * 100) else 0
  
  # tags$div(
  #   class = "stats-bar",
  #   tags$div(
  #     class = "stat-box",
  #     tags$span(class = "stat-number", total_tasks),
  #     tags$span(class = "stat-label", "Gesamt")
  #   ),
  #   tags$div(
  #     class = "stat-box",
  #     style = "border-color: #00a65a;",
  #     tags$span(class = "stat-number", style = "color: #00a65a;", completed_tasks),
  #     tags$span(class = "stat-label", "Erledigt")
  #   ),
  #   tags$div(
  #     class = "stat-box",
  #     style = "border-color: #dc3545;",
  #     tags$span(class = "stat-number", style = "color: #dc3545;", pending_tasks),
  #     tags$span(class = "stat-label", "Offen")
  #   ),
  #   tags$div(
  #     class = "stat-box",
  #     style = "border-color: #3c8dbc;",
  #     tags$span(class = "stat-number", style = "color: #3c8dbc;", paste0(completion_pct, "%")),
  #     tags$span(class = "stat-label", "Fortschritt")
  #   )
  # )
  # })
  
  rv <- reactiveValues(
    role = "user",
    authed = FALSE,
    user   = NULL,
    user_initials = NULL,
    must_reset = TRUE,
    current_device = NULL,
    current_device_title = NULL,
    data = NULL,
    table_status = data.frame(),
    invalid_days = integer(),
    task_obs_ids = character(0),
    prev_task_obs_ids = character(0),
    tasks_refresh = 0L,
    remarks_rev = 0L,
    info_rev = 0L,      # bumped when an Info / Wartung bei Bedarf note changes
    info_pending_delete = NULL,
    info_pending_edit = NULL,   # bumped when a Bemerkung is saved -> refresh Monatsuebersicht
    # bumped when an entry (tick / reason) is saved in the daily list or the
    # overdue tab. Unlike tasks_refresh it does NOT rebuild the daily list --
    # rebuilding on every tick made fast clicking flicker and slowed the PC.
    entries_rev = 0L,
    pending_remarks = NULL,
    nav_history = character(0),  # stack of previously-visited tabs (for the Zurück button)
    feedback_refresh = 0L,       # bump to re-render the admin feedback inbox
    audit_refresh = 0L,          # bump to re-query the Änderungsprotokoll
    fb_obs = character(0)         # ids of feedback rows we've wired button observers for
  )
  
  # www/uploads: nur noch fuer alte Bildpfade (footer_path); neue Bilder liegen in der DB (1.13.0)
  if (!dir.exists(file.path("www", "uploads"))) dir.create(file.path("www", "uploads"), recursive = TRUE, showWarnings = FALSE)
  
  # ---- Back-button navigation history --------------------------------------
  # Track the sequence of visited tabs so the "Zurück" button can return to
  # the previous one. We push the PREVIOUS tab onto the stack each time the
  # tab changes (ignoring back-navigation itself, flagged via nav_going_back).
  rv$nav_current <- NULL
  rv$nav_going_back <- FALSE
  observeEvent(input$tabs, {
    new_tab <- input$tabs
    prev    <- isolate(rv$nav_current)
    if (isTRUE(isolate(rv$nav_going_back))) {
      # this change was caused by the back button itself -> don't record it
      rv$nav_going_back <- FALSE
    } else if (!is.null(prev) && !identical(prev, new_tab)) {
      rv$nav_history <- c(isolate(rv$nav_history), prev)
    }
    rv$nav_current <- new_tab
  }, ignoreInit = FALSE)
  
  observeEvent(input$nav_back_btn, {
    hist <- isolate(rv$nav_history)
    if (length(hist)) {
      target <- tail(hist, 1)
      rv$nav_history <- head(hist, -1)
    } else {
      # nothing recorded yet -> sensible default: the device hub
      target <- "hub"
    }
    rv$nav_going_back <- TRUE
    updateTabItems(session, "tabs", target)
  })
  
  # Update the is_authed output to respect bypass_auth
  output$is_authed <- reactive({
    rv$authed || bypass_auth  # Allow access if authenticated or bypass is enabled
  })
  
  # Ensure the reactive value is registered
  outputOptions(output, "is_authed", suspendWhenHidden = FALSE)
  
  # --- Login flow ---
  observeEvent(input$login_btn, {
    req(input$login_user)
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    
    role_exists     <- has_column(con, "app_users", "role")
    initials_exists <- has_column(con, "app_users", "initials")
    sql <- paste0(
      "SELECT username, password_hash, must_reset, ",
      if (role_exists) "COALESCE(role,'user')" else "'user'",
      " AS role, ",
      if (initials_exists) "initials" else "NULL",
      " AS initials FROM app_users WHERE username=$1"
    )
    u <- dbGetQuery(con, sql, params = list(input$login_user))
    if (nrow(u) == 0) { showNotification("Unbekannter Benutzer.", type = "error"); return() }
    
    rv$role <- u$role[1]
    rv$user <- u$username[1]
    rv$user_initials <- (u$initials %||% substr(rv$user, 1, 5))[1]
    
    if (isTRUE(u$must_reset[1]) || is.na(u$password_hash[1])) {
      rv$must_reset <- TRUE
      return()
    }
    
    ok <- bcrypt::checkpw(input$login_pass %||% "", u$password_hash[1] %||% "")
    if (!ok) {
      log_event(con, "anmeldung.fehlgeschlagen", entity_type = "benutzer",
                entity_id = input$login_user, who = input$login_user,
                details = "Falsches Passwort",
                session_id = session$token,
                client_ip = session$clientData$url_hostname)
      showNotification("Falsches Passwort.", type = "error"); return()
    }
    
    rv$authed <- TRUE; rv$must_reset <- FALSE
    dbExecute(con, "UPDATE app_users SET last_login = NOW() WHERE username=$1", params = list(rv$user))
    log_event(con, "anmeldung", entity_type = "benutzer", entity_id = rv$user,
              who = rv$user, role = rv$role, session_id = session$token,
              client_ip = session$clientData$url_hostname)
    updateTabItems(session, "tabs", "hub")
    showNotification(sprintf("Willkommen, %s!", rv$user), type = "message")
    show_due_tasks_dialog()
  })
  
  # Predefined security questions (users can also enter a custom one)
  SECURITY_QUESTIONS <- c(
    "Wann (Monat/Jahr) haben Sie in diesem Labor angefangen?" = "start_lab",
    "In welcher Stadt sind Sie geboren?"                       = "birth_city",
    "Wie hieß Ihr erstes Haustier?"                            = "first_pet",
    "Was ist der Mädchenname Ihrer Mutter?"                    = "mother_maiden",
    "Wie hieß Ihre Grundschule?"                               = "primary_school",
    "Eigene Frage definieren …"                                = "__custom__"
  )
  
  output$password_setup_panel <- renderUI({
    if (!isTRUE(rv$must_reset) || is.null(rv$user)) return(NULL)
    box(width = 12, title = "Passwort festlegen", status = "warning", solidHeader = TRUE,
        p("Erstmalige Anmeldung (oder Passwort wurde zurückgesetzt). ",
          "Bitte legen Sie ein Passwort sowie eine Sicherheitsfrage fest. ",
          "Die Sicherheitsfrage benötigen Sie später, falls Sie Ihr Passwort vergessen."),
        passwordInput("new_pass",  "Neues Passwort"),
        passwordInput("new_pass2", "Passwort bestätigen"),
        tags$hr(),
        tags$div(style = "font-weight:600; margin-bottom:6px; color:#003B73;",
                 icon("shield-alt"), " Sicherheitsfrage"),
        selectInput("sec_q_choice", "Frage wählen",
                    choices = SECURITY_QUESTIONS),
        conditionalPanel(
          condition = "input.sec_q_choice == '__custom__'",
          textInput("sec_q_custom", "Eigene Frage",
                    placeholder = "z. B. Wie hieß Ihr erster Lehrer?")
        ),
        textInput("sec_answer", "Ihre Antwort",
                  placeholder = "Antwort merken – wird für Passwort-Reset benötigt"),
        helpText("Hinweis: Groß-/Kleinschreibung und führende/nachfolgende Leerzeichen werden ignoriert."),
        actionButton("set_pass_btn", "Passwort & Sicherheitsfrage speichern",
                     class = "btn btn-primary")
    )
  })
  
  # Helper: normalize a security answer (lowercase, trim, collapse spaces)
  normalize_answer <- function(x) {
    x <- tolower(trimws(x %||% ""))
    gsub("\\s+", " ", x)
  }
  
  observeEvent(input$set_pass_btn, {
    req(input$new_pass, input$new_pass2, rv$user)
    pw_msg <- password_problem(input$new_pass, input$new_pass2)
    if (!is.null(pw_msg)) { showNotification(pw_msg, type = "error"); return() }
    
    # Resolve security question label
    q_key <- input$sec_q_choice %||% ""
    q_label <- if (identical(q_key, "__custom__")) {
      trimws(input$sec_q_custom %||% "")
    } else {
      # Reverse-lookup: SECURITY_QUESTIONS is named vector (label -> key)
      nm <- names(SECURITY_QUESTIONS)[match(q_key, SECURITY_QUESTIONS)]
      if (is.na(nm)) "" else nm
    }
    ans <- normalize_answer(input$sec_answer)
    if (!nzchar(q_label)) {
      showNotification("Bitte wählen Sie eine Sicherheitsfrage oder geben Sie eine eigene ein.",
                       type = "error"); return()
    }
    if (nchar(ans) < 2) {
      showNotification("Bitte geben Sie eine sinnvolle Antwort (min. 2 Zeichen).",
                       type = "error"); return()
    }
    
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    ph    <- bcrypt::hashpw(input$new_pass)
    a_h   <- bcrypt::hashpw(ans)
    dbExecute(con, "
      UPDATE app_users
         SET password_hash = $1,
             must_reset = FALSE,
             last_login = NOW(),
             security_question = $2,
             security_answer_hash = $3
       WHERE username = $4
    ", params = list(ph, q_label, a_h, rv$user))
    
    rv$authed <- TRUE; rv$must_reset <- FALSE
    showNotification("Passwort und Sicherheitsfrage gespeichert. Willkommen!",
                     type = "message")
    updateTabItems(session, "tabs", "hub")
    show_due_tasks_dialog()
  })
  
  # ---- Passwort aendern (angemeldet) ----------------------------------------
  # Aktuelles Passwort + neues Passwort; optional eine (neue) Sicherheitsfrage,
  # damit auch Personen ohne Sicherheitsfrage "Passwort vergessen" nutzen koennen.
  observeEvent(input$change_pw_link, {
    req(rv$authed, rv$user)
    has_q <- tryCatch({
      con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
      q <- DBI::dbGetQuery(con, "SELECT security_question FROM app_users WHERE username = $1",
                           params = list(rv$user))$security_question
      length(q) && !is.na(q[1]) && nzchar(q[1])
    }, error = function(e) TRUE)
    showModal(modalDialog(
      title = tagList(icon("key"), " Passwort ändern"),
      passwordInput("chg_old", "Aktuelles Passwort"),
      passwordInput("chg_new1", sprintf("Neues Passwort (mindestens %d Zeichen)", PASSWORD_MIN_CHARS)),
      passwordInput("chg_new2", "Neues Passwort wiederholen"),
      tags$hr(),
      if (!has_q)
        tags$p(style = "color:#a02218; font-size:13px;", icon("triangle-exclamation"),
               " Sie haben noch keine Sicherheitsfrage. Ohne sie können Sie ein vergessenes ",
               "Passwort nicht selbst zurücksetzen."),
      checkboxInput("chg_set_q", if (has_q) "Sicherheitsfrage neu festlegen" else "Sicherheitsfrage festlegen",
                    value = !has_q),
      conditionalPanel(
        condition = "input.chg_set_q",
        selectInput("chg_q_choice", "Frage wählen", choices = SECURITY_QUESTIONS),
        conditionalPanel(
          condition = "input.chg_q_choice == '__custom__'",
          textInput("chg_q_custom", "Eigene Frage", placeholder = "z. B. Wie hieß Ihr erster Lehrer?")),
        textInput("chg_answer", "Ihre Antwort"),
        helpText("Groß-/Kleinschreibung und Leerzeichen am Anfang/Ende werden ignoriert.")
      ),
      footer = tagList(modalButton("Abbrechen"),
                       actionButton("chg_save", "Speichern", class = "btn btn-primary")),
      easyClose = TRUE))
  })

  observeEvent(input$chg_save, {
    req(rv$authed, rv$user)
    pw_msg <- password_problem(input$chg_new1, input$chg_new2)
    if (!is.null(pw_msg)) { showNotification(pw_msg, type = "error"); return() }
    set_q <- isTRUE(input$chg_set_q)
    q_label <- ""; ans <- ""
    if (set_q) {
      q_key <- input$chg_q_choice %||% ""
      q_label <- if (identical(q_key, "__custom__")) trimws(input$chg_q_custom %||% "") else {
        nm <- names(SECURITY_QUESTIONS)[match(q_key, SECURITY_QUESTIONS)]; if (is.na(nm)) "" else nm
      }
      ans <- normalize_answer(input$chg_answer)
      if (!nzchar(q_label)) {
        showNotification("Bitte wählen Sie eine Sicherheitsfrage oder geben Sie eine eigene ein.",
                         type = "error"); return()
      }
      if (nchar(ans) < 2) {
        showNotification("Bitte geben Sie eine Antwort ein (mindestens 2 Zeichen).", type = "error"); return()
      }
    }
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    h <- DBI::dbGetQuery(con, "SELECT password_hash FROM app_users WHERE username = $1",
                         params = list(rv$user))$password_hash
    ok <- length(h) && !is.na(h[1]) &&
      isTRUE(tryCatch(bcrypt::checkpw(input$chg_old %||% "", h[1]), error = function(e) FALSE))
    if (!ok) { showNotification("Das aktuelle Passwort ist nicht korrekt.", type = "error"); return() }
    set_user_password(con, rv$user, input$chg_new1)
    if (set_q)
      DBI::dbExecute(con, "
        UPDATE app_users SET security_question = $1, security_answer_hash = $2 WHERE username = $3
      ", params = list(q_label, bcrypt::hashpw(ans), rv$user))
    log_event(con, "passwort.geaendert", entity_type = "benutzer", entity_id = rv$user,
              who = rv$user, role = rv$role,
              details = if (set_q) "Passwort und Sicherheitsfrage geändert" else "Passwort geändert",
              session_id = session$token)
    removeModal()
    showNotification(if (set_q) "Passwort und Sicherheitsfrage gespeichert." else "Passwort gespeichert.",
                     type = "message")
  })

  # ---- Passwort vergessen: zweistufiger Dialog mit Sicherheitsfrage ----
  forgot_state <- reactiveValues(user = NULL, question = NULL, fails = 0L)
  
  observeEvent(input$forgot_pw_link, {
    forgot_state$user <- NULL
    forgot_state$question <- NULL
    showModal(modalDialog(
      title = tagList(icon("key"), " Passwort zurücksetzen – Schritt 1/2"),
      tags$p("Geben Sie Ihren Benutzernamen ein. Im nächsten Schritt beantworten Sie ",
             "Ihre persönliche Sicherheitsfrage und legen gleich ein neues Passwort fest."),
      textInput("forgot_user", "Benutzername", placeholder = "z. B. Ihre Initialen"),
      footer = tagList(
        modalButton("Abbrechen"),
        actionButton("forgot_lookup", "Weiter", class = "btn btn-primary")
      ),
      easyClose = TRUE
    ))
  })
  
  observeEvent(input$forgot_lookup, {
    uname <- trimws(input$forgot_user %||% "")
    if (!nzchar(uname)) {
      showNotification("Bitte einen Benutzernamen eingeben.", type = "error"); return()
    }
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    u <- dbGetQuery(con,
                    "SELECT username, security_question FROM app_users WHERE username=$1",
                    params = list(uname))
    if (!nrow(u)) {
      showNotification("Benutzer nicht gefunden.", type = "error"); return()
    }
    if (is.na(u$security_question[1]) || !nzchar(u$security_question[1])) {
      removeModal()
      showModal(modalDialog(
        title = "Keine Sicherheitsfrage hinterlegt",
        tags$p("Für diesen Benutzer wurde noch keine Sicherheitsfrage festgelegt. ",
               "Bitte wenden Sie sich an ", admin_contact_text(), ", ",
               "um Ihr Passwort zurücksetzen zu lassen."),
        footer = modalButton("Schließen"),
        easyClose = TRUE
      ))
      return()
    }
    forgot_state$user <- u$username[1]
    forgot_state$question <- u$security_question[1]
    removeModal()
    showModal(modalDialog(
      title = tagList(icon("shield-alt"), " Passwort zurücksetzen – Schritt 2/2"),
      tags$p(tags$b("Benutzer: "), forgot_state$user),
      tags$p(tags$b("Sicherheitsfrage:")),
      tags$div(style = "background:#f5f9fc; border-left:4px solid #003B73; padding:10px 12px; margin-bottom:14px; border-radius:4px;",
               forgot_state$question),
      textInput("forgot_answer", "Ihre Antwort"),
      helpText("Groß-/Kleinschreibung wird ignoriert."),
      tags$hr(),
      passwordInput("forgot_new1", sprintf("Neues Passwort (mindestens %d Zeichen)", PASSWORD_MIN_CHARS)),
      passwordInput("forgot_new2", "Neues Passwort wiederholen"),
      footer = tagList(
        modalButton("Abbrechen"),
        actionButton("forgot_confirm", "Neues Passwort speichern",
                     class = "btn btn-primary")
      ),
      easyClose = TRUE
    ))
  })
  
  observeEvent(input$forgot_confirm, {
    uname <- forgot_state$user
    if (is.null(uname) || !nzchar(uname)) { removeModal(); return() }
    if (forgot_state$fails >= PASSWORD_RESET_TRIES) {
      showNotification("Zu viele falsche Antworten. Bitte wenden Sie sich an einen Administrator.",
                       type = "error", duration = 10); return()
    }
    ans <- normalize_answer(input$forgot_answer)
    if (!nzchar(ans)) {
      showNotification("Bitte beantworten Sie die Sicherheitsfrage.", type = "error"); return()
    }
    pw_msg <- password_problem(input$forgot_new1, input$forgot_new2)
    if (!is.null(pw_msg)) { showNotification(pw_msg, type = "error"); return() }
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    u <- dbGetQuery(con,
                    "SELECT security_answer_hash FROM app_users WHERE username=$1",
                    params = list(uname))
    if (!nrow(u) || is.na(u$security_answer_hash[1])) {
      showNotification("Sicherheitsfrage konnte nicht überprüft werden.", type = "error"); return()
    }
    ok <- tryCatch(bcrypt::checkpw(ans, u$security_answer_hash[1]),
                   error = function(e) FALSE)
    if (!isTRUE(ok)) {
      forgot_state$fails <- forgot_state$fails + 1L
      log_event(con, "passwort.reset.fehlgeschlagen", entity_type = "benutzer",
                entity_id = uname, who = uname, details = "Falsche Antwort auf die Sicherheitsfrage",
                session_id = session$token)
      showNotification("Antwort ist nicht korrekt.", type = "error"); return()
    }
    set_user_password(con, uname, input$forgot_new1)
    log_event(con, "passwort.zurueckgesetzt", entity_type = "benutzer",
              entity_id = uname, who = uname,
              details = "Über die Sicherheitsfrage neu gesetzt", session_id = session$token)
    forgot_state$user <- NULL
    forgot_state$question <- NULL
    removeModal()
    updateTextInput(session, "login_user", value = uname)
    updateTextInput(session, "login_pass", value = "")
    showNotification(
      sprintf("Neues Passwort für '%s' gespeichert. Sie können sich jetzt damit anmelden.", uname),
      type = "message", duration = 10
    )
  })
  
  # Add a bypass mode for testing purposes
  bypass_auth <- FALSE  # Set to TRUE to skip login, FALSE for normal behavior
  
  # ---- Dynamic sidebar (Admin item visible only to admins) ----
  output$sidebar_menu <- renderMenu({
    items <- list(
      menuItem("Geräte Übersicht",     tabName = "hub",       icon = icon("th-large")),
      # The Checkliste tab is opened by clicking a device card on the hub, so
      # it gets no visible sidebar entry. The item must stay in the menu
      # because updateTabItems(session, "tabs", "checklist") activates it.
      tagAppendAttributes(
        menuItem("Checkliste",         tabName = "checklist", icon = icon("tasks")),
        style = "display:none !important;"
      ),
      menuItem("Feedback / Problem melden", tabName = "feedback", icon = icon("comment-dots"))
    )
    is_admin <- isTRUE(rv$authed) && identical(rv$role, "admin")
    can_edit_layout <- isTRUE(rv$authed) && can_open_layout(rv$user, rv$role)
    if (can_edit_layout) {
      items <- c(items, list(
        menuItem("Kopf-Fuß Zeile ändern", tabName = "layout", icon = icon("images"))
      ))
    }
    if (is_admin) {
      items <- c(items, list(
        menuItem("Neue Aufgabe hinzufügen (Admin)", tabName = "add_task", icon = icon("plus")),
        menuItem("Ungefülltes Wartungsplan herunterladen", tabName = "empty_plan", icon = icon("file-arrow-down")),
        menuItem("Alle Aufgaben sehen", tabName = "all_tasks", icon = icon("list-check")),
        menuItem("Feedback ansehen (Admin)", tabName = "feedback_admin", icon = icon("inbox")),
        menuItem("\u00c4nderungsprotokoll", tabName = "audit", icon = icon("clipboard-list")),
        menuItem("Admin", tabName = "admin", icon = icon("user-shield"))
      ))
    }
    do.call(sidebarMenu, c(list(id = "tabs"), items))
  })
  
  # ---- Navigationsleiste oben (ersetzt die Seitenleiste) ------------------
  # Same pages and permissions as the old sidebar menu (sidebar_menu below,
  # which stays in the page invisibly because updateTabItems() switches
  # pages through it). Keep both lists in sync.
  outputOptions(output, "sidebar_menu", suspendWhenHidden = FALSE)
  output$top_nav <- renderUI({
    req(rv$authed)
    cur <- input$tabs %||% "hub"
    link <- function(tab, ico, label)
      tags$li(tags$a(href = "#", `data-goto` = tab,
                     class = paste("wp-link", if (identical(cur, tab)) "active"),
                     `aria-current` = if (identical(cur, tab)) "page" else NULL,
                     icon(ico), label))
    is_admin <- identical(rv$role, "admin")
    can_edit_layout <- can_open_layout(rv$user, rv$role)
    admin_tabs <- list(
      c("add_task",       "plus",            "Neue Aufgabe hinzuf\u00fcgen"),
      c("empty_plan",     "file-arrow-down", "Ungef\u00fcllten Wartungsplan herunterladen"),
      c("all_tasks",      "list-check",      "Alle Aufgaben sehen"),
      c("feedback_admin", "inbox",           "Feedback ansehen"),
      c("audit",          "clipboard-list",  "\u00c4nderungsprotokoll"),
      c("admin",          "user-shield",     "Benutzerverwaltung"))
    if (can_edit_layout)
      admin_tabs <- c(list(c("layout", "images", "Kopf-/Fu\u00dfzeile \u00e4ndern")),
                      if (is_admin) admin_tabs)
    else if (!is_admin) admin_tabs <- list()
    in_admin <- cur %in% vapply(admin_tabs, `[`, "", 1)
    dev_title <- rv$current_device_title %||% rv$current_device
    tags$div(
      class = "wp-nav-inner",
      tags$ul(class = "wp-links",
        link("hub", "house", "Ger\u00e4te-\u00dcbersicht"),
        if (!is.null(rv$current_device))
          link("checklist", "list-check",
               if (nzchar(dev_title %||% "")) paste0("Checkliste \u2013 ", dev_title) else "Checkliste"),
        link("feedback", "comment-dots", "Feedback / Problem melden"),
        if (length(admin_tabs))
          tags$li(class = "dropdown",
            tags$a(href = "#", class = paste("wp-link dropdown-toggle", if (in_admin) "active"),
                   `data-toggle` = "dropdown", role = "button", `aria-expanded` = "false",
                   icon("gear"), "Verwaltung ", tags$span(class = "caret")),
            tags$ul(class = "dropdown-menu",
              lapply(admin_tabs, function(t)
                tags$li(tags$a(href = "#", `data-goto` = t[1],
                               class = if (identical(cur, t[1])) "active" else NULL,
                               icon(t[2]), t[3])))))
      )
    )
  })
  observeEvent(input$goto, {
    req(rv$authed)
    updateTabItems(session, "tabs", input$goto)
  })

  # ---- Logout button (top-right in header) ----
  output$logout_ui <- renderUI({
    if (!isTRUE(rv$authed)) return(NULL)
    who <- rv$user %||% ""
    tagList(
      tags$span(style = "color:#fff; margin-right:12px;",
                icon("user"), " ", who),
      actionLink(
        "change_pw_link",
        label = tagList(icon("key"), " Passwort ändern"),
        style = "color:#fff; font-weight:600; text-decoration:none; margin-right:14px;"
      ),
      actionLink(
        "logout_btn",
        label = tagList(icon("sign-out-alt"), " Abmelden"),
        style = "color:#fff; font-weight:600; text-decoration:none;"
      )
    )
  })
  
  observeEvent(input$logout_btn, {
    tryCatch({
      con_l <- pg_con(); on.exit(dbDisconnect(con_l), add = TRUE)
      log_event(con_l, "abmeldung", entity_type = "benutzer",
                entity_id = rv$user, who = rv$user, role = rv$role,
                session_id = session$token)
    }, error = function(e) NULL)
    rv$authed        <- FALSE
    rv$must_reset    <- TRUE
    rv$user          <- NULL
    rv$user_initials <- NULL
    rv$role          <- "user"
    rv$current_device <- NULL
    rv$current_device_title <- NULL
    rv$data          <- NULL
    rv$table_status  <- data.frame()
    rv$invalid_days  <- integer()
    updateTextInput(session, "login_user", value = "")
    updateTextInput(session, "login_pass", value = "")
    showNotification("Sie wurden abgemeldet.", type = "message")
    session$reload()
  })
  
  # ---- Admin panel: user management ------------------------------------------
  # Reactive trigger to refresh the user list after add/delete/role/reset actions
  admin_refresh <- reactiveVal(0)
  bump_admin_refresh <- function() admin_refresh(isolate(admin_refresh()) + 1L)
  
  load_app_users_df <- function() {
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    DBI::dbGetQuery(con, "
      SELECT username,
             COALESCE(initials, '')               AS initials,
             COALESCE(role, 'user')               AS role,
             must_reset,
             COALESCE(to_char(last_login, 'YYYY-MM-DD HH24:MI'), '-') AS last_login,
             to_char(created_at, 'YYYY-MM-DD')    AS created_at
      FROM app_users
      ORDER BY username
    ")
  }
  
  output$admin_panel <- renderUI({
    req(rv$authed)
    if (!identical(rv$role, "admin")) {
      return(div(class = "alert alert-danger",
                 "Zugriff verweigert. Nur Administratoren können diese Seite öffnen."))
    }
    fluidRow(
      column(width = 12,
             box(width = 12, title = "Neuen Benutzer anlegen", status = "success", solidHeader = TRUE,
                 fluidRow(
                   column(3, textInput("admin_new_user", "Benutzername (Login)",
                                       placeholder = "z. B. mmus")),
                   column(3, textInput("admin_new_initials", "Initialen",
                                       placeholder = "2-5 Kleinbuchstaben")),
                   column(2, selectInput("admin_new_role", "Rolle",
                                         choices = c("user", "admin"), selected = "user")),
                   column(4,
                          br(),
                          actionButton("admin_add_user", "Benutzer hinzufügen",
                                       class = "btn btn-success", icon = icon("user-plus"))
                   )
                 ),
                 helpText("Der neue Benutzer hat noch kein Passwort und wird beim ersten Login aufgefordert, eines festzulegen.")
             ),
             box(width = 12, title = "Benutzer verwalten", status = "primary", solidHeader = TRUE,
                 tableOutput("admin_users_table"),
                 hr(),
                 fluidRow(
                   column(4, uiOutput("admin_user_select_ui")),
                   column(8,
                          br(),
                          actionButton("admin_toggle_role", "Rolle umschalten (admin/user)",
                                       class = "btn btn-warning", icon = icon("user-shield")),
                          actionButton("admin_reset_pw", "Passwort zurücksetzen",
                                       class = "btn btn-info", icon = icon("key")),
                          actionButton("admin_delete_user", "Benutzer löschen",
                                       class = "btn btn-danger", icon = icon("user-times"))
                   )
                 ),
                 helpText("Hinweis: Sie können Ihren eigenen Account nicht löschen oder degradieren.")
             )
      )
    )
  })
  
  output$admin_users_table <- renderTable({
    req(rv$authed, identical(rv$role, "admin"))
    admin_refresh()  # take a dependency
    df <- load_app_users_df()
    if (!nrow(df)) return(data.frame(Hinweis = "Keine Benutzer vorhanden."))
    data.frame(
      Benutzer    = df$username,
      Initialen   = df$initials,
      Rolle       = df$role,
      `Passwort-Reset nötig` = ifelse(isTRUE(df$must_reset) | df$must_reset == TRUE, "ja", "nein"),
      `Letzter Login` = df$last_login,
      Erstellt    = df$created_at,
      check.names = FALSE,
      stringsAsFactors = FALSE
    )
  }, striped = TRUE, hover = TRUE, bordered = TRUE, spacing = "s", width = "100%")
  
  output$admin_user_select_ui <- renderUI({
    req(rv$authed, identical(rv$role, "admin"))
    admin_refresh()
    df <- load_app_users_df()
    choices <- if (nrow(df)) df$username else character(0)
    selectInput("admin_target_user", "Benutzer auswählen", choices = choices)
  })
  
  # -------------------------- Add user-----------------------------------------
  observeEvent(input$admin_add_user, {
    req(rv$authed, identical(rv$role, "admin"))
    uname <- trimws(input$admin_new_user %||% "")
    inits <- trimws(input$admin_new_initials %||% "")
    rolev <- input$admin_new_role %||% "user"
    if (!nzchar(uname)) {
      showNotification("Benutzername darf nicht leer sein.", type = "error"); return()
    }
    if (!grepl("^[A-Za-z0-9_.-]{2,32}$", uname)) {
      showNotification("Ungültiger Benutzername (2-32 Zeichen, A-Z/0-9/_.-).", type = "error"); return()
    }
    if (nzchar(inits) && !grepl("^[a-z]{2,5}$", inits)) {
      showNotification("Initialen müssen 2-5 Kleinbuchstaben (a-z) sein.", type = "error"); return()
    }
    if (!rolev %in% c("user", "admin")) rolev <- "user"
    if (!nzchar(inits)) inits <- substr(tolower(uname), 1, 5)
    
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    exists <- DBI::dbGetQuery(con, "SELECT 1 FROM app_users WHERE username=$1", params = list(uname))
    if (nrow(exists)) {
      showNotification("Benutzer existiert bereits.", type = "error"); return()
    }
    tryCatch({
      dbExecute(con, "
        INSERT INTO app_users (username, password_hash, must_reset, role, initials)
        VALUES ($1, NULL, TRUE, $2, $3)
      ", params = list(uname, rolev, inits))
      updateTextInput(session, "admin_new_user", value = "")
      updateTextInput(session, "admin_new_initials", value = "")
      updateSelectInput(session, "admin_new_role", selected = "user")
      bump_admin_refresh()
      showNotification(sprintf("Benutzer '%s' wurde angelegt.", uname), type = "message")
    }, error = function(e) {
      showNotification(paste("Fehler beim Anlegen:", conditionMessage(e)), type = "error")
    })
  })
  
  # ---- Delete user (with confirmation)
  observeEvent(input$admin_delete_user, {
    req(rv$authed, identical(rv$role, "admin"))
    target <- input$admin_target_user
    if (is.null(target) || !nzchar(target)) {
      showNotification("Bitte einen Benutzer auswählen.", type = "error"); return()
    }
    if (identical(target, rv$user)) {
      showNotification("Sie können Ihren eigenen Account nicht löschen.", type = "error"); return()
    }
    showModal(modalDialog(
      title = "Benutzer löschen",
      paste0("Möchten Sie den Benutzer '", target, "' wirklich endgültig löschen?"),
      footer = tagList(
        modalButton("Abbrechen"),
        actionButton("admin_delete_confirm", "Löschen", class = "btn btn-danger")
      ),
      easyClose = TRUE
    ))
  })
  
  observeEvent(input$admin_delete_confirm, {
    req(rv$authed, identical(rv$role, "admin"))
    target <- input$admin_target_user
    if (is.null(target) || !nzchar(target) || identical(target, rv$user)) {
      removeModal(); return()
    }
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    tryCatch({
      dbExecute(con, "DELETE FROM app_users WHERE username=$1", params = list(target))
      removeModal()
      bump_admin_refresh()
      showNotification(sprintf("Benutzer '%s' gelöscht.", target), type = "message")
    }, error = function(e) {
      removeModal()
      showNotification(paste("Fehler beim Löschen:", conditionMessage(e)), type = "error")
    })
  })
  
  # ---- Toggle role admin <-> user
  observeEvent(input$admin_toggle_role, {
    req(rv$authed, identical(rv$role, "admin"))
    target <- input$admin_target_user
    if (is.null(target) || !nzchar(target)) {
      showNotification("Bitte einen Benutzer auswählen.", type = "error"); return()
    }
    if (identical(target, rv$user)) {
      showNotification("Sie können Ihre eigene Rolle nicht ändern.", type = "error"); return()
    }
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    cur <- DBI::dbGetQuery(con,
                           "SELECT COALESCE(role,'user') AS role FROM app_users WHERE username=$1",
                           params = list(target))
    if (!nrow(cur)) {
      showNotification("Benutzer nicht gefunden.", type = "error"); return()
    }
    new_role <- if (identical(cur$role[1], "admin")) "user" else "admin"
    dbExecute(con, "UPDATE app_users SET role=$1 WHERE username=$2",
              params = list(new_role, target))
    bump_admin_refresh()
    showNotification(sprintf("Rolle von '%s' ist jetzt '%s'.", target, new_role),
                     type = "message")
  })
  
  # ---- Reset password (force user to set a new one on next login)
  observeEvent(input$admin_reset_pw, {
    req(rv$authed, identical(rv$role, "admin"))
    target <- input$admin_target_user
    if (is.null(target) || !nzchar(target)) {
      showNotification("Bitte einen Benutzer auswählen.", type = "error"); return()
    }
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    force_reset_db(con, target)
    bump_admin_refresh()
    showNotification(sprintf("Passwort für '%s' zurückgesetzt. Beim nächsten Login wird ein neues verlangt.", target),
                     type = "message")
  })
  
  # ---- Overview (hub) header image render ----
  # ---- Hochgeladene Bilder (1.13.0) ----
  # img_rev: nach jedem Hochladen/Entfernen hochzaehlen -> Logo, Vorschauen
  # und Geraete-Infobox zeichnen neu.
  # img_session: nur Demo (IMAGE_SESSION_ONLY) -- Bilder dieser Browser-Sitzung,
  # Schluessel "hub_header" bzw. "dev_<device_id>"; list(data = NULL) = entfernt.
  img_rev <- reactiveVal(0L)
  img_session <- reactiveValues()

  current_logo_src <- function() {
    ov <- img_session[["hub_header"]]
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    l <- tryCatch(load_app_image(con, id = "hub_header"),
                  error = function(e) list(img_path = NULL, img_mime = NULL, img_data = NULL))
    uri <- if (!is.null(ov)) image_data_uri(ov$data, ov$mime) else image_data_uri(l$img_data, l$img_mime)
    # img_path ist relativ zu www/. Fehlt die Datei im App-Ordner (z. B. im
    # Testordner ohne www/), Klinikum-Logo nehmen statt eines kaputten Bildes.
    uri %||% hub_logo_src(l$img_path, www_dir = "www")
  }
  current_device_image_src <- function(did) {
    if (is.null(did) || !nzchar(did)) return(NULL)
    ov <- img_session[[paste0("dev_", did)]]
    if (!is.null(ov)) return(image_data_uri(ov$data, ov$mime))
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    img <- tryCatch(load_device_image(con, did), error = function(e) list())
    device_image_src(img)
  }

  # Gemeinsamer Ablauf fuer Hochladen (fileinfo) und Entfernen (fileinfo = NULL).
  change_image <- function(key, fileinfo, save_db, what) {
    if (!identical(rv$role, "admin")) {
      showNotification("Nur Admins können Bilder ändern.", type = "error"); return(invisible(FALSE))
    }
    up <- NULL
    if (!is.null(fileinfo)) {
      up <- read_upload_image(fileinfo)
      if (!isTRUE(up$ok)) { showNotification(up$msg, type = "error"); return(invisible(FALSE)) }
    }
    if (isTRUE(IMAGE_SESSION_ONLY)) {
      img_session[[key]] <- list(data = up$data, mime = up$mime)
      showNotification(paste(if (is.null(up)) paste(what, "entfernt.") else paste(what, "hochgeladen."),
                             "Demo: nur in Ihrem Browser sichtbar, nicht gespeichert."),
                       type = "message")
    } else {
      con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
      ok <- tryCatch({ save_db(con, up); TRUE }, error = function(e) {
        showNotification(paste("Fehler beim Speichern:", conditionMessage(e)), type = "error")
        FALSE
      })
      if (!ok) return(invisible(FALSE))
      showNotification(if (is.null(up)) paste(what, "entfernt.") else paste(what, "gespeichert."),
                       type = "message")
    }
    img_rev(img_rev() + 1L)
    invisible(TRUE)
  }

  output$hub_header_image <- renderUI({
    img_rev()
    src <- current_logo_src()
    if (is.null(src)) return(NULL)
    tags$div(class = "app-header",
             tags$img(src = src, alt = "Logo"))
  })
  
  # ---- Layout tab: populate device selector choices ----
  observe({
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    devices <- DBI::dbGetQuery(con, "SELECT device_id, label FROM devices ORDER BY device_id")
    devices <- devices[!(devices$device_id %in% RETIRED_DEVICE_IDS), , drop = FALSE]
    if (nrow(devices)) {
      choices <- setNames(devices$device_id, devices$label)
      updateSelectInput(session, "layout_device", choices = choices, selected = devices$device_id[1])
    }
  })
  
  # Provide layout save controls only for admins (for the layout tab)
  output$layout_save_controls <- renderUI({
    if (is.null(rv$role) || rv$role != "admin") {
      div(class = "alert alert-info", "Nur Admins können hier Layout-Metadaten ändern.")
    } else {
      actionButton("save_layout", "Speichern (Admin)", class = "btn btn-primary")
    }
  })
  
  # ---- Save layout (admin-only); Bilder: eigene Upload-Felder (1.13.0) ----
  observeEvent(input$save_layout, {
    req(rv$authed)
    if (is.null(rv$role) || rv$role != "admin") {
      showNotification("Nur Admins können Layouts speichern.", type = "error"); return()
    }
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    who <- rv$user %||% "system"
    if (!is.null(input$layout_device)) {
      did <- input$layout_device
      title <- if (!is.null(input$layout_title) && nzchar(input$layout_title)) input$layout_title else NULL
      footer_text <- if (!is.null(input$layout_footer_text) && nzchar(input$layout_footer_text)) input$layout_footer_text else NULL
      # Note: version and valid_from fields removed as they're not currently used
      save_device_layout(con, did,
                         title = title,
                         footer_text = footer_text,
                         footer_path = NULL,
                         footer_mime = NULL,
                         who = who)
      showNotification("Geräte-Metadaten gespeichert.", type = "message")
    }
  })
  
  # ---- Logo hochladen / Standard-Logo (admin-only, 1.13.0) ----
  output$hub_logo_preview <- renderUI({
    img_rev()
    src <- current_logo_src()
    if (is.null(src)) return(helpText("Kein Logo vorhanden."))
    tags$div(style = "margin-bottom:10px; padding:8px; border:1px solid #e3e6ea; border-radius:6px; background:#fff;",
             tags$img(src = src, alt = "Logo", style = "max-width:100%; max-height:90px;"))
  })

  observeEvent(input$hub_logo_upload, {
    req(rv$authed)
    change_image("hub_header", input$hub_logo_upload, what = "Logo",
                 save_db = function(con, up) {
                   set_app_image_data(con, "hub_header", up$data, up$mime, who = rv$user %||% "system")
                   log_event(con, "bild.logo", entity_type = "bild", entity_id = "hub_header",
                             details = sprintf("Logo hochgeladen (%s, %.0f kB)", up$mime,
                                               nchar(up$data) * 3 / 4 / 1024),
                             who = rv$user, role = rv$role)
                 })
  })

  observeEvent(input$hub_logo_reset, {
    req(rv$authed)
    change_image("hub_header", NULL, what = "Eigenes Logo",
                 save_db = function(con, up) {
                   set_app_image_data(con, "hub_header", NULL, NULL, who = rv$user %||% "system")
                   log_event(con, "bild.logo", entity_type = "bild", entity_id = "hub_header",
                             details = "Standard-Logo wiederhergestellt",
                             who = rv$user, role = rv$role)
                 })
  })

  # ---- Geraetebild hochladen / entfernen (admin-only, 1.13.0) ----
  # Ein Ablauf fuer beide Stellen: Seite "Kopf-/Fusszeile" (layout_device) und
  # die Box "Geraete-Informationen & Bild" des geoeffneten Geraets.
  change_device_image <- function(did, fileinfo) {
    if (is.null(did) || !nzchar(did)) {
      showNotification("Bitte zuerst ein Gerät wählen.", type = "error"); return(invisible(FALSE))
    }
    change_image(paste0("dev_", did), fileinfo, what = "Gerätebild",
                 save_db = function(con, up) {
                   set_device_image(con, did, up$data, up$mime, who = rv$user %||% "system")
                   log_event(con, "bild.geraet", entity_type = "bild", entity_id = did,
                             device_id = did,
                             details = if (is.null(up)) "Gerätebild entfernt" else
                               sprintf("Gerätebild hochgeladen (%s, %.0f kB)", up$mime,
                                       nchar(up$data) * 3 / 4 / 1024),
                             who = rv$user, role = rv$role)
                 })
  }

  output$layout_device_image_preview <- renderUI({
    img_rev()
    did <- input$layout_device
    src <- current_device_image_src(did)
    if (is.null(src)) return(helpText("Für dieses Gerät ist kein Bild hinterlegt."))
    tags$div(class = "device-image-preview", tags$img(src = src, alt = "Gerätebild"))
  })

  observeEvent(input$layout_device_image, {
    req(rv$authed)
    change_device_image(input$layout_device, input$layout_device_image)
  })
  observeEvent(input$layout_device_image_remove, {
    req(rv$authed)
    change_device_image(input$layout_device, NULL)
  })
  observeEvent(input$device_image_upload, {
    req(rv$authed)
    change_device_image(rv$current_device, input$device_image_upload)
  })
  observeEvent(input$device_image_remove, {
    req(rv$authed)
    change_device_image(rv$current_device, NULL)
  })
  
  # ---- Übersicht (hub) ----
  count_open_today <- function(con, device_id, df) {
    if (is.null(df) || !nrow(df)) return(0L)
    today <- Sys.Date()
    hdrs  <- as.character(df$Header)
    tasks <- if ("Task" %in% names(df)) as.character(df$Task) else rep("", nrow(df))
    cur_hdr <- ""
    data_rows <- integer(0)
    for (i in seq_len(nrow(df))) {
      h <- hdrs[i]
      if (nzchar(h)) { cur_hdr <- h; next }
      if (!nzchar(tasks[i])) next
      if (is_task_relevant_on(cur_hdr, today)) data_rows <- c(data_rows, i)
    }
    if (!length(data_rows)) return(0L)
    cur_m <- as.integer(format(today, "%m"))
    cur_y <- as.integer(format(today, "%Y"))
    cs <- load_cell_status(con, device_id, cur_m, cur_y)
    today_day <- as.integer(format(today, "%d"))
    done_rows <- unique(cs$row_index[cs$day == today_day])
    sum(!(data_rows %in% done_rows))
  }
  
  # Same idea but for yesterday's calendar day (handles month/year rollover).
  count_open_yesterday <- function(con, device_id, df) {
    if (is.null(df) || !nrow(df)) return(0L)
    yd    <- Sys.Date() - 1L
    hdrs  <- as.character(df$Header)
    tasks <- if ("Task" %in% names(df)) as.character(df$Task) else rep("", nrow(df))
    cur_hdr <- ""
    data_rows <- integer(0)
    for (i in seq_len(nrow(df))) {
      h <- hdrs[i]
      if (nzchar(h)) { cur_hdr <- h; next }
      if (!nzchar(tasks[i])) next
      if (is_task_relevant_on(cur_hdr, yd)) data_rows <- c(data_rows, i)
    }
    if (!length(data_rows)) return(0L)
    y_d <- as.integer(format(yd, "%d"))
    y_m <- as.integer(format(yd, "%m"))
    y_y <- as.integer(format(yd, "%Y"))
    cs <- load_cell_status(con, device_id, y_m, y_y)
    done_rows <- unique(cs$row_index[cs$day == y_d])
    sum(!(data_rows %in% done_rows))
  }
  
  # Generic counter: how many tasks are relevant on date `d` for this device,
  # and how many of them still have no entry. Returns c(total, open).
  count_tasks_on_date <- function(con, device_id, df, d, cs = NULL, ent = NULL) {
    if (is.null(df) || !nrow(df)) return(c(total = 0L, open = 0L))
    hdrs  <- as.character(df$Header)
    tasks <- if ("Task" %in% names(df)) as.character(df$Task) else rep("", nrow(df))
    cur_hdr <- ""
    data_rows <- integer(0)
    row_hdr   <- character(0)
    for (i in seq_len(nrow(df))) {
      h <- hdrs[i]
      if (nzchar(h)) { cur_hdr <- h; next }
      if (!nzchar(tasks[i])) next
      if (is_task_relevant_on(cur_hdr, d)) { data_rows <- c(data_rows, i); row_hdr <- c(row_hdr, cur_hdr) }
    }
    if (!length(data_rows)) return(c(total = 0L, open = 0L))
    if (is.null(cs)) {
      cs <- load_cell_status(con, device_id,
                             as.integer(format(d, "%m")), as.integer(format(d, "%Y")))
    } else {
      cs <- cs[cs$device_id == device_id &
                 cs$month == as.integer(format(d, "%m")) &
                 cs$year  == as.integer(format(d, "%Y")), , drop = FALSE]
    }
    done_rows <- unique(cs$row_index[cs$day == as.integer(format(d, "%d"))])
    open_rows <- data_rows[!(data_rows %in% done_rows)]
    # done early within the last 7 days -> not open
    if (length(open_rows) && is.data.frame(ent) && nrow(ent)) {
      ent_d <- ent[ent$device_id == device_id, , drop = FALSE]
      if (nrow(ent_d)) {
        by_row <- split(ent_d, ent_d$row_index)
        early <- vapply(open_rows, function(r)
          !is.null(early_entry_for(row_hdr[match(r, data_rows)], d, by_row[[ as.character(r) ]])),
          logical(1))
        open_rows <- open_rows[!early]
      }
    }
    c(total = length(data_rows), open = length(open_rows))
  }
  
  # Build a summary of devices with open tasks for today.
  # Returns a data.frame with columns: device_id, label, open_count,
  # open_count_yesterday.
  # Devices no longer in service. They may still physically exist in the
  # `devices` table if the DELETE in ensure_schema() was blocked by a
  # foreign-key reference to old historical data -- excluding them here
  # too means "Geräte gesamt" / "Geräte betroffen" are correct either way,
  # instead of depending on that delete having actually succeeded.
  RETIRED_DEVICE_IDS <- c("g12", "g13", "g14")
  
  compute_due_today <- function() {
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    for (ad in names(AUTO_WEEKEND_TASKS))
      tryCatch(auto_weekend_fill(con, ad), error = function(e) NULL)
    devs <- DBI::dbGetQuery(con, "SELECT device_id, label FROM devices ORDER BY device_id")
    devs <- devs[!(devs$device_id %in% RETIRED_DEVICE_IDS), , drop = FALSE]
    if (!nrow(devs)) {
      devs$open_count <- integer(0)
      devs$open_count_yesterday <- integer(0)
      devs$total_count <- integer(0)
      devs$total_count_yesterday <- integer(0)
      return(devs)
    }
    yd <- Sys.Date() - 1L
    # Today's and yesterday's entries of ALL devices in one query, instead of
    # two queries per device (~30 round trips per dashboard refresh).
    day_parts <- function(d) as.integer(format(d, c("%Y", "%m", "%d")))
    td <- day_parts(Sys.Date()); ydp <- day_parts(yd)
    cs_all <- tryCatch(DBI::dbGetQuery(con, "
      SELECT device_id, row_index, day, month, year
        FROM device_cell_status
       WHERE (year = $1 AND month = $2 AND day = $3)
          OR (year = $4 AND month = $5 AND day = $6)
    ", params = list(td[1], td[2], td[3], ydp[1], ydp[2], ydp[3])),
    error = function(e) NULL)
    # Entries of the last week, all devices (vorzeitig erledigt + Erinnerungen).
    ent_all <- tryCatch(load_entries_between(con, NULL, yd - EARLY_WINDOW_DAYS, Sys.Date()),
                        error = function(e) NULL)
    expiry_all <- tryCatch(load_task_expiry(con, NULL), error = function(e) NULL)
    lamp_all   <- tryCatch(load_lamp_dates(con), error = function(e) NULL)
    counts <- lapply(seq_len(nrow(devs)), function(i) {
      did <- devs$device_id[i]
      df_tmp <- tryCatch(load_device_table(con, did) %||% create_initial_table(did),
                         error = function(e) NULL)
      zero <- c(total = 0L, open = 0L)
      list(
        today     = tryCatch(count_tasks_on_date(con, did, df_tmp, Sys.Date(), cs_all, ent_all),
                             error = function(e) zero),
        yesterday = tryCatch(count_tasks_on_date(con, did, df_tmp, yd, cs_all, ent_all),
                             error = function(e) zero),
        upcoming  = tryCatch(device_reminders(df_tmp, did, ent_all, expiry_all, lamp_all), error = function(e) "")
      )
    })
    devs$open_count            <- vapply(counts, function(x) as.integer(x$today[["open"]]), integer(1))
    devs$total_count           <- vapply(counts, function(x) as.integer(x$today[["total"]]), integer(1))
    devs$open_count_yesterday  <- vapply(counts, function(x) as.integer(x$yesterday[["open"]]), integer(1))
    devs$total_count_yesterday <- vapply(counts, function(x) as.integer(x$yesterday[["total"]]), integer(1))
    devs$upcoming              <- vapply(counts, function(x) as.character(x$upcoming %||% ""), character(1))
    devs
  }
  
  # Show a friendly modal listing devices with open tasks today.
  # Each device with open tasks gets a button that opens its checklist.
  # `force = TRUE` is used when the user explicitly clicks a dashboard tile:
  # in that case neither the admin-only rule nor today's acknowledgement
  # should suppress the dialog.
  show_due_tasks_dialog <- function(force = FALSE) {
    # This login summary popup (Offene Wartungsaufgaben heute / nach
    # Arbeitsplatz) is for admins only. Regular users just go straight to
    # their checklist without the overview dialog.
    # 1.11.0: nach der Anmeldung nicht mehr automatisch (Rueckmeldung: nicht
    # noetig); nur noch, wenn eine Kachel der Startseite angeklickt wird.
    if (!force) return(invisible(NULL))
    devs <- tryCatch(compute_due_today(), error = function(e) NULL)
    if (is.null(devs) || !nrow(devs)) return(invisible(NULL))
    
    if (is.null(devs$open_count_yesterday))
      devs$open_count_yesterday <- 0L
    open_devs <- devs[devs$open_count > 0 | devs$open_count_yesterday > 0,
                      , drop = FALSE]
    if (!nrow(open_devs)) return(invisible(NULL))
    
    # Fingerprint of exactly what would be shown today; if the user already
    # acknowledged this same set today, skip the popup so it doesn't repeat
    # on every login. A change in the open tasks (new device, higher count)
    # yields a different fingerprint, so it surfaces again.
    fp_src <- paste(sort(paste0(open_devs$device_id, ":", open_devs$open_count,
                                ":", open_devs$open_count_yesterday)),
                    collapse = "|")
    fingerprint <- paste0(Sys.Date(), "#", fp_src)
    already_acked <- tryCatch({
      con_a <- pg_con(); on.exit(dbDisconnect(con_a), add = TRUE)
      ack <- dbGetQuery(con_a,
                        "SELECT fingerprint FROM due_dialog_ack WHERE ack_date = $1",
                        params = list(as.character(Sys.Date())))
      nrow(ack) && identical(ack$fingerprint[1], fingerprint)
    }, error = function(e) FALSE)
    if (isTRUE(already_acked) && !force) return(invisible(NULL))
    rv$due_dialog_fingerprint <- fingerprint
    
    today_str <- to_german_date_str(format(Sys.Date(), "%A, %d.%m.%Y"))
    yesterday_str <- to_german_date_str(format(Sys.Date() - 1L, "%A, %d.%m.%Y"))
    total_open <- sum(open_devs$open_count)
    total_yest <- sum(open_devs$open_count_yesterday)
    
    # Shared CSS for the modal (injected once via the dialog body)
    modal_css <- tags$style(HTML("
      .due-modal .modal-content {
        border: none;
        border-radius: 16px;
        overflow: hidden;
        box-shadow: 0 25px 60px rgba(0,0,0,0.25);
      }
      .due-modal .modal-header,
      .due-modal .modal-footer { display: none; }
      .due-modal .modal-body { padding: 0; }

      .due-hero {
        padding: 26px 28px 22px 28px;
        color: #fff;
        position: relative;
      }
      .due-hero.alert  { background: linear-gradient(135deg, #003B73 0%, #136377 100%); }
      .due-hero.ok     { background: linear-gradient(135deg, #00b894 0%, #00897b 100%); }

      .due-hero .hero-row {
        display: flex; align-items: center; gap: 18px;
      }
      .due-hero .hero-icon {
        width: 54px; height: 54px; border-radius: 14px;
        background: rgba(255,255,255,0.18);
        display: flex; align-items: center; justify-content: center;
        font-size: 26px;
        flex-shrink: 0;
      }
      .due-hero .hero-title {
        font-size: 20px; font-weight: 800; line-height: 1.15; margin: 0;
        color: #fff;
      }
      .due-hero .hero-sub {
        font-size: 12px; opacity: 0.9; letter-spacing: .8px;
        text-transform: uppercase; margin-bottom: 4px;
      }
      .due-hero .hero-stats {
        display: flex; gap: 14px; margin-top: 18px; flex-wrap: wrap;
      }
      .due-hero .hero-pill {
        background: rgba(255,255,255,0.18);
        padding: 8px 14px;
        border-radius: 999px;
        font-size: 13px; font-weight: 600;
      }
      .due-hero .hero-pill b { font-size: 15px; }
      .due-hero .hero-pill-warn {
        background: rgba(255, 193, 7, 0.28);
        border: 1px solid rgba(255, 235, 59, 0.55);
      }

      .due-body { padding: 18px 22px 8px 22px; background: #fafbfc; }
      .due-body .due-list-title {
        font-size: 12px; font-weight: 700; color: #6c757d;
        letter-spacing: 1.2px; text-transform: uppercase; margin: 4px 4px 10px 4px;
      }
      .due-list { max-height: 50vh; overflow-y: auto; padding-right: 4px; }

      .due-ap-group { margin-bottom: 18px; }
      .due-ap-title {
        display: flex; align-items: center; gap: 10px;
        font-size: 13px; font-weight: 800;
        letter-spacing: 1.2px; text-transform: uppercase;
        color: #fff;
        background: linear-gradient(135deg, #003B73 0%, #136377 100%);
        padding: 8px 14px; border-radius: 8px;
        margin: 4px 0 10px 0;
        box-shadow: 0 3px 8px rgba(0,59,115,0.18);
      }
      .due-ap-title .due-ap-icon {
        width: 26px; height: 26px; border-radius: 7px;
        background: rgba(255,255,255,0.18);
        display: inline-flex; align-items: center; justify-content: center;
        font-size: 13px;
      }
      .due-ap-title .due-ap-count {
        margin-left: auto;
        background: rgba(255,255,255,0.22);
        padding: 2px 10px; border-radius: 999px;
        font-size: 11px; font-weight: 700; letter-spacing: .5px;
      }
      .due-card {
        display: flex; align-items: center; justify-content: space-between;
        background: #ffffff;
        border: 1px solid #e9ecef;
        border-left: 4px solid #136377;
        border-radius: 10px;
        padding: 12px 14px;
        margin-bottom: 8px;
        transition: transform .15s ease, box-shadow .2s ease;
      }
      .due-card:hover {
        transform: translateY(-1px);
        box-shadow: 0 6px 14px rgba(0,59,115,0.12);
      }
      .due-card .due-info { display: flex; align-items: center; gap: 12px; min-width: 0; }
      .due-card .due-count {
        background: linear-gradient(135deg, #003B73 0%, #136377 100%);
        color: #fff;
        font-weight: 800;
        min-width: 38px; height: 38px;
        border-radius: 50%;
        display: flex; align-items: center; justify-content: center;
        font-size: 15px;
        box-shadow: 0 3px 8px rgba(0,59,115,0.35);
        flex-shrink: 0;
      }
      .due-card .due-name {
        font-weight: 600; color: #2c3e50; font-size: 14px;
        white-space: nowrap; overflow: hidden; text-overflow: ellipsis;
      }
      .due-card .due-meta {
        font-size: 11px; color: #6c757d;
      }
      .due-card .due-yest-badge {
        display: inline-flex; align-items: center; gap: 4px;
        margin-top: 4px;
        background: #fff8e1;
        color: #8d6e00;
        border: 1px solid #ffe082;
        border-radius: 999px;
        padding: 2px 10px;
        font-size: 11px; font-weight: 700;
      }
      .due-card .btn-open {
        background: #003B73; color: #fff; border: none;
        font-weight: 600; font-size: 12px;
        padding: 8px 14px; border-radius: 8px;
        white-space: nowrap;
      }
      .due-card .btn-open:hover { background: #136377; color:#fff; }

      .due-foot {
        padding: 12px 22px 18px 22px;
        background: #fafbfc;
        display: flex; align-items: center; justify-content: space-between;
        border-top: 1px solid #eef1f4;
      }
      .due-foot .foot-hint { font-size: 12px; color: #6c757d; }
      .due-foot .btn-later {
        background: transparent; border: 1px solid #ced4da;
        color: #495057; font-weight: 600; padding: 8px 16px; border-radius: 8px;
      }
      .due-foot .btn-later:hover { background:#f1f3f5; }
    "))
    
    if (!nrow(open_devs)) {
      showModal(modalDialog(
        size = "m", easyClose = TRUE, footer = NULL,
        class = "due-modal",
        modal_css,
        tags$div(class = "due-hero ok",
                 tags$div(class = "hero-row",
                          tags$div(class = "hero-icon", icon("check")),
                          tags$div(
                            tags$div(class = "hero-sub", today_str),
                            tags$h3(class = "hero-title", "Alles erledigt!")
                          )
                 ),
                 tags$p(style = "margin: 14px 0 0 0; opacity: 0.95;",
                        "Für heute sind keine offenen Wartungsaufgaben vorhanden. ",
                        "Schöner Tag!")
        ),
        tags$div(class = "due-foot",
                 tags$div(class = "foot-hint",
                          icon("info-circle"), " Sie können diese Übersicht später jederzeit öffnen."),
                 modalButton("Schließen") |> tagAppendAttributes(class = "btn-later")
        )
      ))
      return(invisible(NULL))
    }
    
    # ── Arbeitsplatz definitions (mirrors hub_buttons) ──────────────────────
    arbeitsplaetze <- list(
      list(name = "Arbeitsplatz 1 \u2013 H\u00e4matologie",
           icon = "tint",
           devices = c("g7", "g15")),
      list(name = "Arbeitsplatz 2 \u2013 Gerinnung",
           icon = "wave-square",
           devices = c("g1", "g6", "g16", "g11")),
      list(name = "Arbeitsplatz 3 \u2013 Klinische Chemie",
           icon = "flask",
           devices = c("g4", "g5", "g9")),
      list(name = "Arbeitsplatz 4 \u2013 Immunologie / Allergie",
           icon = "shield-alt",
           devices = c("g2", "g8", "g10")),
      list(name = "Arbeitsplatz 5 \u2013 Cobas 8100",
           icon = "vial", 
           devices = c("g3", "g17") 
      )
    )
    
    make_dev_card <- function(did, lbl, cnt, cnt_y = 0L) {
      meta_today <- if (cnt > 0)
        sprintf("%d offene Aufgabe%s heute", cnt, ifelse(cnt == 1, "", "n"))
      else NULL
      meta_yest <- if (isTRUE(cnt_y > 0))
        sprintf("%d offen seit gestern", cnt_y)
      else NULL
      meta <- paste(c(meta_today, meta_yest), collapse = " \u00b7 ")
      tags$div(class = "due-card",
               tags$div(class = "due-info",
                        tags$div(
                          tags$div(class = "due-name", lbl),
                          tags$div(class = "due-meta", meta),
                          if (isTRUE(cnt_y > 0))
                            tags$div(class = "due-yest-badge",
                                     icon("clock-rotate-left"),
                                     sprintf(" Gestern noch %d offen", cnt_y))
                        )
               ),
               actionButton(
                 inputId = paste0("due_open_", did),
                 label   = tagList(icon("arrow-right"), " \u00d6ffnen"),
                 class   = "btn-open"
               )
      )
    }
    
    # Build one section per Arbeitsplatz (only if it has open devices today)
    assigned_ids <- unlist(lapply(arbeitsplaetze, `[[`, "devices"))
    ap_sections <- lapply(arbeitsplaetze, function(ap) {
      sub <- open_devs[open_devs$device_id %in% ap$devices, , drop = FALSE]
      if (!nrow(sub)) return(NULL)
      ord <- match(ap$devices, sub$device_id)
      sub <- sub[ord[!is.na(ord)], , drop = FALSE]
      ap_total <- sum(sub$open_count)
      ap_yest  <- sum(sub$open_count_yesterday)
      cards <- lapply(seq_len(nrow(sub)), function(i)
        make_dev_card(sub$device_id[i], sub$label[i], sub$open_count[i],
                      sub$open_count_yesterday[i]))
      tags$div(class = "due-ap-group",
               tags$div(class = "due-ap-title",
                        tags$span(class = "due-ap-icon", icon(ap$icon)),
                        tags$span(ap$name),
                        tags$span(class = "due-ap-count",
                                  paste0(
                                    sprintf("%d offen", ap_total),
                                    if (ap_yest > 0) sprintf(" \u00b7 %d seit gestern", ap_yest) else ""
                                  ))
               ),
               cards
      )
    })
    
    # Devices with open tasks that aren't mapped to any Arbeitsplatz
    leftover <- open_devs[!(open_devs$device_id %in% assigned_ids), , drop = FALSE]
    if (nrow(leftover)) {
      cards <- lapply(seq_len(nrow(leftover)), function(i)
        make_dev_card(leftover$device_id[i], leftover$label[i],
                      leftover$open_count[i],
                      leftover$open_count_yesterday[i]))
      ap_sections <- c(ap_sections, list(
        tags$div(class = "due-ap-group",
                 tags$div(class = "due-ap-title",
                          tags$span(class = "due-ap-icon", icon("microscope")),
                          tags$span("Weitere Ger\u00e4te"),
                          tags$span(class = "due-ap-count",
                                    sprintf("%d offen", sum(leftover$open_count)))
                 ),
                 cards
        )
      ))
    }
    dev_rows <- Filter(Negate(is.null), ap_sections)
    
    showModal(modalDialog(
      size = "m", easyClose = TRUE, footer = NULL,
      class = "due-modal",
      modal_css,
      tags$div(class = "due-hero alert",
               tags$div(class = "hero-row",
                        tags$div(class = "hero-icon", icon("triangle-exclamation")),
                        tags$div(
                          tags$div(class = "hero-sub", today_str),
                          tags$h3(class = "hero-title", "Offene Wartungsaufgaben heute")
                        )
               ),
               tags$div(class = "hero-stats",
                        tags$div(class = "hero-pill",
                                 tags$b(total_open),
                                 sprintf(" Aufgabe%s offen heute", ifelse(total_open == 1, "", "n"))),
                        tags$div(class = "hero-pill",
                                 tags$b(nrow(open_devs)),
                                 sprintf(" Gerät%s betroffen", ifelse(nrow(open_devs) == 1, "", "e"))),
                        if (isTRUE(total_yest > 0))
                          tags$div(class = "hero-pill hero-pill-warn",
                                   icon("clock-rotate-left"), " ",
                                   tags$b(total_yest),
                                   sprintf(" Aufgabe%s noch offen von gestern",
                                           ifelse(total_yest == 1, "", "n")))
               )
      ),
      tags$div(class = "due-body",
               tags$div(class = "due-list-title",
                        icon("list-check"), " Offene Aufgaben \u2013 nach Arbeitsplatz"),
               tags$div(class = "due-list", dev_rows)
      ),
      tags$div(class = "due-foot",
               tags$div(class = "foot-hint",
                        icon("hand-pointer"),
                        " Klicken Sie auf „Öffnen“, um zur Checkliste zu springen."),
               tags$div(style = "display:flex; gap:8px;",
                        actionButton("due_dialog_ack_btn",
                                     label = tagList(icon("eye"), " Als gelesen markieren"),
                                     class = "btn-later"),
                        modalButton("Später") |> tagAppendAttributes(class = "btn-later")
               )
      )
    ))
  }
  
  # "Als gelesen markieren": remember today's fingerprint so the same open-
  # tasks popup doesn't reappear on every subsequent login today.
  observeEvent(input$due_dialog_ack_btn, {
    fp <- isolate(rv$due_dialog_fingerprint)
    if (nzchar(fp %||% "")) {
      tryCatch({
        con_a <- pg_con(); on.exit(dbDisconnect(con_a), add = TRUE)
        dbExecute(con_a, "
          INSERT INTO due_dialog_ack (ack_date, fingerprint, acked_by)
          VALUES ($1, $2, $3)
          ON CONFLICT (ack_date) DO UPDATE
            SET fingerprint = EXCLUDED.fingerprint,
                acked_by    = EXCLUDED.acked_by,
                acked_at    = NOW()
        ", params = list(as.character(Sys.Date()), fp, isolate(rv$user) %||% ""))
      }, error = function(e) NULL)
    }
    removeModal()
  })
  
  
  output$hub_intro <- renderUI({
    req(rv$authed)
    who <- rv$user %||% ""
    today_str <- format_de_date(Sys.Date())
    tags$div(class = "wp-band",
             tags$div(class = "brand",
                      tags$strong(sprintf("Willkommen, %s!", who)),
                      "Heute ist ", today_str, ". Ger\u00e4t anklicken, um die Tagesaufgaben zu \u00f6ffnen."),
             tags$div(class = "hello",
                      tags$strong("Zentrallabor"), tags$br(), "Wartungsplan aller Ger\u00e4te")
    )
  })

  # Per-device counts for the overview, computed ONCE per refresh and shared
  # by the summary (hub_summary) and the device cards (hub_buttons). Before,
  # both computed everything on their own -- every device's plan and entries
  # were loaded twice on every visit to the overview and after every tick.
  hub_counts <- reactive({
    req(rv$authed)
    rv$tasks_refresh  # reactive dependency: refresh live when any task is toggled
    rv$entries_rev
    tryCatch(compute_due_today(), error = function(e) NULL)
  })
  
  output$hub_summary <- renderUI({
    req(rv$authed)
    devs <- hub_counts()
    if (is.null(devs) || !nrow(devs)) return(NULL)
    if (is.null(devs$total_count))           devs$total_count <- 0L
    if (is.null(devs$open_count_yesterday))  devs$open_count_yesterday <- 0L
    if (is.null(devs$total_count_yesterday)) devs$total_count_yesterday <- 0L
    
    n_total    <- nrow(devs)
    sum_open   <- sum(devs$open_count)
    sum_due    <- sum(devs$total_count)
    sum_done   <- max(0L, sum_due - sum_open)
    n_dev_open <- sum(devs$open_count > 0)
    sum_yest   <- sum(devs$open_count_yesterday)
    n_dev_yest <- sum(devs$open_count_yesterday > 0)
    pct        <- if (sum_due > 0) round(100 * sum_done / sum_due) else 100
    
    open_modal_js <- paste0("Shiny.setInputValue('hub_open_due_modal', ",
                            "Math.random(), {priority:'event'});")
    
    # One key figure as a white card (portal style). Only shades of blue:
    # something open -> filled blue icon, otherwise light blue.
    kpi <- function(alert, ico, num, lbl, hint, clickable = FALSE) {
      tags$div(
        class = paste("wp-card wp-kpi", if (alert) "alert-blue" else "", if (clickable) "clickable" else ""),
        title = if (clickable) "Klicken f\u00fcr die Aufschl\u00fcsselung pro Ger\u00e4t" else NULL,
        onclick = if (clickable) open_modal_js else NULL,
        tags$span(class = "ico", icon(ico)),
        tags$div(style = "min-width:0;",
                 tags$div(class = "num", num),
                 tags$div(class = "lbl", lbl),
                 tags$div(class = "hint", hint))
      )
    }

    tagList(
      tags$div(
        class = "wp-kpis",
        kpi(FALSE, "microscope", n_total, "Ger\u00e4te im Plan",
            sprintf("%d mit Aufgaben heute", sum(devs$total_count > 0))),
        kpi(sum_open > 0, if (sum_open > 0) "list-check" else "check",
            sum_open, "Offen heute",
            if (sum_open > 0)
              sprintf("auf %d Ger\u00e4t%s \u2013 von %d f\u00e4lligen Aufgaben",
                      n_dev_open, if (n_dev_open == 1) "" else "en", sum_due)
            else "Alles erledigt",
            clickable = TRUE),
        kpi(sum_yest > 0, "clock-rotate-left",
            sum_yest, "Offen von gestern",
            if (sum_yest > 0)
              sprintf("%s \u2013 auf %d Ger\u00e4t%s",
                      format_de_date(Sys.Date() - 1L), n_dev_yest,
                      if (n_dev_yest == 1) "" else "en")
            else sprintf("%s war vollst\u00e4ndig", format_de_date(Sys.Date() - 1L)),
            clickable = sum_yest > 0)
      ),
      tags$div(class = "wp-card wp-progress",
               tags$div(class = "head",
                        tags$strong(icon("chart-simple"), " Tagesfortschritt"),
                        tags$span(sprintf("%d von %d erledigt (%d%%)", sum_done, sum_due, pct))),
               tags$div(class = "track",
                        tags$div(class = "fill", style = sprintf("width:%d%%;", pct))))
    )
  })

  output$hub_buttons <- renderUI({
    req(rv$authed)
    counts <- hub_counts()  # also re-renders live when any task is toggled
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    devices <- DBI::dbGetQuery(con, "SELECT device_id, label FROM devices ORDER BY device_id")
    
    # ── Arbeitsplatz definitions ──────────────────────────────────────────────
    # Colours follow the physical lid colours used in the lab, per the
    # colleague's feedback: Hämatologie rot, Gerinnung grün, Klinische Chemie
    # orange, Immunologie/Allergologie braun.
    arbeitsplaetze <- list(
      list(
        name    = "Arbeitsplatz 1 \u2013 H\u00e4matologie",
        icon    = "tint",
        color   = "#c62828",
        bg      = "#fdecea",
        border  = "#c62828",
        devices = c("g7", "g15")
      ),
      list(
        name    = "Arbeitsplatz 2 \u2013 Gerinnung",
        icon    = "wave-square",
        color   = "#2e7d32",
        bg      = "#eef7ee",
        border  = "#2e7d32",
        devices = c("g1", "g6", "g16", "g11")
      ),
      list(
        name    = "Arbeitsplatz 3 \u2013 Klinische Chemie",
        icon    = "flask",
        color   = "#ef6c00",
        bg      = "#fff4e5",
        border  = "#ef6c00",
        devices = c("g4", "g5", "g9")
      ),
      list(
        name    = "Arbeitsplatz 4 \u2013 Immunologie / Allergie",
        icon    = "shield-alt",
        color   = "#6d4c41",
        bg      = "#f5efec",
        border  = "#6d4c41",
        devices = c("g2", "g8", "g10")
      ),
      list(
        name    = "Arbeitsplatz 5 \u2013 Cobas 8100",
        icon    = "vial",
        color   = "#ff9800",
        bg      = "#fff3e0",
        border  = "#ff9800",
        devices = c("g3", "g17")
      )
    )
    
    # ── One device row (portal "tool" style) ──────────────────────────────────
    # actionLink keeps the input id "open_<device>", so the existing
    # observers that open the device keep working.
    make_device_row <- function(did, lbl, open_count, ap, reminder = "") {
      actionLink(
        inputId = paste0("open_", did),
        class   = "wp-tool",
        # CSS variables carry the workstation colour into the row (icon,
        # hover, "offen" pill).
        style   = sprintf("--ap: %s; --ap-bg: %s;", ap$color, ap$bg),
        label   = tagList(
          tags$span(class = "ico", icon("microscope")),
          tags$div(class = "txt",
                   tags$strong(lbl),
                   tags$div(if (open_count > 0)
                     sprintf("%d Aufgabe%s heute offen", open_count, if (open_count == 1) "" else "n")
                     else "Alle heutigen Aufgaben erledigt"),
                   # Vorankuendigung: monatliche/quartalsweise Wartung in <= 4 Tagen
                   if (nzchar(reminder %||% ""))
                     tags$span(class = "wp-soon", icon("calendar-day"), " ", reminder)),
          tags$span(class = paste("wp-pill", if (open_count > 0) "open" else "done"),
                    if (open_count > 0) sprintf("%d offen", open_count) else "erledigt"),
          tags$span(class = "chev", icon("chevron-right"))
        )
      )
    }

    # ── One Arbeitsplatz = one white card ─────────────────────────────────────
    make_ap_section <- function(ap) {
      ap_rows <- devices[devices$device_id %in% ap$devices, , drop = FALSE]
      ord     <- match(ap$devices, ap_rows$device_id)
      ap_rows <- ap_rows[ord[!is.na(ord)], , drop = FALSE]
      if (!nrow(ap_rows)) return(NULL)
      open_of <- function(did) if (!is.null(counts) && did %in% counts$device_id)
        as.integer(counts$open_count[match(did, counts$device_id)]) else 0L
      n_open_ap <- sum(vapply(ap_rows$device_id, open_of, integer(1)))
      tags$div(
        class = "wp-card wp-ap",
        style = sprintf("--ap: %s; --ap-bg: %s;", ap$color, ap$bg),
        tags$div(class = "wp-card-header",
                 tags$span(tags$span(class = "ap-ico", icon(ap$icon)), " ", ap$name),
                 tags$span(class = "sub",
                           sprintf("%d Ger\u00e4t%s%s", nrow(ap_rows),
                                   if (nrow(ap_rows) == 1) "" else "e",
                                   if (n_open_ap > 0) sprintf(" \u00b7 %d offen", n_open_ap) else ""))),
        do.call(tagList, lapply(seq_len(nrow(ap_rows)), function(i)
          make_device_row(ap_rows$device_id[i], ap_rows$label[i], open_of(ap_rows$device_id[i]), ap,
                          reminder = if (!is.null(counts) && "upcoming" %in% names(counts))
                            counts$upcoming[match(ap_rows$device_id[i], counts$device_id)] %||% "" else "")))
      )
    }

    tags$div(class = "wp-ap-grid", lapply(arbeitsplaetze, make_ap_section))
  })



  # observers for each device button
  lapply(1:17, function(i) {
    obs_id <- paste0("open_g", i)
    observeEvent(input[[obs_id]], {
      load_device(paste0("g", i))
    })
    # observers for the post-login "due tasks" dialog buttons
    due_id <- paste0("due_open_g", i)
    observeEvent(input[[due_id]], {
      removeModal()
      updateTabItems(session, "tabs", "checklist")
      load_device(paste0("g", i))
    })
  })
  
  # Reopen the "Offene Aufgaben heute" dialog from the hub summary card.
  observeEvent(input$hub_open_due_modal, {
    req(rv$authed)
    show_due_tasks_dialog(force = TRUE)
  })
  
  # ---- Recent remarks modal --------------------------------------------------
  # Persistent dialog that replaces the old toast notification. Lists each
  # open "NE – Nicht erledigt" entry of the last 14 days with two actions:
  #   * "Zur Aufgabe" – switches to the Tägliche-Aufgaben tab and scrolls to
  #     the relevant row so the user can address the remark in context.
  #   * "Erledigt" – closes the entry (it stays documented in der
  #     Monatsübersicht) and refreshes the modal.
  show_recent_remarks_modal <- function() {
    rr <- rv$pending_remarks
    if (is.null(rr) || !nrow(rr) || is.null(rv$current_device)) {
      removeModal()
      return(invisible(NULL))
    }
    task_lookup <- if (!is.null(rv$data) && "Task" %in% names(rv$data))
      as.character(rv$data$Task) else character(0)
    hdr_lookup  <- if (!is.null(rv$data) && "Header" %in% names(rv$data))
      as.character(rv$data$Header) else character(0)
    
    safe_at <- function(v, i) {
      if (!length(v) || is.na(i) || i < 1 || i > length(v)) return("")
      x <- v[i]
      if (is.na(x)) "" else trimws(x)
    }
    # Schedule block a row belongs to (nearest non-empty Header above it) --
    # gives the user context like "Wöchentlich (Donnerstag)".
    header_above <- function(ri) {
      if (!length(hdr_lookup) || is.na(ri) || ri < 1) return("")
      h <- hdr_lookup[seq_len(min(as.integer(ri), length(hdr_lookup)))]
      h <- h[!is.na(h) & nzchar(trimws(h))]
      if (!length(h)) "" else trimws(tail(h, 1))
    }
    # Readable name for a remark's row. Falls back to the section heading if
    # the row itself carries no task text (e.g. the plan was restructured
    # after the remark was written), so the popup never shows a bare
    # "Aufgabe 18" without any clue what it refers to.
    task_label <- function(ri) {
      t <- safe_at(task_lookup, ri)
      if (nzchar(t)) return(t)
      h <- safe_at(hdr_lookup, ri)
      if (nzchar(h)) return(paste0(h, " \u2013 gesamter Abschnitt"))
      paste0("Aufgabe ", ri, " (Bezeichnung im aktuellen Plan nicht gefunden)")
    }
    
    line_items <- lapply(seq_len(nrow(rr)), function(i) {
      ri   <- rr$row_index[i]
      d    <- as.Date(rr$remark_date[i])
      opt  <- rr$option_code[i] %||% ""
      txt  <- rr$remark_text[i] %||% ""
      usr  <- rr$updated_by[i]  %||% ""
      tname <- task_label(ri)
      sched <- header_above(ri)
      key <- sprintf("%d|%s", as.integer(ri), format(d, "%Y-%m-%d"))
      tags$li(
        style = "margin-bottom:10px; padding:10px 12px; border-radius:8px;
                 background:#fff5f5; border-left:4px solid #d32f2f;
                 list-style:none;",
        tags$div(
          style = "display:flex; align-items:flex-start; gap:10px; flex-wrap:wrap;",
          tags$div(style = "flex:1 1 240px; min-width:0;",
                   tags$div(style = "font-size:11px; color:#7a1f1f; margin-bottom:2px;",
                            tags$span(style = "background:#ffe0e0; padding:1px 6px;
                                       border-radius:4px; font-weight:700;
                                       margin-right:6px;",
                                      format(d, "%d.%m.%Y")),
                            if (nzchar(sched)) tags$span(
                              style = "background:#e3eaf3; color:#003B73; padding:1px 6px;
                                       border-radius:4px; font-weight:700;
                                       margin-right:6px;", sched) else NULL,
                            tags$span(style = "opacity:.7;",
                                      sprintf("Zeile %d", as.integer(ri)))),
                   tags$div(style = "font-weight:700; color:#003B73; font-size:13px;",
                            icon("clipboard-list"), " ", tname),
                   tags$div(style = "font-size:12px; color:#555; margin-top:3px;",
                            if (nzchar(opt)) tags$span(
                              style = "background:#003B73; color:#fff; padding:1px 6px;
                         border-radius:4px; font-weight:700; margin-right:6px;",
                              option_full_label(opt)) else NULL,
                            if (nzchar(txt)) txt else NULL,
                            if (nzchar(usr)) tags$span(style = "opacity:.7; margin-left:6px;",
                                                       paste0("(", usr, ")")) else NULL
                   )
          ),
          tags$div(style = "display:flex; gap:6px; flex-shrink:0;",
                   tags$button(
                     type = "button", class = "btn btn-sm btn-default",
                     onclick = sprintf(
                       "Shiny.setInputValue('jump_to_remark', '%s', {priority:'event'});", key),
                     icon("arrow-right"), " Zur Aufgabe"
                   ),
                   tags$button(
                     type = "button", class = "btn btn-sm btn-default",
                     title = paste0("Blendet diesen Hinweis nur f\u00fcr Sie aus. ",
                                    "Kolleginnen und Kollegen werden weiterhin informiert."),
                     onclick = sprintf(
                       "Shiny.setInputValue('ack_remark', '%s', {priority:'event'});", key),
                     icon("eye-slash"), " Als gelesen markieren"
                   ),
                   tags$button(
                     type = "button", class = "btn btn-sm btn-success",
                     onclick = sprintf(
                       "Shiny.setInputValue('resolve_remark', '%s', {priority:'event'});", key),
                     icon("check"), " Erledigt"
                   )
          )
        )
      )
    })
    
    showModal(modalDialog(
      title = NULL, size = "l", easyClose = TRUE, fade = FALSE,
      footer = tagList(
        tags$span(style = "font-size:12px; color:#6c757d; margin-right:auto;",
                  icon("info-circle"),
                  " \u201eErledigt\u201c schlie\u00dft die Meldung f\u00fcr alle, ",
                  "\u201eAls gelesen markieren\u201c blendet sie nur f\u00fcr Sie aus."),
        modalButton("Sp\u00e4ter")
      ),
      tags$div(
        style = "background: linear-gradient(135deg,#d32f2f 0%,#b71c1c 100%);
                 color:#fff; padding:14px 18px; margin:-15px -15px 12px -15px;
                 border-radius:6px 6px 0 0;",
        tags$div(style = "font-size:18px; font-weight:800;",
                 icon("triangle-exclamation"),
                 " Nicht erledigte Aufgaben \u2013 bitte pr\u00fcfen"),
        tags$div(style = "font-size:12px; opacity:.92; margin-top:2px;",
                 sprintf("%d offene \u201eNicht erledigt\u201c-Meldung%s \u2013 %s",
                         nrow(rr), if (nrow(rr) == 1) "" else "en",
                         rv$current_device_title %||% rv$current_device))
      ),
      tags$ul(style = "margin:0; padding-left:0;", line_items)
    ))
  }
  
  # User clicked "Zur Aufgabe" on a remark – jump to the task in the
  # Tägliche-Aufgaben list.
  observeEvent(input$jump_to_remark, {
    req(rv$current_device, input$jump_to_remark)
    parts <- strsplit(input$jump_to_remark, "|", fixed = TRUE)[[1]]
    if (length(parts) < 1) return()
    ri <- suppressWarnings(as.integer(parts[1]))
    if (is.na(ri)) return()
    removeModal()
    updateTabItems(session, "tabs", "checklist")
    # Switch to the "Tägliche Aufgaben" sub-tab and scroll to the row.
    session$sendCustomMessage("scrollToTaskRow", list(row = ri))
    # The row is only rendered when its schedule is due today. Say so instead
    # of silently doing nothing, and name the section it belongs to.
    task_txt <- if (!is.null(rv$data) && "Task" %in% names(rv$data) &&
                    ri >= 1 && ri <= nrow(rv$data))
      trimws(as.character(rv$data$Task[ri]) %||% "") else ""
    if (!nzchar(task_txt))
      showNotification(
        sprintf(paste0("Diese Meldung geh\u00f6rt zu Zeile %d, die im aktuellen ",
                       "Plan keine Aufgabe mehr enth\u00e4lt. Bitte in der ",
                       "Monats\u00fcbersicht pr\u00fcfen."), ri),
        type = "warning", duration = 10)
  })
  
  # User clicked "Erledigt" – close the remark and refresh the modal.
  observeEvent(input$resolve_remark, {
    req(rv$current_device, input$resolve_remark)
    parts <- strsplit(input$resolve_remark, "|", fixed = TRUE)[[1]]
    if (length(parts) < 2) return()
    ri <- suppressWarnings(as.integer(parts[1]))
    rd <- parts[2]
    if (is.na(ri) || !nzchar(rd)) return()
    ok <- tryCatch({
      con_d <- pg_con(); on.exit(dbDisconnect(con_d), add = TRUE)
      resolve_remark_entry(con_d, rv$current_device, ri, rd,
                           rv$user_initials %||% rv$user)
      TRUE
    }, error = function(e) FALSE)
    if (!ok) {
      showNotification("Bemerkung konnte nicht geschlossen werden.",
                       type = "error", duration = 5)
      return()
    }
    # If the modal popup is open, drop the resolved row from its state and
    # decide whether to re-render or close it.
    had_modal <- !is.null(rv$pending_remarks)
    if (had_modal && nrow(rv$pending_remarks)) {
      keep <- !(rv$pending_remarks$row_index == ri &
                  as.character(rv$pending_remarks$remark_date) == rd)
      rv$pending_remarks <- rv$pending_remarks[keep, , drop = FALSE]
    }
    # Refresh dropdown / today_tasks (depends on rv$tasks_refresh).
    rv$tasks_refresh <- isolate(rv$tasks_refresh) + 1L
    if (had_modal) {
      if (is.null(rv$pending_remarks) || !nrow(rv$pending_remarks)) {
        rv$pending_remarks <- NULL
        removeModal()
        showNotification("Alle Bemerkungen erledigt. Danke!",
                         type = "message", duration = 4)
      } else {
        show_recent_remarks_modal()
      }
    } else {
      showNotification("Bemerkung als erledigt markiert.",
                       type = "message", duration = 3)
    }
  })
  
  # User clicked "Als gelesen markieren" – hide this remark for THIS user
  # only. Colleagues keep getting the reminder until somebody enters the
  # task as erledigt. If the remark is edited later it resurfaces here too.
  observeEvent(input$ack_remark, {
    req(rv$current_device, input$ack_remark)
    parts <- strsplit(input$ack_remark, "|", fixed = TRUE)[[1]]
    if (length(parts) < 2) return()
    ri <- suppressWarnings(as.integer(parts[1]))
    rd <- parts[2]
    if (is.na(ri) || !nzchar(rd)) return()
    who <- rv$user %||% rv$user_initials
    if (is.null(who) || !nzchar(who)) {
      showNotification("Kein Benutzer angemeldet.", type = "error", duration = 5)
      return()
    }
    ok <- tryCatch({
      con_a <- pg_con(); on.exit(dbDisconnect(con_a), add = TRUE)
      ack_remark_for_user(con_a, rv$current_device, ri, rd, who)
      TRUE
    }, error = function(e) FALSE)
    if (!ok) {
      showNotification("Hinweis konnte nicht ausgeblendet werden.",
                       type = "error", duration = 5)
      return()
    }
    had_modal <- !is.null(rv$pending_remarks)
    if (had_modal && nrow(rv$pending_remarks)) {
      keep <- !(rv$pending_remarks$row_index == ri &
                  as.character(rv$pending_remarks$remark_date) == rd)
      rv$pending_remarks <- rv$pending_remarks[keep, , drop = FALSE]
    }
    if (had_modal && (is.null(rv$pending_remarks) || !nrow(rv$pending_remarks))) {
      rv$pending_remarks <- NULL
      removeModal()
    } else if (had_modal) {
      show_recent_remarks_modal()
    }
    showNotification(
      paste0("Als gelesen markiert \u2013 dieser Hinweis wird Ihnen nicht mehr ",
             "angezeigt. Die Aufgabe bleibt f\u00fcr andere weiterhin offen."),
      type = "message", duration = 6)
  })
  
  load_device <- function(did) {
    req(rv$authed)
    rv$data <- NULL
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    
    df <- load_device_table(con, did)
    if (is.null(df)) {
      df <- create_initial_table(did)
      save_device_table(con, did, df, rv$user)
    }
    
    # ensure Task column exists
    if (!"Task" %in% names(df)) df$Task <- ""
    
    cur_m <- as.integer(format(Sys.Date(), "%m"))
    cur_y <- as.integer(format(Sys.Date(), "%Y"))
    status <- load_cell_status(con, did, cur_m, cur_y)
    rv$current_device <- did
    rv$data <- order_cols(df)
    rv$table_status <- status
    # NOTE: rv$task_obs_ids / rv$prev_task_obs_ids are deliberately NOT reset
    # here any more. The per-row observers read rv$current_device when they
    # fire, so they work for every device. Resetting the list made each device
    # opening register a NEW full set of observers on the same input ids
    # while the old ones stayed alive -- after a few devices, a single tick
    # ran several identical observers (each with its own DB writes, reload
    # and list rebuild), which made the app hang more and more over time.
    
    # Load the device title BEFORE the reminder dialog so the popup can name
    # the device it is talking about.
    dl <- load_device_layout(con, did)
    # Without a custom title fall back to the device name (e.g. "Haematologie")
    # instead of the internal ID ("g7"), which users do not know.
    dev_name <- tryCatch(DBI::dbGetQuery(con, "SELECT label FROM devices WHERE device_id = $1",
                                         params = list(did))$label[1],
                         error = function(e) NA_character_)
    rv$current_device_title <- if (nzchar(dl$title %||% "")) dl$title else (dev_name %||% did)
    
    # Remind the user about tasks that a colleague explicitly marked
    # "NE – Nicht erledigt" and that nobody has corrected yet. Documentation
    # codes (WE, FT, Ø, W.e., ne, D, sQ) and plain notes never appear here –
    # they only live in der Monatsübersicht. The reminder returns at every
    # login until the task is entered as erledigt (or closed via "Erledigt").
    tryCatch({
      rr <- load_recent_remarks(con, did, today = Sys.Date(),
                                days_back = 14L, include_today = TRUE,
                                for_user = rv$user %||% rv$user_initials)
      rv$pending_remarks <- if (nrow(rr) > 0) rr else NULL
      if (nrow(rr) > 0) show_recent_remarks_modal()
    }, error = function(e) NULL)
    
    updateTabItems(session, "tabs", "checklist")
    rv$remarks_rev <- isolate(rv$remarks_rev) + 1L   # Monatsuebersicht neu (mit Faelligkeitsfarben)
    
    # Slim device header shown at the top of the checklist page (always visible).
    output$device_info_header_slim <- renderUI({
      req(rv$current_device)
      con2 <- pg_con(); on.exit(dbDisconnect(con2), add = TRUE)
      device_info <- DBI::dbGetQuery(con2, "SELECT label FROM devices WHERE device_id = $1",
                                     params = list(rv$current_device))
      device_label <- if (nrow(device_info) > 0) device_info$label[1] else rv$current_device
      tags$div(
        style = "display:flex; align-items:center; gap:12px;
                 padding:10px 14px; margin-bottom:8px;
                 background: linear-gradient(135deg, #003B73 0%, #136377 100%);
                 color:#fff; border-radius:8px;",
        tags$div(style = "font-size:18px;", icon("microchip")),
        tags$div(style = "font-weight:600; font-size:15px;", device_label), if (FALSE)   # Demo: ohne Geraete-Kennung
        tags$div(style = "margin-left:auto; background:rgba(255,255,255,0.2);
                          padding:4px 10px; border-radius:999px; font-size:12px;
                          font-weight:600; letter-spacing:.5px;",
                 rv$current_device)
      )
    })
    
    # Render the device info area (editable by any authenticated user)
    output$device_info_area <- renderUI({
      req(rv$current_device)
      con2 <- pg_con(); on.exit(dbDisconnect(con2), add = TRUE)
      dl2 <- load_device_layout(con2, rv$current_device)
      
      # Get device label for display
      device_info <- DBI::dbGetQuery(con2, "SELECT label FROM devices WHERE device_id = $1", 
                                     params = list(rv$current_device))
      device_label <- if (nrow(device_info) > 0) device_info$label[1] else rv$current_device
      
      # Load serial numbers for this device
      serials <- load_device_serials(con2, rv$current_device)
      
      is_admin <- identical(rv$role, "admin")
      
      # Build serial number inputs dynamically
      serial_section <- NULL
      if (length(serials) > 0) {
        serial_fields <- lapply(names(serials), function(device_name) {
          input_id <- paste0("sn_", gsub("[^a-z0-9]", "_", tolower(device_name)))
          
          # Safely extract values
          device_data <- serials[[device_name]]
          if (is.list(device_data)) {
            sn_value <- device_data$sn %||% ""
            label_text <- device_data$label %||% device_name
          } else {
            sn_value <- ""
            label_text <- device_name
          }
          
          inp <- textInput(input_id,
                           label = label_text,
                           value = sn_value,
                           placeholder = if (is_admin) "SN eingeben..." else "—")
          if (!is_admin) {
            # Disable input visually + functionally for non-admins
            inp <- shinyjs::disabled(inp)
          }
          tags$div(class = "serial-input-wrapper", inp)
        })
        
        serial_header <- tags$div(
          class = "serial-section-title",
          icon("barcode"),
          " Seriennummern",
          if (!is_admin) {
            tags$span(style = "margin-left:auto; background:#fff3cd; color:#856404;
                              border:1px solid #ffeeba; border-radius:999px;
                              padding:3px 10px; font-size:11px; font-weight:600;",
                      icon("lock"), " Nur Admin")
          }
        )
        
        admin_hint <- if (!is_admin) {
          tags$div(style = "margin-top:8px; font-size:12px; color:#6c757d;
                          background:#f8f9fa; border-left:3px solid #ffc107;
                          padding:8px 12px; border-radius:4px;",
                   icon("info-circle"),
                   " Seriennummern können nur Admins ändern. Bitte wenden Sie sich an ",
                   admin_contact_text(), ".")
        } else NULL
        
        serial_section <- tags$div(
          class = "serial-section",
          serial_header,
          tags$div(class = "serial-grid", do.call(tagList, serial_fields)),
          admin_hint
        )
      }
      
      # Device image preview + upload (1.13.0: hochladen statt www/uploads/)
      img_rev()
      img_src <- current_device_image_src(rv$current_device)
      image_preview <- NULL
      if (!is.null(img_src)) {
        image_preview <- tags$div(
          class = "device-image-preview",
          tags$div(
            style = "color: #6c757d; font-size: 12px; margin-bottom: 10px;",
            icon("image"),
            " Gerätebild"
          ),
          tags$img(src = img_src, alt = "Gerätebild")
        )
      }
      image_upload <- if (is_admin) {
        tags$div(
          style = "margin: 6px 0 14px 0;",
          fileInput("device_image_upload",
                    tagList(icon("upload"), if (is.null(img_src)) " Gerätebild hochladen" else " Gerätebild ersetzen"),
                    accept = c("image/png", "image/jpeg", ".png", ".jpg", ".jpeg"),
                    buttonLabel = "Bild wählen …",
                    placeholder = "PNG oder JPEG, max. 1 MB"),
          if (!is.null(img_src))
            actionButton("device_image_remove", tagList(icon("trash"), " Bild entfernen"),
                         class = "btn btn-default btn-sm"),
          if (isTRUE(IMAGE_SESSION_ONLY)) helpText(IMAGE_SESSION_NOTE)
        )
      } else NULL
      
      # Update timestamp
      timestamp <- NULL
      if (!is.null(dl2$updated_at)) {
        timestamp <- tags$div(
          class = "update-timestamp",
          icon("clock"),
          sprintf(" Letzte Änderung: %s von %s", 
                  format_de_datetime(dl2$updated_at), 
                  dl2$updated_by)
        )
      }
      
      # Main container — entire block is collapsed by default so users see
      # the daily tasks first. Click to expand.
      tags$details(
        class = "device-info-details",
        style = "margin-top: 8px; border: 1px solid #e3e6ea; border-radius: 8px;
                 background: #fafbfc; padding: 10px 14px;",
        tags$summary(
          style = "cursor:pointer; font-size:13px; font-weight:600; color:#495057;
                   display:flex; align-items:center; gap:8px;",
          icon("cogs"),
          "Geräte-Informationen & Bild",
          tags$span(style = "margin-left:auto; font-size:11px; color:#6c757d;
                            font-weight:500;",
                    "(zum Ein-/Ausklappen klicken)")
        ),
        tags$div(
          class = "device-info-container",
          style = "margin-top: 12px;",
          
          # Header
          tags$div(
            class = "device-info-header",
            tags$div(
              class = "device-info-title",
              icon("cogs"),
              " ", device_label
            ),
            tags$div(
              class = "device-info-badge",
              rv$current_device
            )
          ),
          
          # Device image preview
          image_preview,
          image_upload,
          
          # Info text section (kept compact)
          tags$div(
            class = "info-section",
            textAreaInput(
              "device_info_text",
              label = tagList(icon("info-circle"), " Informationen zum Gerät (sichtbar für alle)"),
              value = dl2$footer_text %||% "",
              rows = 2,
              placeholder = "Zusätzliche Informationen, Hinweise, Besonderheiten..."
            )
          ),
          
          # Action buttons
          tags$div(
            class = "action-buttons",
            actionButton(
              "save_device_info",
              tagList(icon("save"), " Speichern"),
              class = "btn btn-primary btn-sm"
            )
          ),
          
          # Timestamp
          timestamp,
          
          # Serial numbers - collapsed at the bottom (admin focus)
          if (!is.null(serial_section)) {
            tags$details(
              style = "margin-top: 18px; border-top: 1px solid #eef1f4; padding-top: 12px;",
              tags$summary(
                style = "cursor:pointer; font-size:12px; font-weight:600;
                         color:#6c757d; text-transform:uppercase; letter-spacing:1px;
                         padding:6px 0; display:flex; align-items:center; gap:8px;",
                icon("barcode"),
                "Seriennummern & Verlauf",
                if (!identical(rv$role, "admin")) {
                  tags$span(style = "background:#fff3cd; color:#856404;
                                    border:1px solid #ffeeba; border-radius:999px;
                                    padding:2px 8px; font-size:10px; font-weight:700;
                                    text-transform:uppercase; letter-spacing:.5px;",
                            icon("lock"), " Nur Admin")
                }
              ),
              tags$div(style = "margin-top: 12px;",
                       serial_section,
                       tags$div(style = "margin-top: 10px;",
                                actionButton(
                                  "view_serial_history",
                                  tagList(icon("history"), " Verlauf anzeigen"),
                                  class = "btn btn-default btn-sm"
                                )
                       )
              )
            )
          }
        )
      )
    })
    # render footer (visual) for this device (below the info box)
    output$device_footer_ui <- renderUI({
      if (!is.null(dl$footer_path) && nzchar(dl$footer_path)) {
        tagList(tags$hr(), tags$div(class = "app-footer", tags$img(src = dl$footer_path, alt = "Geräte-Fuß")))
      } else if (!is.null(dl$footer_text) && nzchar(dl$footer_text)) {
        tagList(tags$hr(), tags$div(class = "app-footer", dl$footer_text))
      } else NULL
    })
  }
  
  # Save device info (editable by any authenticated user)
  observeEvent(input$save_device_info, {
    req(rv$authed, rv$current_device)
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    who <- rv$user %||% "unknown"
    
    # Ensure txt is a single string
    txt <- if (!is.null(input$device_info_text) && length(input$device_info_text) == 1) {
      as.character(input$device_info_text)
    } else {
      ""
    }
    
    # Save footer_text for the device (this is the editable info box)
    save_device_layout(con, rv$current_device, 
                       title = NULL, 
                       footer_text = txt, 
                       footer_path = NULL, 
                       footer_mime = NULL, 
                       who = who,
                       version = NULL, 
                       valid_from = NULL)
    
    # Load serial number definitions for this device
    serial_defs <- load_device_serials(con, rv$current_device)
    
    # Save serial numbers if this device has any AND the current user is an admin.
    # Non-admins can update the info text, but Seriennummern bleiben unverändert.
    is_admin <- identical(rv$role, "admin")
    if (length(serial_defs) > 0 && !is_admin) {
      showNotification(
        "Hinweis: Seriennummern können nur von einem Administrator geändert werden. Geräte-Informationstext wurde gespeichert.",
        type = "warning", duration = 8
      )
    }
    if (length(serial_defs) > 0 && is_admin) {
      # Load old serials for comparison
      old_serials_data <- load_device_serials(con, rv$current_device)
      
      # Collect new serial numbers from inputs
      new_serials <- list()
      validation_errors <- c()
      
      for (device_name in names(serial_defs)) {
        input_id <- paste0("sn_", gsub("[^a-z0-9]", "_", tolower(device_name)))
        new_sn <- as.character(input[[input_id]] %||% "")[1]
        
        # Safely extract definition (may be a list OR a plain string for legacy entries)
        def <- serial_defs[[device_name]]
        if (!is.list(def)) def <- list(label = device_name, sn = as.character(def), pattern = NULL)
        
        # Validate format
        pattern <- def$pattern %||% "^[0-9A-Z]{0,15}$"
        validation <- validate_serial_number(new_sn, pattern, device_name)
        
        if (!validation$valid) {
          validation_errors <- c(validation_errors, validation$message)
        } else {
          new_serials[[device_name]] <- list(
            label = def$label %||% device_name,
            sn = new_sn,
            pattern = pattern
          )
          
          # Log change (also safe-extract old serial)
          old_def <- old_serials_data[[device_name]]
          old_sn <- if (is.list(old_def)) (old_def$sn %||% "") else as.character(old_def %||% "")
          log_serial_change(con, rv$current_device, device_name, old_sn, new_sn, who)
        }
      }
      
      # If there are validation errors, show them and stop
      if (length(validation_errors) > 0) {
        showNotification(
          paste(validation_errors, collapse = "\n"),
          type = "error",
          duration = 10
        )
        return()
      }
      
      # Save the new serials
      save_device_serials(con, rv$current_device, new_serials, who)
      
      # Update table headers with new serial numbers
      if (!is.null(rv$data)) {
        for (i in seq_len(nrow(rv$data))) {
          header <- rv$data$Header[i]
          
          # Check each device name to see if this header matches
          for (device_name in names(new_serials)) {
            # Extract the base name (without serial number)
            base_pattern <- paste0("^", gsub("\\s+", "\\\\s+", device_name))
            
            if (grepl(base_pattern, header)) {
              new_sn <- new_serials[[device_name]]$sn
              if (nzchar(new_sn)) {
                rv$data$Header[i] <- sprintf("%s (SN %s)", device_name, new_sn)
              } else {
                rv$data$Header[i] <- device_name
              }
              break
            }
          }
        }
        
        # Save updated table
        save_device_table(con, rv$current_device, rv$data, who)
        
        # Reload data to ensure consistency
        rv$data <- load_device_table(con, rv$current_device)
        rv$data <- order_cols(rv$data)
      }
    }
    
    # Refresh table display
    rv$remarks_rev <- isolate(rv$remarks_rev) + 1L   # Monatsuebersicht neu (mit Faelligkeitsfarben)
    
    showNotification("Geräteinformationen und Seriennummern gespeichert.", type = "message")
  })
  
  
  # View serial number history
  observeEvent(input$view_serial_history, {
    req(rv$authed, rv$current_device)
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    
    history <- DBI::dbGetQuery(con, "
    SELECT device_name, old_serial, new_serial, changed_by, changed_at
    FROM serial_number_history
    WHERE device_id = $1
    ORDER BY changed_at DESC
    LIMIT 50
  ", params = list(rv$current_device))
    
    if (nrow(history) == 0) {
      showModal(modalDialog(
        title = "Seriennummern-Verlauf",
        "Keine Änderungen gefunden.",
        easyClose = TRUE,
        footer = modalButton("Schließen")
      ))
    } else {
      # Format the history as a table
      history$changed_at <- format(as.POSIXct(history$changed_at, tz = "UTC"), "%d.%m.%Y %H:%M")
      history$old_serial <- ifelse(is.na(history$old_serial) | history$old_serial == "", "(leer)", history$old_serial)
      
      history_table <- tags$table(
        class = "table table-striped",
        tags$thead(
          tags$tr(
            tags$th("Gerät"),
            tags$th("Alte SN"),
            tags$th("Neue SN"),
            tags$th("Geändert von"),
            tags$th("Datum")
          )
        ),
        tags$tbody(
          lapply(seq_len(nrow(history)), function(i) {
            tags$tr(
              tags$td(history$device_name[i]),
              tags$td(history$old_serial[i]),
              tags$td(history$new_serial[i]),
              tags$td(history$changed_by[i]),
              tags$td(history$changed_at[i])
            )
          })
        )
      )
      
      showModal(modalDialog(
        title = paste("Seriennummern-Verlauf für", rv$current_device),
        history_table,
        size = "l",
        easyClose = TRUE,
        footer = modalButton("Schließen")
      ))
    }
  })
  
  observeEvent(input$save_draft, {
    req(rv$data); saveRDS(rv$data, file = "draft_table.rds")
    showNotification("Draft gespeichert (lokal).", type = "message")
  })
  observeEvent(input$load_draft, {
    if (file.exists("draft_table.rds")) {
      rv$data <- readRDS("draft_table.rds")
      if (!"Task" %in% names(rv$data)) rv$data$Task <- ""
      showNotification("Draft geladen (lokal).", type = "message")
      rv$remarks_rev <- isolate(rv$remarks_rev) + 1L
    } else showNotification("Keine lokale Draft-Datei gefunden.", type = "error")
  })
  
  observeEvent(input$save_db, {
    rv$data <- order_cols(rv$data)
    req(rv$data, rv$current_device, rv$user)
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    save_device_table(con, rv$current_device, rv$data, rv$user)
    try(save_status(con, rv$current_device, rv$data, rv$user), silent = TRUE)
    showNotification("In DB gespeichert.", type = "message")
  })
  
  ensure_task_observers <- function(rows) {
    for (r in rows) {
      rid <- as.character(r)
      if (rid %in% rv$task_obs_ids) next
      local({
        rr <- r
        cid <- paste0("task_done_", rr)
        oid <- paste0("task_opt_", rr)
        rmid <- paste0("task_rem_", rr)
        nid  <- paste0("task_nicht_", rr)
        dsid <- paste0("task_lastrepl_save_", rr)
        did  <- paste0("task_lastrepl_", rr)
        
        # when checkbox toggled
        #
        # GUARD against the "wrong initials" bug: these per-row observers are
        # created once, but the checkbox UI is RECREATED on every re-render
        # with value=is_done. When another user has already checked a task,
        # the freshly-rendered pre-checked checkbox fires this observer as if
        # the current viewer had just clicked it -- which previously re-saved
        # the cell with the VIEWER's initials, overwriting the real doer's.
        # ignoreInit only suppresses the first eval at observer-creation, not
        # these re-render events. So before writing, we compare the incoming
        # checkbox value against what's actually stored for this cell today;
        # if it already matches (someone checked it, we're just re-rendering),
        # we do nothing. A genuine human toggle always differs from the
        # stored state, so real clicks still go through.
        observeEvent(input[[cid]], {
          req(rv$current_device, rv$data)
          val <- isTRUE(input[[cid]])
          today <- as.integer(format(Sys.Date(), "%d"))
          who <- rv$user_initials %||% rv$user
          is_admin <- identical(rv$role, "admin")
          
          # What's currently stored for this cell today?
          cur_status  <- isolate(rv$table_status) %||% data.frame()
          stored_val  <- ""
          if (nrow(cur_status)) {
            hit <- cur_status[cur_status$row_index == rr & cur_status$day == today, , drop = FALSE]
            if (nrow(hit)) stored_val <- as.character(hit$value_text[1])
          }
          stored_is_check <- startsWith(trimws(stored_val), "\u2713")
          
          # No-op if the checkbox event merely reflects the already-stored
          # state (i.e. this is a re-render echo, not a real click).
          if (identical(val, stored_is_check)) return()
          # Open the DB connection only now: every list rebuild re-sends all
          # pre-ticked checkboxes, and each of those echoes used to open a
          # connection just to find out that nothing had changed.
          con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
          
          if (val) {
            # If checkbox is checked, put checkmark with username and clear dropdown
            updateSelectInput(session, oid, selected = "")
            cell_val <- paste0("\u2713 (", who, ")")
            upsert_cell(con, rv$current_device, rr, today, cell_val, who)
            # Save a Bemerkung typed just before ticking right away -- the
            # tick rebuilds the list, and text still waiting for the 900 ms
            # auto-save was lost. Lets users note e.g. "positiv"/"negativ"
            # for an erledigte task (Rueckmeldung Drogentest).
            cur_text <- trimws(isolate(input[[rmid]]) %||% "")
            if (nzchar(cur_text))
              tryCatch(upsert_remark(con, rv$current_device, rr, Sys.Date(),
                                     cur_text, "", who),
                       error = function(e) NULL)
            
          } else {
            # delete only if present
            delete_cell_if_owner(con, rv$current_device, rr, today, who, is_admin)
          }
          # Simple update without complex reactive dependencies
          rv$table_status <- load_cell_status_current(con, rv$current_device)
          rv$entries_rev <- isolate(rv$entries_rev) + 1L  # no list rebuild
        }, ignoreInit = TRUE)
        
        # when select input changed -> uncheck checkbox and put abbreviation only
        observeEvent(input[[oid]], {
          req(rv$current_device, rv$data)
          sel <- input[[oid]]
          if (is.null(sel) || sel == "") return()  # Ignore empty selection
          
          # Extract abbreviation from full text (part before first space/paren).
          abbrev <- sub("^([A-Za-z.øØ]+).*", "\\1", sel)
          
          # GUARD (same re-render echo problem as the checkbox above): the
          # dropdown is recreated with selected=selected_opt on every render,
          # which re-fires this observer and would re-stamp the option with
          # the current viewer's initials. Skip if the incoming selection
          # already matches what's stored for this cell today.
          cur_status <- isolate(rv$table_status) %||% data.frame()
          stored_val <- ""
          if (nrow(cur_status)) {
            hit <- cur_status[cur_status$row_index == rr &
                                cur_status$day == as.integer(format(Sys.Date(), "%d")), , drop = FALSE]
            if (nrow(hit)) stored_val <- trimws(as.character(hit$value_text[1]))
          }
          if (identical(stored_val, abbrev)) return()
          
          # Uncheck the checkbox when dropdown is selected
          updateCheckboxInput(session, cid, value = FALSE)
          
          con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
          today <- as.integer(format(Sys.Date(), "%d"))
          who <- rv$user_initials %||% rv$user
          
          upsert_cell(con, rv$current_device, rr, today, abbrev, who)
          
          # Persist the option code alongside any current remark text so
          # tomorrow's banner can show "[abbrev] reason".
          cur_text <- isolate(input[[rmid]]) %||% ""
          tryCatch(
            upsert_remark(con, rv$current_device, rr, Sys.Date(),
                          cur_text, abbrev, who),
            error = function(e) NULL
          )
          # NE picked from the dropdown = the task is openly unfinished ->
          # (re-)open it so it keeps appearing at every login. All other
          # codes are documentation only and were already closed by
          # upsert_cell().
          if (identical(abbrev, "NE"))
            tryCatch(reopen_ne_remark(con, rv$current_device, rr, Sys.Date()),
                     error = function(e) NULL)
          
          # Simple update without complex reactive dependencies
          rv$table_status <- load_cell_status_current(con, rv$current_device)
          rv$entries_rev <- isolate(rv$entries_rev) + 1L  # no list rebuild
        }, ignoreInit = TRUE)
        
        # Remark field auto-saves ~900ms after the user stops typing, same
        # as the Erledigt checkbox -- no separate "Speichern" click needed.
        # This part stays silent (no toast): typing naturally has pauses
        # longer than 900ms, and a toast on every pause would fire many
        # times while composing one remark.
        rem_debounced <- debounce(reactive(input[[rmid]]), 900)
        rem_save <- function(txt) {
          req(rv$current_device, rv$data)
          who <- rv$user_initials %||% rv$user
          sel <- isolate(input[[oid]]) %||% ""
          opt <- if (nzchar(sel)) sub("^([A-Za-z.øØ]+).*", "\\1", sel) else ""
          tryCatch({
            con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
            upsert_remark(con, rv$current_device, rr, Sys.Date(), txt, opt, who,
                          keep_option = TRUE)
            rv$remarks_rev <- isolate(rv$remarks_rev) + 1L
            TRUE
          }, error = function(e) FALSE)
        }
        observeEvent(rem_debounced(), {
          rem_save(rem_debounced() %||% "")
        }, ignoreInit = TRUE)
        
        # The confirmation toast fires once, when the user actually leaves
        # the field (blur) -- not on every debounced save while typing.
        observeEvent(input[[paste0(rmid, "_blur")]], {
          ok <- rem_save(isolate(input[[rmid]]) %||% "")
          if (isTRUE(ok)) {
            showNotification(
              "Ihre Eingabe wurde automatisch gespeichert.",
              id = paste0("save_notif_", rr),
              type = "message", duration = 60
            )
          }
        }, ignoreInit = TRUE)
        
        # "Nicht erledigt" button: marks the cell as NE, unchecks Erledigt,
        # and focuses the Bemerkung textbox so the user can type the reason.
        # "Nicht erledigt" only opens the reason dropdown (done in the
        # browser, see wpSetTaskState). Nothing is saved yet -- the entry is
        # written as soon as a reason is chosen (observer on the dropdown).
        # Before, the button saved "NE" immediately and pre-selected it, so
        # the prompt "Bitte auswaehlen, warum ..." was never visible.
        # Here: untick "Erledigt" (the observer above then removes the tick)
        # and put the focus on the reason dropdown.
        observeEvent(input[[nid]], {
          req(rv$current_device, rv$data)
          if (isTRUE(isolate(input[[cid]])))
            updateCheckboxInput(session, cid, value = FALSE)
          session$sendCustomMessage("focusTaskRemark", list(id = oid))
        }, ignoreInit = TRUE)
        
        # "Zuletzt getauscht am": save the chosen date for this task row.
        # COBAS Pro I/II electrode rows must always be a Wednesday (shifted
        # past public holidays); snap and inform the user when needed.
        # O neg-Konserven: Verfallsdatum speichern
        observeEvent(input[[paste0("task_expiry_save_", rr)]], {
          req(rv$current_device)
          who <- rv$user_initials %||% rv$user
          d   <- input[[paste0("task_expiry_", rr)]]
          ok <- tryCatch({
            con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
            save_task_expiry(con, rv$current_device, rr, d, who)
            TRUE
          }, error = function(e) { showNotification(paste("Speichern fehlgeschlagen:", conditionMessage(e)),
                                                    type = "error"); FALSE })
          if (isTRUE(ok)) {
            showNotification(
              if (is.null(d) || length(d) == 0 || is.na(d)) "Verfallsdatum gelöscht."
              else sprintf("Gespeichert: Rücksendung an das DRK am %s.",
                           format(oneg_return_date(d), "%d.%m.%Y")),
              type = "message", duration = 6)
            rv$tasks_refresh <- isolate(rv$tasks_refresh) + 1L
          }
        }, ignoreInit = TRUE)

        # Fotometerlampe (CS 2): Datum des letzten Wechsels speichern
        observeEvent(input[[paste0("task_lamp_save_", rr)]], {
          req(rv$current_device)
          who <- rv$user_initials %||% rv$user
          d   <- input[[paste0("task_lamp_", rr)]]
          if (!is.null(d) && length(d) && !is.na(d) && as.Date(d) > Sys.Date()) {
            showNotification("Das Datum darf nicht in der Zukunft liegen.", type = "warning")
            return()
          }
          ok <- tryCatch({
            con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
            save_lamp_change(con, rv$current_device, rr, d, who)
            TRUE
          }, error = function(e) { showNotification(paste("Speichern fehlgeschlagen:", conditionMessage(e)),
                                                    type = "error"); FALSE })
          if (isTRUE(ok)) {
            showNotification(
              if (is.null(d) || length(d) == 0 || is.na(d)) "Datum gelöscht."
              else sprintf("Gespeichert: nächster Lampenwechsel am %s.",
                           format(lamp_next_due(d), "%d.%m.%Y")),
              type = "message", duration = 6)
            rv$tasks_refresh <- isolate(rv$tasks_refresh) + 1L
          }
        }, ignoreInit = TRUE)

        observeEvent(input[[dsid]], {
          req(rv$current_device)
          who <- rv$user_initials %||% rv$user
          d   <- input[[did]]
          
          # 1.11.1: das eingegebene Datum wird unveraendert gespeichert.
          # Vorher wurde es bei COBAS Pro I/II auf den naechsten Mittwoch
          # verschoben (Tausch am So 22.11. -> gespeichert 25.11., also in
          # der Zukunft, und nicht korrigierbar). "Zuletzt getauscht am" ist
          # der echte Tag; nur der NAECHSTE Termin faellt auf einen Mittwoch
          # (replacement_next_due()).
          snapped <- FALSE
          if (!is.null(d) && length(d) && !is.na(d) &&
              suppressWarnings(as.Date(d)) > Sys.Date()) {
            showNotification("Das Datum liegt in der Zukunft. Bitte den Tag eintragen, an dem getauscht wurde.",
                             type = "error", duration = 8)
            return()
          }
          
          ok <- tryCatch({
            con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
            save_task_meta_date(con, rv$current_device, rr, d, who)
            TRUE
          }, error = function(e) FALSE)
          if (isTRUE(ok)) {
            showNotification(
              if (is.null(d) || is.na(d))
                "Datum gel\u00f6scht."
              else if (snapped)
                sprintf(
                  "Hinweis: Datum auf den n\u00e4chsten Mittwoch (Werktag) verschoben \u2192 %s",
                  format(as.Date(d), "%d.%m.%Y"))
              else sprintf("Datum gespeichert: %s",
                           format(as.Date(d), "%d.%m.%Y")),
              type = if (snapped) "warning" else "message",
              duration = if (snapped) 8 else 4
            )
            rv$tasks_refresh <- isolate(rv$tasks_refresh) + 1L
          } else {
            showNotification("Datum konnte nicht gespeichert werden.",
                             type = "error", duration = 6)
          }
        }, ignoreInit = TRUE)
        
      })
      rv$task_obs_ids <- unique(c(rv$task_obs_ids, rid))
    }
  }
  
  # Companion to ensure_task_observers() for the "Vortagsaufgaben" banner.
  # The inputs use a "prev_" prefix so they are independent from today's
  # controls, and every write is dated to whatever previous_workday() resolves
  # to at click time (so we still record the correct day if the user keeps
  # the session open across midnight). Behavioural parity with today: the
  # checkbox writes "✓ (user)", the dropdown writes the abbreviation, the
  # "Nicht erledigt" button writes "NE" and focuses the remark textbox, and
  # the Save button persists the typed Bemerkung.
  # Find the schedule header governing row `rr` by scanning rv$data top to
  # bottom and remembering the last SCHEDULE_HEADER_NAMES header seen.
  header_for_row <- function(rr) {
    if (is.null(rv$data) || nrow(rv$data) < rr) return("")
    hdrs <- as.character(rv$data$Header[seq_len(rr)])
    hdrs <- hdrs[nzchar(hdrs) & hdrs %in% SCHEDULE_HEADER_NAMES]
    if (!length(hdrs)) "" else tail(hdrs, 1)
  }
  
  # Input-id suffix for one overdue (row, due date) item in the banner, e.g.
  # "12_20260929". The same task can be overdue on several days, so the row
  # number alone is not unique any more.
  prev_item_key <- function(row, due) paste0(row, "_", format(as.Date(due), "%Y%m%d"))
  # Gespeicherte Bemerkung einer Aufgabe an einem Tag ("" wenn keine).
  stored_remark_text <- function(con, rr, d) {
    x <- tryCatch(load_remarks_for_date(con, rv$current_device, d),
                  error = function(e) data.frame())
    if (!nrow(x)) return("")
    x <- x[x$row_index == rr, , drop = FALSE]
    if (nrow(x)) as.character(x$remark_text[1] %||% "") else ""
  }
  
  ensure_prev_task_observers <- function(items) {
    for (it in items) {
      rid <- prev_item_key(it$row, it$due)
      if (rid %in% rv$prev_task_obs_ids) next
      local({
        rr  <- it$row
        due <- as.Date(it$due)
        key <- prev_item_key(rr, due)
        cid  <- paste0("prev_task_done_",     key)
        oid  <- paste0("prev_task_opt_",      key)
        rmid <- paste0("prev_task_rem_",      key)
        nid  <- paste0("prev_task_nicht_",    key)
        
        # The date this item was due on is fixed per banner entry, so saving
        # always writes to exactly the day shown next to the task.
        date_parts <- function() {
          list(d = due,
               day = as.integer(format(due, "%d")),
               month = as.integer(format(due, "%m")),
               year = as.integer(format(due, "%Y")))
        }
        
        observeEvent(input[[cid]], {
          req(rv$current_device, rv$data)
          val <- isTRUE(input[[cid]])
          who <- rv$user_initials %||% rv$user
          is_admin <- identical(rv$role, "admin")
          dp <- date_parts()
          con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
          if (val) {
            updateSelectInput(session, oid, selected = "")
            cell_val <- paste0("\u2713 (", who, ")")
            upsert_cell(con, rv$current_device, rr, dp$day, cell_val, who,
                        month = dp$month, year = dp$year)
            # Bemerkung (falls eingegeben) + Vermerk "Nachgeholt am ..."
            cur_text <- trimws(isolate(input[[rmid]]) %||% "")
            note <- late_entry_note(cur_text, dp$d, Sys.Date(), done = TRUE,
                                    stored = stored_remark_text(con, rr, dp$d))
            if (nzchar(note))
              tryCatch(upsert_remark(con, rv$current_device, rr, dp$d,
                                     note, "", who),
                       error = function(e) NULL)
          } else {
            n_del <- delete_cell_if_owner(con, rv$current_device, rr, dp$day, who,
                                          is_admin, month = dp$month, year = dp$year)
            # Haken zurueckgenommen -> Vermerk wieder entfernen, eigener Text bleibt.
            if (isTRUE(n_del > 0)) {
              st <- stored_remark_text(con, rr, dp$d)
              if (grepl(LATE_NOTE_RE, trimws(st)))
                tryCatch(upsert_remark(con, rv$current_device, rr, dp$d,
                                       strip_late_note(st), "", who, keep_option = TRUE),
                         error = function(e) NULL)
            }
          }
          rv$table_status <- load_cell_status_current(con, rv$current_device)
          rv$entries_rev <- isolate(rv$entries_rev) + 1L  # no list rebuild
        }, ignoreInit = TRUE)
        
        observeEvent(input[[oid]], {
          req(rv$current_device, rv$data)
          sel <- input[[oid]]
          if (is.null(sel) || sel == "") return()
          updateCheckboxInput(session, cid, value = FALSE)
          who <- rv$user_initials %||% rv$user
          dp <- date_parts()
          abbrev <- sub("^([A-Za-z.øØ]+).*", "\\1", sel)
          con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
          upsert_cell(con, rv$current_device, rr, dp$day, abbrev, who,
                      month = dp$month, year = dp$year)
          cur_text <- late_entry_note(isolate(input[[rmid]]) %||% "", dp$d, Sys.Date(),
                                      done = FALSE,
                                      stored = stored_remark_text(con, rr, dp$d))
          tryCatch(
            upsert_remark(con, rv$current_device, rr, dp$d,
                          cur_text, abbrev, who),
            error = function(e) NULL
          )
          if (identical(abbrev, "NE"))
            tryCatch(reopen_ne_remark(con, rv$current_device, rr, dp$d),
                     error = function(e) NULL)
          rv$table_status <- load_cell_status_current(con, rv$current_device)
          rv$entries_rev <- isolate(rv$entries_rev) + 1L  # no list rebuild
        }, ignoreInit = TRUE)
        
        # Remark field auto-saves ~900ms after the user stops typing, same
        # as the Erledigt checkbox -- no separate "Speichern" click needed.
        # This part stays silent (no toast): typing naturally has pauses
        # longer than 900ms, and a toast on every pause would fire many
        # times while composing one remark.
        rem_debounced_b <- debounce(reactive(input[[rmid]]), 900)
        rem_save_b <- function(txt) {
          req(rv$current_device, rv$data)
          who <- rv$user_initials %||% rv$user
          sel <- isolate(input[[oid]]) %||% ""
          opt <- if (nzchar(sel)) sub("^([A-Za-z.øØ]+).*", "\\1", sel) else ""
          dp <- date_parts()
          tryCatch({
            con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
            # Schon ein Eintrag fuer den Faelligkeitstag -> Vermerk behalten.
            cell <- trimws(read_cell_value(con, rv$current_device, rr, dp$day,
                                           dp$month, dp$year))
            if (nzchar(cell))
              txt <- late_entry_note(txt, dp$d, Sys.Date(),
                                     done = startsWith(cell, "✓"),
                                     stored = stored_remark_text(con, rr, dp$d))
            upsert_remark(con, rv$current_device, rr, dp$d, txt, opt, who,
                          keep_option = TRUE)
            rv$remarks_rev <- isolate(rv$remarks_rev) + 1L
            TRUE
          }, error = function(e) FALSE)
        }
        observeEvent(rem_debounced_b(), {
          rem_save_b(rem_debounced_b() %||% "")
        }, ignoreInit = TRUE)
        
        # The confirmation toast fires once, when the user actually leaves
        # the field (blur) -- not on every debounced save while typing.
        observeEvent(input[[paste0(rmid, "_blur")]], {
          ok <- rem_save_b(isolate(input[[rmid]]) %||% "")
          if (isTRUE(ok)) {
            showNotification(
              "Ihre Eingabe wurde automatisch gespeichert.",
              id = paste0("save_notif_prev_", key),
              type = "message", duration = 60
            )
          }
        }, ignoreInit = TRUE)
        
        # "Nicht erledigt" only opens the reason dropdown (done in the
        # browser, see wpSetTaskState). Nothing is saved yet -- the entry is
        # written as soon as a reason is chosen (observer on the dropdown).
        # Before, the button saved "NE" immediately and pre-selected it, so
        # the prompt "Bitte auswaehlen, warum ..." was never visible.
        # Here: untick "Erledigt" (the observer above then removes the tick)
        # and put the focus on the reason dropdown.
        observeEvent(input[[nid]], {
          req(rv$current_device, rv$data)
          if (isTRUE(isolate(input[[cid]])))
            updateCheckboxInput(session, cid, value = FALSE)
          session$sendCustomMessage("focusTaskRemark", list(id = oid))
        }, ignoreInit = TRUE)
      })
      rv$prev_task_obs_ids <- unique(c(rv$prev_task_obs_ids, rid))
    }
  }
  
  # ---- Monatsübersicht: top-right "open remarks" dropdown ----------------
  # Shows the still-open "NE – Nicht erledigt" entries (documentation codes
  # such as WE / FT / D are not listed here), grouped into three buckets:
  #   * Tägliche Wartung
  #   * Wöchentliche / Monatliche Wartung
  #   * Bedarfs-Wartung (Bei Bedarf / Start-Up)
  # The schedule for each remark is derived from the most recent non-empty
  # Header row above the remark's row_index in rv$data.
  output$monthly_remarks_dropdown <- renderUI({
    req(rv$current_device, rv$data)
    rv$tasks_refresh; rv$entries_rev
    
    # Classify a schedule header into one of three buckets.
    classify_schedule <- function(h) {
      if (is.null(h) || !nzchar(h)) return("other")
      if (h %in% c("Täglich", "Täglich (ZL)", "Täglich (Ablesen zwischen 12:00 und 14:00 Uhr)")) return("daily")
      if (h %in% c("Bei Bedarf", "Wartung bei Bedarf", "Start-Up")) return("ondemand")
      if (h %in% c("Wöchentlich", "Wöchentlich (Montag)", "Wöchentlich (Mittwoch)",
                   "Wöchentlich (Mittwoch, TD)", "Wöchentlich (Donnerstag)",
                   "Wöchentlich (Freitag)", "Wöchentlich (Freitag, ZL)",
                   "Monatlich", "Monatlich (Freitag)", "Monatlich oder alle 2500 Proben",
                   "14-tägig", "14-tägig (Mittwoch)",
                   "Quartalsweise", "Alle 3 Monate oder alle 7500 Proben",
                   "Montag und Donnerstag", "Am ersten Dienstag im Monat",
                   "Am ersten Freitag im Monat",
                   "Monatlich (Freitag, alle 4 Wochen)", "Monatlich (Dienstag, alle 4 Wochen)",
                   "Monatlich (Mittwoch, alle 4 Wochen)",
                   "Monatlich (Mittwoch, mit Wochenwartung)", "Monatlich (Donnerstag, mit Wochenwartung)",
                   "Montag", "Dienstag", "Mittwoch", "Donnerstag",
                   "Freitag", "Samstag", "Sonntag")) return("weekmonth")
      "other"
    }
    
    # Build row_index -> schedule header by walking forward through rv$data.
    headers_vec <- as.character(rv$data$Header)
    row_sched <- character(length(headers_vec))
    cur <- ""
    for (i in seq_along(headers_vec)) {
      if (nzchar(headers_vec[i])) {
        if (headers_vec[i] %in% KNOWN_SCHEDULES) cur <- headers_vec[i]
      }
      row_sched[i] <- cur
    }
    task_lookup <- if ("Task" %in% names(rv$data))
      as.character(rv$data$Task) else character(length(headers_vec))
    
    rr <- tryCatch({
      con_r <- pg_con(); on.exit(dbDisconnect(con_r), add = TRUE)
      load_recent_remarks(con_r, rv$current_device,
                          today = Sys.Date(), days_back = 14L,
                          include_today = TRUE)
    }, error = function(e) data.frame())
    if (is.null(rr)) rr <- data.frame()
    
    buckets <- list(daily = list(), weekmonth = list(), ondemand = list())
    if (nrow(rr)) {
      for (i in seq_len(nrow(rr))) {
        ri  <- rr$row_index[i]
        if (ri < 1 || ri > length(row_sched)) next
        cat <- classify_schedule(row_sched[ri])
        if (!cat %in% names(buckets)) next
        d   <- as.Date(rr$remark_date[i])
        opt <- rr$option_code[i] %||% ""
        txt <- rr$remark_text[i] %||% ""
        usr <- rr$updated_by[i]  %||% ""
        tname <- if (nzchar(task_lookup[ri])) task_lookup[ri] else paste0("Aufgabe ", ri)
        key <- sprintf("%d|%s", as.integer(ri), format(d, "%Y-%m-%d"))
        text_parts <- c(
          format(d, "%d.%m."),
          paste0("\u00BB", tname, "\u00AB"),
          if (nzchar(opt)) paste0("[", opt, "]") else NULL,
          if (nzchar(txt)) txt else NULL,
          if (nzchar(usr)) paste0("(", usr, ")") else NULL
        )
        item <- tags$li(
          style = "display:flex; align-items:flex-start; gap:6px;
                   margin-bottom:4px; line-height:1.35;",
          tags$span(style = "flex:1 1 auto; min-width:0;",
                    paste(text_parts, collapse = " ")),
          tags$button(
            type = "button",
            class = "btn btn-xs btn-success open-remarks-resolve",
            title = "Bemerkung als erledigt markieren",
            style = "padding:1px 6px; font-size:10px; line-height:1.3; flex-shrink:0;",
            onclick = sprintf(
              "event.stopPropagation(); Shiny.setInputValue('resolve_remark', '%s', {priority:'event'});",
              key),
            icon("check"), " Erledigt"
          ),
          tags$button(
            type = "button",
            class = "btn btn-xs btn-default open-remarks-jump",
            title = "Zur Aufgabe springen",
            style = "padding:1px 6px; font-size:10px; line-height:1.3; flex-shrink:0;",
            onclick = sprintf(
              "event.stopPropagation(); Shiny.setInputValue('jump_to_remark', '%s', {priority:'event'});",
              key),
            icon("arrow-right")
          )
        )
        buckets[[cat]] <- append(buckets[[cat]], list(item))
      }
    }
    
    n_total <- length(buckets$daily) + length(buckets$weekmonth) + length(buckets$ondemand)
    
    make_section <- function(title, items) {
      n <- length(items)
      body <- if (n) do.call(tags$ul, items)
      else tags$div(class = "open-remarks-empty",
                    "Keine offenen Bemerkungen.")
      tags$div(
        class = if (n) "open-remarks-section" else "open-remarks-section collapsed",
        tags$div(class = "sec-head",
                 onclick = "this.parentNode.classList.toggle('collapsed');",
                 tags$span(title),
                 tags$span(class = if (n) "sec-count" else "sec-count zero", n)),
        tags$div(class = "sec-body", body)
      )
    }
    
    tags$div(
      class = "open-remarks-wrap",
      tags$button(
        type = "button",
        class = "open-remarks-btn",
        onclick = "this.parentNode.classList.toggle('open');",
        icon("triangle-exclamation"),
        tags$span("Offene Bemerkungen"),
        tags$span(class = "badge-count", n_total)
      ),
      tags$div(
        class = "open-remarks-panel",
        make_section("Tägliche Wartung", buckets$daily),
        make_section("Wöchentliche / Monatliche Wartung", buckets$weekmonth),
        make_section("Bedarfs-Wartung", buckets$ondemand)
      )
    )
  })
  
  # ── Ueberfaellige Aufgaben (eigener Tab) ─────────────────────────────────
  # Computed once per refresh and shared by the tab title
  # ("Ueberfaellige Aufgaben (offen: N)"), the tab content and the short
  # notice in the daily list. Returns list(items, remarks).
  overdue_info <- reactive({
    req(rv$current_device, rv$data)
    rv$tasks_refresh; rv$entries_rev
    nrows <- nrow(rv$data)
    if (is.null(nrows) || nrows == 0) return(list(items = list(), remarks = list()))
    # ── Überfällige Aufgaben: any earlier missed due date, not just yesterday ──
    # For every schedule that is NOT due today, look up its most recent due
    # date before today (whatever that was -- yesterday for "Täglich", last
    # Monday for "Wöchentlich", last month for "Monatlich", ...) and surface
    # any task on it that still has no recorded value_text, so a forgotten
    # entry stays visible until it's filled in -- no matter how long ago it
    # became due. "Bei Bedarf" / "Wartung bei Bedarf" have no due date and
    # are never flagged. Headers due today are handled live in the main list
    # below and are skipped here to avoid showing them twice.
    headers_all  <- as.character(rv$data$Header)
    header_of_row <- character(nrows)
    {
      cur_hdr_scan <- ""
      for (rr_s in seq_len(nrows)) {
        h_s <- headers_all[rr_s]
        if (nzchar(h_s)) {
          if (h_s %in% SCHEDULE_HEADER_NAMES) cur_hdr_scan <- h_s
          # O neg-Konserven: no schedule -> never overdue
          else if (is_oneg_task("", h_s)) cur_hdr_scan <- ""
          # device sub-headers keep whatever schedule was active above them
          next
        }
        header_of_row[rr_s] <- cur_hdr_scan
      }
    }
    schedule_headers_present <- setdiff(
      unique(header_of_row[nzchar(header_of_row)]),
      SCHEDULE_HEADERS_NO_DUE_DATE
    )
    # Rueckmeldung aus dem Labor (01.10.2026): in der Haematologie fehlten
    # die taeglichen Eintraege vom 24./25./28.-30.09., tauchten aber nie
    # unter "Ueberfaellige Aufgaben" auf. Ursache: Abschnitte, die HEUTE
    # faellig sind, wurden hier komplett uebersprungen -- "Taeglich" ist
    # jeden Tag faellig, also wurden versaeumte Tagesaufgaben nie gemeldet.
    # Ausserdem wurde je Abschnitt nur EIN Termin geprueft und unterdrueckt,
    # sobald er am naechsten Tag wieder faellig war (bei Taeglich immer).
    # Jetzt wird fuer jeden Tag der letzten OVERDUE_WINDOW_DAYS Tage
    # geprueft, ob der Abschnitt faellig war und ob ein Eintrag fehlt -- jede
    # fehlende (Aufgabe, Datum)-Kombination erscheint einzeln. Aeltere
    # Luecken lassen sich ueber "Nachtrag" in der Monatsuebersicht fuellen.
    # 14 Tage = gleicher Zeitraum wie die NE-Erinnerung (load_recent_remarks).
    OVERDUE_WINDOW_DAYS <- 14L
    window_dates <- rev(Sys.Date() - seq_len(OVERDUE_WINDOW_DAYS))  # oldest first
    due_map <- list()   # header -> vector of past due dates within the window
    for (h in schedule_headers_present) {
      dd <- window_dates[vapply(window_dates, function(d)
        isTRUE(is_header_due_on(h, d)), logical(1))]
      if (length(dd)) due_map[[h]] <- dd
    }
  
    overdue_missing  <- list()
    overdue_remarks_map <- list()
    if (length(due_map)) {
      all_due <- sort(unique(do.call(c, unname(due_map))))
      my_keys <- unique(format(all_due, "%Y-%m"))
      status_by_my <- list()
      tryCatch({
        con_o <- pg_con(); on.exit(dbDisconnect(con_o), add = TRUE)
        for (k in my_keys) {
          yy <- as.integer(substr(k, 1, 4)); mm <- as.integer(substr(k, 6, 7))
          status_by_my[[k]] <- load_cell_status(con_o, rv$current_device, mm, yy)
        }
        # One query for the whole window instead of one per day.
        pr <- DBI::dbGetQuery(con_o, "
          SELECT row_index, remark_date, remark_text, option_code
            FROM device_task_remark
           WHERE device_id = $1 AND remark_date BETWEEN $2 AND $3
        ", params = list(rv$current_device, as.character(min(all_due)), as.character(max(all_due))))
        if (is.data.frame(pr) && nrow(pr))
          for (i in seq_len(nrow(pr)))
            overdue_remarks_map[[ paste0(pr$row_index[i], "|", as.Date(pr$remark_date[i])) ]] <-
          list(text = pr$remark_text[i] %||% "", opt = pr$option_code[i] %||% "")
      }, error = function(e) NULL)
    
      # Fast lookup of filled cells: "<row>|<YYYY-MM-DD>"
      filled_o <- new.env(hash = TRUE, parent = emptyenv())
      for (k in names(status_by_my)) {
        cs_o <- status_by_my[[k]]
        if (!is.data.frame(cs_o) || !nrow(cs_o)) next
        for (i in seq_len(nrow(cs_o))) {
          v <- as.character(cs_o$value_text[i])
          if (is.na(v) || !nzchar(trimws(v))) next
          dkey <- sprintf("%s-%02d", k, as.integer(cs_o$day[i]))
          assign(paste0(cs_o$row_index[i], "|", dkey), TRUE, envir = filled_o)
        }
      }
    
      # Ordered by date (oldest first), then by position in the plan.
      for (due_d in as.list(all_due)) {
        for (rr_o in seq_len(nrows)) {
          h_o <- header_of_row[rr_o]
          if (!nzchar(h_o) || is.null(due_map[[h_o]])) next
          if (!(due_d %in% due_map[[h_o]])) next
          task_o <- if ("Task" %in% names(rv$data)) as.character(rv$data$Task[rr_o]) else ""
          if (is.na(task_o) || !nzchar(task_o)) next
          if (exists(paste0(rr_o, "|", format(due_d, "%Y-%m-%d")),
                     envir = filled_o, inherits = FALSE)) next
          overdue_missing[[length(overdue_missing) + 1L]] <- list(
            row = rr_o, header = h_o, task = task_o, due = due_d
          )
        }
      }
    }
  
    # Done early (see early_entry_for)? Then not overdue.
    if (length(overdue_missing)) {
      ent_o <- tryCatch({
        con_e <- pg_con(); on.exit(dbDisconnect(con_e), add = TRUE)
        load_entries_between(con_e, rv$current_device,
                             min(all_due) - EARLY_WINDOW_DAYS, Sys.Date())
      }, error = function(e) data.frame())
      if (is.data.frame(ent_o) && nrow(ent_o)) {
        by_row_o <- split(ent_o, ent_o$row_index)
        keep <- vapply(overdue_missing, function(it)
          is.null(early_entry_for(it$header, it$due, by_row_o[[ as.character(it$row) ]])),
          logical(1))
        overdue_missing <- overdue_missing[keep]
      }
    }
    list(items = overdue_missing, remarks = overdue_remarks_map)
  })
  
  output$overdue_tab_title <- renderUI({
    n <- if (is.null(rv$current_device) || is.null(rv$data)) 0L else
      tryCatch(length(overdue_info()$items), error = function(e) 0L)
    tags$span(
      "Überfällige Aufgaben ",
      tags$span(style = if (n > 0L)
                  "background:#d32f2f; color:#fff; border-radius:999px; padding:1px 8px; font-weight:700; font-size:12px;"
                else "color:#2e7d32; font-weight:600;",
                sprintf("(offen: %d)", n))
    )
  })
  
  observeEvent(input$goto_overdue_tab, {
    updateTabsetPanel(session, "checklist_tabs", selected = "overdue")
  })
  
  # Short notice in the daily list ("N ueberfaellige Aufgaben ..."). Its own
  # output, so it can update after a tick without rebuilding the list.
  output$overdue_notice <- renderUI({
    req(rv$current_device, rv$data)
    n_overdue <- tryCatch(length(overdue_info()$items), error = function(e) 0L)
    if (n_overdue == 0L) return(NULL)
    tags$div(
      style = "display:flex; align-items:center; gap:10px; flex-wrap:wrap;
               background:#fff8f0; border:1px solid #ffd699;
               border-left:4px solid #f57c00; border-radius:6px;
               padding:8px 12px; margin-bottom:10px; font-size:13px; color:#7f4f00;",
      icon("triangle-exclamation"),
      tags$span(sprintf("%d \u00fcberf\u00e4llige %s aus den letzten 14 Tagen.",
                        n_overdue, if (n_overdue == 1L) "Aufgabe" else "Aufgaben")),
      actionButton("goto_overdue_tab",
                   label = tagList(icon("arrow-right"), " Zu den \u00fcberf\u00e4lligen Aufgaben"),
                   class = "btn btn-warning btn-sm")
    )
  })

  output$overdue_tasks <- renderUI({
    req(rv$current_device, rv$data)
    # Rebuilt when the tab is opened (or on a full refresh), NOT after each
    # tick: ticked items stay visible as done until the tab is opened again,
    # instead of the list jumping while someone clicks through it.
    input$checklist_tabs; rv$tasks_refresh
    info <- isolate(overdue_info())
    overdue_missing     <- info$items
    overdue_remarks_map <- info$remarks
    if (!length(overdue_missing))
      return(tags$div(class = "alert alert-success", style = "margin-top:10px;",
                      icon("circle-check"),
                      " Keine überfälligen Aufgaben in den letzten 14 Tagen."))
    ensure_prev_task_observers(overdue_missing)
    build_prev_row <- function(item) {
      rr_b <- item$row
      task_name_b <- if (nzchar(item$task)) item$task else paste0("Aufgabe ", rr_b)
      key_b   <- prev_item_key(rr_b, item$due)
      done_id <- paste0("prev_task_done_",     key_b)
      opt_id  <- paste0("prev_task_opt_",      key_b)
      rem_id  <- paste0("prev_task_rem_",      key_b)
      nid_b   <- paste0("prev_task_nicht_",    key_b)
      rem_val_b <- overdue_remarks_map[[ paste0(rr_b, "|", item$due) ]]$text %||% ""
      opt_b     <- overdue_remarks_map[[ paste0(rr_b, "|", item$due) ]]$opt  %||% ""
      is_ne_b   <- identical(trimws(opt_b), "NE")
      tags$div(
        class = if (is_ne_b) "task-item nicht-erledigt" else "task-item",
        style = if (is_ne_b)
          "border-left-color:#d32f2f !important; background:#fdecea;"
        else "border-left-color:#f57c00 !important; background:#fff8f0;",
        tags$div(class = "task-name",
                 icon("clipboard"), " ",
                 tags$span(style = "display:inline-block; padding:1px 6px;
                                     margin-right:6px; border-radius:4px;
                                     background:#ffd699; color:#7f4f00;
                                     font-size:10px; font-weight:700;
                                     text-transform:uppercase; letter-spacing:0.5px;",
                           item$header),
                 tags$span(style = "display:inline-block; padding:1px 6px;
                                     margin-right:6px; border-radius:4px;
                                     background:#ffe0b2; color:#7f4f00;
                                     font-size:10px; font-weight:700;",
                           icon("calendar-xmark"), " ", format_de_short(item$due)),
                 task_name_b),
        tags$div(class = "task-controls state-open",
                 tags$div(class = "task-checkbox",
                          checkboxInput(done_id, label = "Erledigt", value = FALSE)),
                 tags$div(class = "task-nicht",
                          actionButton(nid_b,
                                       label = tagList(icon("xmark"), " Nicht erledigt"),
                                       class = paste("btn btn-sm btn-nicht-erledigt",
                                                     if (is_ne_b) "is-ne" else ""))),
                 tags$div(class = "task-select",
                          selectInput(opt_id, label = NULL,
                                      choices  = task_reason_choices(),
                                      selected = "",
                                      selectize = FALSE)),
                 tags$div(class = if (is_ne_b) "task-remark needs-remark" else "task-remark",
                          textInput(rem_id, label = NULL, value = rem_val_b,
                                    placeholder = task_remark_placeholder("state-open"))),
                 tags$button(type = "button", class = "task-change", `data-row` = rr_b,
                             `data-due` = format(as.Date(item$due), "%Y-%m-%d"),
                             title = "Auswahl zurücksetzen und neu wählen",
                             icon("rotate-left"), " Ändern")
        )
      )
    }
    prev_banner_block <- tags$div(
      style = "margin-bottom:16px;",
      tags$div(
        class = "date-header",
        style = "background: linear-gradient(135deg, #b26500 0%, #f57c00 100%);",
        icon("triangle-exclamation"),
        sprintf(" \u00dcberf\u00e4llige Aufgaben (offen: %d)", length(overdue_missing))
      ),
      tags$div(
        style = "padding:10px; background:#fff8f0;
                 border:1px solid #ffd699;
                 border-top:none;
                 border-radius:0 0 8px 8px;",
        tags$div(style = "font-size:12px; color:#7f4f00; margin-bottom:8px;",
                 icon("info-circle"),
                 " Diese Aufgaben waren bereits f\u00e4llig und wurden noch nicht ",
                 "eingetragen \u2013 bitte nachtragen. Der Eintrag steht beim ",
                 "F\u00e4lligkeitstag (z. B. Mi, 04.11.) und bekommt automatisch den ",
                 "Vermerk \u201eNachgeholt am \u2026\u201c mit dem heutigen Datum."),
        # Grouped by due date (newest first); only the newest day is
        # expanded, older days can be opened with a click. Keeps the
        # banner short even when a whole week of daily tasks is missing.
        {
          due_keys <- vapply(overdue_missing,
                             function(x) format(as.Date(x$due), "%Y-%m-%d"),
                             character(1))
          day_keys <- sort(unique(due_keys), decreasing = TRUE)
          do.call(tagList, lapply(seq_along(day_keys), function(i_k) {
            dk    <- day_keys[i_k]
            items <- overdue_missing[due_keys == dk]
            tags$details(
              open = if (i_k == 1L) NA else NULL,
              style = "margin-bottom:6px;",
              tags$summary(
                style = "cursor:pointer; font-weight:700; color:#7f4f00;
                         padding:4px 2px;",
                icon("calendar-xmark"), " ",
                format_de_short(as.Date(dk)),
                sprintf(" – %d offen", length(items))
              ),
              do.call(tagList, lapply(items, build_prev_row))
            )
          }))
        }
      )
    )
    prev_banner_block
  })
  
  output$today_tasks <- renderUI({
    req(rv$current_device, rv$data)
    rv$tasks_refresh
    today <- as.integer(format(Sys.Date(), "%d"))
    today_day_name <- format(Sys.Date(), "%A")
    today_day_german <- switch(today_day_name,
                               "Monday" = "Montag", "Tuesday" = "Dienstag", "Wednesday" = "Mittwoch",
                               "Thursday" = "Donnerstag", "Friday" = "Freitag",
                               "Saturday" = "Samstag", "Sunday" = "Sonntag", today_day_name
    )
    
    current_date     <- Sys.Date()
    is_first_tuesday <- is_first_weekday_of_month(current_date, 2L)
    is_first_friday  <- is_first_weekday_of_month(current_date, 5L)
    
    nrows <- nrow(rv$data)
    if (is.null(nrows) || nrows == 0)
      return(div(class="alert alert-info", icon("info-circle"), " Keine Aufgaben definiert."))
    
    cs <- isolate(rv$table_status) %||% data.frame()
    existing_for_today <- list()
    if (nrow(cs)) {
      ssub <- cs[cs$day == today, , drop = FALSE]
      for (i in seq_len(nrow(ssub)))
        existing_for_today[[ as.character(ssub$row_index[i]) ]] <- ssub$value_text[i]
    }
    
    today_remarks     <- list()
    recent_remarks_df <- data.frame()
    task_meta_dates   <- list()
    last_remarks      <- list()   # row -> most recent earlier Bemerkung
    task_expiry       <- list()   # row -> Verfallsdatum (O neg-Konserven)
    last_hdr          <- ""       # heading above the current task row
    early_ent         <- data.frame()   # entries of the last 7 days (vorzeitig erledigt)
    tryCatch({
      con_r <- pg_con(); on.exit(dbDisconnect(con_r), add = TRUE)
      early_ent <- load_entries_between(con_r, rv$current_device,
                                        Sys.Date() - EARLY_WINDOW_DAYS, Sys.Date())
      # Rueckmeldung aus dem Labor: "Kann man einen Kommentar schreiben, wenn
      # die Aufgabe erledigt ist? Beim woechentlichen Drogentest wechseln wir
      # zwischen positiv und negativ." -- Die Bemerkung ist auch bei
      # erledigten Aufgaben speicherbar; damit man sie beim naechsten Mal
      # sieht, wird unter jeder Aufgabe die letzte fruehere Bemerkung
      # angezeigt (gilt fuer alle Geraete). One query for the whole device.
      lr <- DBI::dbGetQuery(con_r, "
        SELECT DISTINCT ON (row_index)
               row_index, remark_date, remark_text, option_code, updated_by
          FROM device_task_remark
         WHERE device_id = $1 AND remark_date < $2
           AND COALESCE(TRIM(remark_text), '') <> ''
           AND remark_date >= $3
         ORDER BY row_index, remark_date DESC
      ", params = list(rv$current_device, as.character(Sys.Date()),
                       as.character(Sys.Date() - 120L)))
      if (nrow(lr))
        for (i in seq_len(nrow(lr)))
          last_remarks[[ as.character(lr$row_index[i]) ]] <- list(
            date = as.Date(lr$remark_date[i]), text = lr$remark_text[i] %||% "",
            opt = lr$option_code[i] %||% "", who = lr$updated_by[i] %||% "")
      tr <- load_remarks_for_date(con_r, rv$current_device, Sys.Date())
      if (nrow(tr))
        for (i in seq_len(nrow(tr)))
          today_remarks[[ as.character(tr$row_index[i]) ]] <-
        list(text = tr$remark_text[i] %||% "", opt = tr$option_code[i] %||% "")
      recent_remarks_df <- load_recent_remarks(con_r, rv$current_device,
                                               today = Sys.Date(), days_back = 14L)
      task_meta_dates <- load_task_meta_dates(con_r, rv$current_device)
      task_expiry     <- load_task_expiry(con_r, rv$current_device)
    }, error = function(e) NULL)
    
    # ── Start ui_list with date header (compact, to leave more room for
    # the task list below) ───────────────────────────────────────────────
    ui_list <- list(
      tags$div(
        class = "date-header",
        style = "background: linear-gradient(135deg, #003B73 0%, #136377 100%);
                 padding:6px 12px; margin-bottom:10px; font-size:13px;",
        icon("calendar-check"), " ", format_de_date(Sys.Date())
      ),
      # Kurzanleitung zum Ablauf je Aufgabe (Rueckmeldung: Ablauf unklar).
      tags$div(
        style = "font-size:12px; color:#455a64; background:#f5f8fb;
                 border:1px solid #dbe4ee; border-radius:6px;
                 padding:6px 10px; margin-bottom:10px;",
        icon("circle-info"), " Je Aufgabe: ",
        tags$b("Erledigt"), " ankreuzen – optional Kommentar zur Erledigung. ",
        "Oder ", tags$b("Nicht erledigt"), " – Grund auswählen und ",
        "ggf. Bemerkung eintragen (bei NE Pflicht). ",
        "Bemerkungen erscheinen in der Monatsübersicht mit ",
        tags$span(style = "color:#1565c0; font-weight:700;", "✎"), "."
      )
    )
    
    # ── Hinweis auf den Tab "Ueberfaellige Aufgaben" ─────────────────────
    # Rueckmeldung aus dem Labor: die Tagesliste soll nur die heutigen
    # Aufgaben zeigen. Versaeumte Eintraege stehen im eigenen Tab
    # "Ueberfaellige Aufgaben (offen: N)"; hier nur ein kurzer Hinweis.
    ui_list <- c(list(uiOutput("overdue_notice")), ui_list)
    
    
    # ── "Due right now" red banner ────────────────────────────────────────────
    # Only consider tasks whose schedule is actually due TODAY. Without this
    # check, a task whose NAME contains a time (e.g. "... ab 6:00") was being
    # flagged "Jetzt fällig" every day of the week, even when its schedule
    # (e.g. Wöchentlich (Mittwoch)) means it isn't due today at all.
    due_now_tasks <- character(0)
    cur_hdr_dn <- ""
    for (r2 in seq_len(nrows)) {
      h2 <- rv$data$Header[r2]
      if (nzchar(h2)) { cur_hdr_dn <- h2; next }
      tt <- if ("Task" %in% names(rv$data)) rv$data$Task[r2] else ""
      if (!nzchar(tt)) next
      if (!is_task_relevant_on(cur_hdr_dn, Sys.Date())) next   # not due today -> skip
      already_done <- !is.null(existing_for_today[[ as.character(r2) ]]) &&
        nzchar(existing_for_today[[ as.character(r2) ]])
      if (already_done) next
      ttime <- extract_task_time(tt)
      urg   <- if (!is.na(ttime)) classify_task_urgency(ttime) else NA_character_
      # The time is read from the task text itself, so it is already shown
      # there -- appending it again gave "... (6:00) (06:00)".
      if (!is.na(urg) && urg %in% c("due_now", "overdue"))
        due_now_tasks <- c(due_now_tasks, tt)
    }
    if (length(due_now_tasks)) {
      ui_list <- append(ui_list, list(
        tags$div(
          style = "background:#d32f2f; color:#fff; border-radius:8px;
                   padding:12px 16px; margin-bottom:12px;
                   box-shadow:0 3px 8px rgba(211,47,47,0.3);",
          tags$div(style = "font-weight:800; font-size:14px; margin-bottom:6px;",
                   icon("bell"), " Jetzt f\u00e4llige Aufgaben"),
          tags$ul(style = "margin:0; padding-left:20px; font-size:13px;",
                  lapply(due_now_tasks, tags$li))
        )
      ), after = 1L)
    }
    # ─────────────────────────────────────────────────────────────────────────
    
    # ── Elektrodenaustausch reminder banner (COBAS Pro I/II) ─────────────────
    # Surface "zuletzt getauscht am:" rows whose next due Wednesday is today
    # or already in the past, so the team sees a red call-out at the very top
    # of the daily list listing exactly what has to be replaced.
    if (rv$current_device %in% c("g4", "g5")) {
      replace_due <- list()
      for (r3 in seq_len(nrows)) {
        if (nzchar(rv$data$Header[r3])) next
        tt3 <- if ("Task" %in% names(rv$data)) as.character(rv$data$Task[r3]) else ""
        if (!nzchar(tt3) || !is_last_replaced_task(tt3)) next
        months <- extract_replacement_months(tt3)
        if (is.na(months) || months <= 0L) next
        last_d <- task_meta_dates[[ as.character(r3) ]]
        if (is.null(last_d) || is.na(last_d)) {
          replace_due[[length(replace_due) + 1L]] <- list(
            row = r3, task = tt3, due = NA, missing = TRUE
          )
          next
        }
        due_d <- replacement_next_due(last_d, months)
        if (is.na(due_d)) next
        if (Sys.Date() >= due_d) {
          replace_due[[length(replace_due) + 1L]] <- list(
            row = r3, task = tt3, due = due_d, missing = FALSE,
            last = as.Date(last_d), months = months
          )
        }
      }
      if (length(replace_due)) {
        line_for <- function(item) {
          short <- sub("\\s*\u2013\\s*zuletzt.*$", "", item$task)
          if (isTRUE(item$missing)) {
            txt <- sprintf("%s \u2013 Datum bisher nicht eingetragen.", short)
          } else {
            overdue_days <- as.integer(Sys.Date() - item$due)
            tag <- if (overdue_days <= 0L) "heute f\u00e4llig"
            else sprintf("\u00fcberf\u00e4llig seit %d Tag%s",
                         overdue_days, ifelse(overdue_days == 1L, "", "en"))
            txt <- sprintf("%s \u2013 %s am %s (zuletzt: %s)",
                           short, tag,
                           format_de_short(item$due),
                           format(item$last, "%d.%m.%Y"))
          }
          tags$li(
            tags$a(href = sprintf("#task_row_%d", item$row),
                   onclick = sprintf(
                     "var el=document.getElementById('task_row_%d');
                      if(el){el.scrollIntoView({behavior:'smooth',block:'center'});
                             el.style.outline='2px solid #fff';
                             setTimeout(function(){el.style.outline='';},2000);}
                      return false;", item$row),
                   style = "color:#fff; text-decoration:underline;",
                   txt)
          )
        }
        ui_list <- append(ui_list, list(
          tags$div(
            style = "background:#d32f2f; color:#fff; border-radius:8px;
                     padding:12px 16px; margin-bottom:12px;
                     box-shadow:0 3px 8px rgba(211,47,47,0.3);",
            tags$div(style = "font-weight:800; font-size:14px; margin-bottom:6px;",
                     icon("triangle-exclamation"),
                     " Elektrodenaustausch f\u00e4llig (immer mittwochs)"),
            tags$div(style = "font-size:12px; opacity:0.92; margin-bottom:6px;",
                     "Bitte am n\u00e4chsten Mittwoch durchf\u00fchren \u2013 ",
                     "bei Feiertag am n\u00e4chsten Werktag."),
            tags$ul(style = "margin:0; padding-left:20px; font-size:13px;",
                    lapply(replace_due, line_for))
          )
        ), after = 1L)
      }
    }
    # ─────────────────────────────────────────────────────────────────────────
    
    # ── Main loop ─────────────────────────────────────────────────────────────
    # Sections whose schedule is not due today are hidden completely here
    # (rather than just dimmed) -- any task from them that's still
    # unfinished from an earlier due date is already surfaced in the
    # "Überfällige Aufgaben" banner above, so nothing is silently lost.
    skip_section <- FALSE
    # Buffer for a click-to-expand section (currently only Cobas 8100's
    # "Bei Bedarf"): while active, the header and its task rows are held
    # here instead of ui_list, then flushed together as one <details>
    # element so the tasks stay hidden until the user clicks the header.
    collapse_active     <- FALSE
    collapse_open       <- FALSE
    collapse_header_tag <- NULL
    collapse_buffer     <- list()
    # Vorzeitig erledigen: entries per row, current schedule, and the tasks
    # of sections due within the next 7 days ("Demnaechst faellig").
    ent_by_row <- if (is.data.frame(early_ent) && nrow(early_ent))
      split(early_ent, early_ent$row_index) else list()
    cur_sched  <- ""
    soon_hdr   <- ""
    soon_due   <- as.Date(NA)
    soon_items <- list()
    for (r in seq_len(nrows)) {
      hdr       <- as.character(rv$data$Header[r])
      task_text <- if ("Task" %in% names(rv$data)) as.character(rv$data$Task[r]) else ""
      
      if (nzchar(hdr)) {
        # ── HEADER ROW ───────────────────────────────────────────────────────
        last_hdr <- hdr
        is_device_header <- hdr %in% c(
          "Cobas u411 (SN 5637) /Schnellteste",
          "PFA (SN 00398)", "MC1", "Multiplate  (SN 310071)"
        )
        
        is_today_monday   <- today_day_german == "Montag"
        is_today_thursday <- today_day_german == "Donnerstag"
        is_today_workday1 <- is_first_workday_of_month()
        is_today_monthly_cycle <- is_due_28day_cycle(Sys.Date(), MONTHLY_CYCLE_ANCHOR)
        is_today_quarter1 <- is_first_workday_of_quarter()
        is_today_biwk_mon <- is_biweekly_monday()
        is_today_biwk_wed <- is_biweekly_wednesday()
        is_phadia_friday   <- is_due_28day_cycle(Sys.Date(), PHADIA_FRIDAY_ANCHOR)
        is_analyzer_tuesday <- is_due_28day_cycle(Sys.Date(), ANALYZER_TUESDAY_ANCHOR)
        is_cobas_wednesday  <- is_due_28day_cycle(Sys.Date(), COBAS_WEDNESDAY_ANCHOR)
        is_cs1_monthly      <- is_due_28day_cycle(Sys.Date(), CS1_MONTHLY_ANCHOR)
        is_cs2_monthly      <- is_due_28day_cycle(Sys.Date(), CS2_MONTHLY_ANCHOR)
        
        # Farben: Woechentlich = blau, jede monatliche Rubrik = lila-pink (wie im
        # Kalender-Entwurf), 14-taegig = dunkelviolett, Quartal = pink.
        # Farben der Abschnitte -- bewusst KEIN Rot/Gelb/Gruen/Orange, weil das
        # Labor diese als Ampel liest (erledigt / offen / ueberfaellig):
        # Taeglich = schiefergrau, Woechentlich = blau, 14-taegig = indigo,
        # Monatlich = helles Lila, Quartal = braun, Bei Bedarf = hellgrau.
        sched_styles <- list(
          "Täglich"                         = list("#455a64","#607d8b","#263238", TRUE),
          "Täglich (ZL)"                    = list("#455a64","#607d8b","#263238", TRUE),
          "Täglich (Ablesen zwischen 12:00 und 14:00 Uhr)" = list("#455a64","#607d8b","#263238", TRUE),
          "Montag und Donnerstag"           = list("#1e88e5","#42a5f5","#1565c0",
                                                   is_today_monday || is_today_thursday),
          "Wöchentlich"                     = list("#1e88e5","#42a5f5","#1565c0", is_today_monday),
          "Wöchentlich (Montag)"            = list("#1e88e5","#42a5f5","#1565c0", is_today_monday),
          "Wöchentlich (Dienstag)"          = list("#1e88e5","#42a5f5","#1565c0",
                                                   today_day_german == "Dienstag"),
          "Wöchentlich (Mittwoch)"          = list("#1e88e5","#42a5f5","#1565c0",
                                                   today_day_german == "Mittwoch"),
          "Wöchentlich (Mittwoch, TD)"      = list("#1e88e5","#42a5f5","#1565c0",
                                                   today_day_german == "Mittwoch"),
          "Wöchentlich (Donnerstag)"        = list("#1e88e5","#42a5f5","#1565c0", is_today_thursday),
          "Wöchentlich (Freitag)"           = list("#1e88e5","#42a5f5","#1565c0",
                                                   today_day_german == "Freitag"),
          "14-tägig"                        = list("#3949ab","#5c6bc0","#283593", is_today_biwk_mon),
          "14-tägig (Mittwoch)"             = list("#3949ab","#5c6bc0","#283593", is_today_biwk_wed),
          "Monatlich"                       = list("#b064c4","#cb8fd8","#8e44ad", is_today_monthly_cycle),
          "Monatlich (Freitag)"             = list("#b064c4","#cb8fd8","#8e44ad",
                                                   today_day_german == "Freitag" && is_today_workday1),
          "Monatlich oder alle 2500 Proben" = list("#b064c4","#cb8fd8","#8e44ad", is_today_monthly_cycle),
          "Quartalsweise"                   = list("#6d4c41","#8d6e63","#4e342e", is_today_quarter1),
          "Alle 3 Monate oder alle 7500 Proben" = list("#6d4c41","#8d6e63","#4e342e", is_today_quarter1),
          "Am ersten Dienstag im Monat"     = list("#b064c4","#cb8fd8","#8e44ad", is_first_tuesday),
          "Am ersten Freitag im Monat"      = list("#b064c4","#cb8fd8","#8e44ad", is_first_friday),
          "Monatlich (Freitag, alle 4 Wochen)"  = list("#b064c4","#cb8fd8","#8e44ad", is_phadia_friday),
          "Monatlich (Dienstag, alle 4 Wochen)" = list("#b064c4","#cb8fd8","#8e44ad", is_analyzer_tuesday),
          "Monatlich (Mittwoch, alle 4 Wochen)" = list("#b064c4","#cb8fd8","#8e44ad", is_cobas_wednesday),
          "Monatlich (Mittwoch, mit Wochenwartung)" = list("#b064c4","#cb8fd8","#8e44ad", is_cs1_monthly),
          "Monatlich (Donnerstag, mit Wochenwartung)" = list("#b064c4","#cb8fd8","#8e44ad", is_cs2_monthly),
          "Bei Bedarf"                      = list("#90a4ae","#b0bec5","#607d8b", FALSE),
          "Wartung bei Bedarf"              = list("#90a4ae","#b0bec5","#607d8b", FALSE),
          "Nach jeder Migration:"           = list("#90a4ae","#b0bec5","#607d8b", TRUE)
        )
        if (hdr %in% c("Montag","Dienstag","Mittwoch","Donnerstag","Freitag","Samstag","Sonntag"))
          sched_styles[[hdr]] <- list("#1e88e5","#42a5f5","#1565c0", hdr == today_day_german)
        
        sty              <- sched_styles[[hdr]]
        is_today_relevant <- !is.null(sty) && isTRUE(sty[[4]])
        
        # Headers with no schedule entry (device sub-grouping labels, e.g.
        # "PFA (SN 00398)") and "as needed" schedules always show; every
        # other schedule header is hidden today unless it's actually due.
        always_show_header <- is.null(sty) || hdr %in% SCHEDULE_HEADERS_NO_DUE_DATE
        skip_section <- !always_show_header && !is_today_relevant
        cur_sched <- if (hdr %in% SCHEDULE_HEADER_NAMES) hdr else ""
        soon_hdr  <- ""
        if (skip_section && has_due_dates(hdr)) {
          nd <- next_due_within(hdr, Sys.Date() + 1L, EARLY_WINDOW_DAYS - 1L)
          if (!is.na(nd)) { soon_hdr <- hdr; soon_due <- nd }
        }
        if (skip_section) next
        
        header_style     <- ""
        if (!is.null(sty))
          header_style <- sprintf(
            "background:linear-gradient(135deg,%s 0%%,%s 100%%);
             color:white; padding:12px; margin:-5px 0 10px 0; border-radius:5px;
             font-weight:700; font-size:14px;
             box-shadow:0 2px 4px rgba(0,0,0,0.1);
             border-left:4px solid %s;%s",
            sty[[1]], sty[[2]], sty[[3]],
            if (is_today_relevant) "" else " opacity:0.55;"
          )
        
        # Compute the next due date for this schedule (if any).
        next_due_date <- switch(hdr,
                                "Monatlich"                       = next_28day_due(Sys.Date(), MONTHLY_CYCLE_ANCHOR),
                                "Monatlich oder alle 2500 Proben" = next_28day_due(Sys.Date(), MONTHLY_CYCLE_ANCHOR),
                                "Am ersten Dienstag im Monat"     = next_first_weekday_of_month(Sys.Date(), 2L),
                                "Am ersten Freitag im Monat"      = next_first_weekday_of_month(Sys.Date(), 5L),
                                "Monatlich (Freitag, alle 4 Wochen)"  = next_28day_due(Sys.Date(), PHADIA_FRIDAY_ANCHOR),
                                "Monatlich (Dienstag, alle 4 Wochen)" = next_28day_due(Sys.Date(), ANALYZER_TUESDAY_ANCHOR),
                                "Monatlich (Mittwoch, alle 4 Wochen)" = next_28day_due(Sys.Date(), COBAS_WEDNESDAY_ANCHOR),
                                "Monatlich (Mittwoch, mit Wochenwartung)" = next_28day_due(Sys.Date(), CS1_MONTHLY_ANCHOR),
                                "Monatlich (Donnerstag, mit Wochenwartung)" = next_28day_due(Sys.Date(), CS2_MONTHLY_ANCHOR),
                                "14-tägig (Mittwoch)"             = next_biweekly_wednesday(Sys.Date()),
                                "Wöchentlich"                     = next_monday(Sys.Date()),
                                "Wöchentlich (Montag)"            = next_monday(Sys.Date()),
                                "Wöchentlich (Mittwoch)"          = next_wednesday(Sys.Date()),
                                "Wöchentlich (Mittwoch, TD)"      = next_wednesday(Sys.Date()),
                                "Wöchentlich (Donnerstag)"        = next_thursday(Sys.Date()),
                                NA
        )
        next_due_label <- if (!is.na(next_due_date) && inherits(next_due_date, "Date"))
          sprintf("(f\u00e4llig am %s)", format_de_short(next_due_date))
        else NULL
        
        header_tag <- if (nzchar(header_style)) {
          tags$div(class = "task-header", style = header_style,
                   icon(if (is_today_relevant) "bell" else "calendar"),
                   " ", hdr,
                   if (is_today_relevant)
                     tags$span(style = "margin-left:8px; font-size:11px; opacity:0.9;",
                               "(heute fällig)"),
                   if (is_today_relevant && bulk_done_allowed(rv$current_device, hdr)) {
                     n_bulk <- length(section_task_rows(rv$data, r))
                     tags$button(type = "button", class = "wp-bulk-done",
                                 `data-row` = r, `data-n` = n_bulk,
                                 title = "Alle Aufgaben dieses Blocks als erledigt eintragen",
                                 icon("check-double"), sprintf(" Alle %d erledigt", n_bulk))
                   },
                   if (!is_today_relevant && !is.null(next_due_label))
                     tags$span(style = "margin-left:8px; font-size:11px;
                                        background:rgba(255,255,255,0.22);
                                        padding:2px 8px; border-radius:999px;
                                        font-weight:600;",
                               next_due_label))
        } else if (is_device_header) {
          tags$div(class = "task-header device-header", icon("microchip"), " ", hdr)
        } else {
          tags$div(class = "task-header", icon("cog"), " ", hdr)
        }
        
        # Flush any still-open collapsible section before starting a new header.
        if (collapse_active) {
          ui_list <- append(ui_list, list(
            tags$details(class = "task-collapse",
                         open = if (isTRUE(collapse_open)) NA else NULL,
                         tags$summary(collapse_header_tag),
                         collapse_buffer)
          ))
          collapse_active     <- FALSE
          collapse_open       <- FALSE
          collapse_header_tag <- NULL
          collapse_buffer     <- list()
        }
        
        # Cobas 8100's "Bei Bedarf" tasks are rarely needed day-to-day, so
        # they're tucked behind a click-to-expand section instead of
        # always taking up space in the list.
        if (identical(rv$current_device, "g3") && identical(hdr, "Bei Bedarf")) {
          collapse_active     <- TRUE
          collapse_header_tag <- header_tag
        } else if (is_oneg_task("", hdr)) {
          # O neg-Konserven: aufklappbar, Ruecksendetermin direkt im Header
          # (Rueckmeldung: der Block wirkte in der Tagesliste wie eine
          # taegliche Aufgabe). Klappt automatisch auf, wenn die Ruecksendung
          # in <= 4 Tagen faellig oder ueberfaellig ist.
          blk_end <- { nx <- which(nzchar(as.character(rv$data$Header)) & seq_len(nrows) > r)
                       if (length(nx)) nx[1] - 1L else nrows }
          exp_rows <- if (blk_end > r) (r + 1L):blk_end else integer(0)
          exp_d <- NULL
          for (er in exp_rows) {
            e <- task_expiry[[ as.character(er) ]]
            if (!is.null(e) && !is.na(e)) { exp_d <- e; break }
          }
          base_txt <- sub("[.]?[[:space:]]*Datum bitte markieren[.]?[[:space:]]*$", "", hdr)
          base_txt <- sub("[.][[:space:]]*$", "", base_txt)
          n_ret <- NA_integer_
          ret_txt <- if (is.null(exp_d)) {
            "(Rücksendung an das DRK: Verfallsdatum noch nicht eingetragen)"
          } else {
            ret   <- oneg_return_date(exp_d)
            n_ret <- as.integer(ret - Sys.Date())
            when  <- if (n_ret < 0L) sprintf("überfällig seit %d Tag%s", -n_ret, if (n_ret == -1L) "" else "en")
                     else if (n_ret == 0L) "heute" else if (n_ret == 1L) "morgen"
                     else sprintf("in %d Tagen", n_ret)
            sprintf("(Rücksendung an das DRK: %s (%s))", format_de_short(ret), when)
          }
          urgent <- !is.na(n_ret) && n_ret <= 4L
          collapse_active     <- TRUE
          collapse_open       <- urgent
          collapse_header_tag <- tags$div(
            class = "task-header",
            style = sprintf(
              "background:%s; color:white; padding:12px; margin:-5px 0 10px 0; border-radius:5px;
               font-weight:700; font-size:14px; box-shadow:0 2px 4px rgba(0,0,0,0.1);
               border-left:4px solid %s;",
              if (urgent) "linear-gradient(135deg,#c62828 0%,#e53935 100%)"
              else "linear-gradient(135deg,#455a64 0%,#607d8b 100%)",
              if (urgent) "#8e0000" else "#263238"),
            icon("truck-medical"), " ", base_txt, " ",
            tags$span(style = "font-weight:600; background:rgba(255,255,255,0.22);
                               padding:2px 8px; border-radius:999px; font-size:12.5px;",
                      ret_txt))
        } else {
          ui_list <- append(ui_list, list(header_tag))
        }
        
      } else {
        # ── TASK ROW ─────────────────────────────────────────────────────────
        if (skip_section) {
          if (nzchar(soon_hdr) && nzchar(task_text))
            soon_items[[length(soon_items) + 1L]] <-
              list(r = r, task = task_text, header = soon_hdr, due = soon_due)
          next
        }
        task_name <- if (nzchar(task_text)) task_text else paste0("Aufgabe ", r)
        done_id   <- paste0("task_done_",    r)
        opt_id    <- paste0("task_opt_",     r)
        rem_id    <- paste0("task_rem_",     r)
        nicht_id  <- paste0("task_nicht_",   r)
        
        existing_val <- existing_for_today[[ as.character(r) ]] %||% ""
        # Already done early (within the last 7 days)? Then show it as done
        # WITHOUT a checkbox -- a pre-ticked checkbox would save a new tick
        # for today with the viewer's initials.
        if (!nzchar(existing_val) && nzchar(cur_sched)) {
          ea <- early_entry_for(cur_sched, Sys.Date(), ent_by_row[[ as.character(r) ]])
          if (!is.null(ea)) {
            row_ui <- early_done_row(r, if (nzchar(task_text)) task_text else paste0("Aufgabe ", r),
                                     ea, Sys.Date())
            if (collapse_active) collapse_buffer <- append(collapse_buffer, list(row_ui))
            else ui_list <- append(ui_list, list(row_ui))
            next
          }
        }
        is_done      <- FALSE
        selected_opt <- ""
        if (nzchar(existing_val)) {
          v <- trimws(as.character(existing_val))
          if (startsWith(v, "\u2713")) {
            is_done <- TRUE
          } else {
            abbrev_map <- c(
              "WE"   = "WE (Wochenende)",
              "FT"   = "FT (Feiertag)",
              "Ø"    = "Ø (An diesem Tag wurden keine Analysen gestartet)",
              "W.e." = "W.e. (Wartungspunkt ist in einer größeren Wartung enthalten)",
              "ne"   = "ne (Nicht erforderlich (für die Rubrik \u201e bei Bedarf\"))",
              "D"    = "D (Gerät / Modul defekt)",
              "NE"   = "NE (Nicht erledigt \u2013 bitte Bemerkung eintragen)",
              "sB"   = "sB (Siehe Bemerkungen)",
              "sQ"   = "sQ (Siehe Quasi)"
            )
            selected_opt <- if (v %in% TASK_OPTIONS) v else abbrev_map[v] %||% ""
          }
        }
        
        rem_val      <- today_remarks[[ as.character(r) ]]$text %||% ""
        # Is this task currently marked "Nicht erledigt" (NE)?
        is_ne <- identical(selected_opt,
                           "NE (Nicht erledigt \u2013 bitte Bemerkung eintragen)")
        task_class   <- if (is_done) "task-item completed"
        else if (is_ne) "task-item nicht-erledigt"
        else "task-item"
        remark_class <- if (is_ne) "task-remark needs-remark" else "task-remark"
        state_cls    <- task_state_class(is_done, selected_opt)
        
        # ── Reminder logic ────────────────────────────────────────────────────
        t_time     <- extract_task_time(task_name)
        urgency    <- if (!is_done && !is.na(t_time))
          classify_task_urgency(t_time) else NA_character_
        time_badge <- urgency_badge(urgency, t_time)
        item_style <- if (is_ne) {
          "border-left-color:#d32f2f !important; background:#fdecea;"
        } else if (!is_done) {
          switch(urgency %||% "none",
                 due_now  = "border-left-color:#d32f2f !important; background:#fff5f5;",
                 upcoming = "border-left-color:#f57c00 !important; background:#fff8f0;",
                 overdue  = "border-left-color:#6d1a1a !important; background:#fdf0f0;",
                 ""
          )
        } else ""
        # ─────────────────────────────────────────────────────────────────────
        
        row_ui <- tags$div(
          class = task_class,
          id = paste0("task_row_", r),
          style = item_style,
          tags$div(class = "task-name",
                   icon(if (is_done) "clipboard-check" else "clipboard"),
                   " ", task_name, time_badge,
                   if (is_ne) tags$span(
                     style = "background:#d32f2f; color:#fff; padding:1px 8px;
                              border-radius:999px; font-size:11px; font-weight:700;
                              margin-left:8px; text-transform:uppercase;
                              letter-spacing:.3px;",
                     icon("xmark"), " Nicht erledigt") else NULL),
          tags$div(class = paste("task-controls", state_cls),
                   tags$div(class = "task-checkbox",
                            checkboxInput(done_id,
                                          label = if (is_done) {
                                            ini <- trimws(sub("^\u2713\\s*", "", trimws(existing_val)))
                                            if (nzchar(ini)) paste("Erledigt", ini) else "Erledigt"
                                          } else "Erledigt",
                                          value = is_done)),
                   tags$div(class = "task-nicht",
                            actionButton(nicht_id,
                                         label = tagList(icon("xmark"), " Nicht erledigt"),
                                         class = paste("btn btn-sm btn-nicht-erledigt",
                                                       if (state_cls == "state-notdone") "is-ne" else ""))),
                   tags$div(class = "task-select",
                            selectInput(opt_id, label = NULL,
                                        choices  = task_reason_choices(),
                                        selected = if (is_done) "" else selected_opt,
                                        selectize = FALSE)),
                   tags$div(class = remark_class,
                            textInput(rem_id, label = NULL, value = rem_val,
                                      placeholder = task_remark_placeholder(state_cls))),
                   tags$button(type = "button", class = "task-change", `data-row` = r,
                               title = "Auswahl zurücksetzen und neu wählen",
                               icon("rotate-left"), " Ändern")
          ),
          # Letzte fruehere Bemerkung zu dieser Aufgabe (z. B. "positiv" beim
          # Drogentest), damit man weiss, was beim letzten Mal war.
          {
            lr_i <- NULL   # Demo: keine 'Letzte Bemerkung'
            if (!is.null(lr_i)) {
              opt_txt <- if (!is.na(lr_i$opt) && nzchar(lr_i$opt)) paste0("[", lr_i$opt, "] ") else ""
              tags$div(
                style = "font-size:11px; color:#5f6b7a; margin:4px 0 0 2px;",
                icon("comment"), " Letzte Bemerkung (",
                format(lr_i$date, "%d.%m.%Y"),
                if (nzchar(lr_i$who)) paste0(", ", lr_i$who) else "", "): ",
                tags$span(style = "font-style:italic; color:#333;",
                          paste0(opt_txt, lr_i$text)))
            }
          },
          # O neg-Konserven: Verfallsdatum erfassen -> Ruecksendetermin anzeigen
          if (is_oneg_task(task_name, last_hdr)) {
            exp_d <- task_expiry[[ as.character(r) ]]
            ret_badge <- NULL
            if (!is.null(exp_d) && !is.na(exp_d)) {
              ret <- oneg_return_date(exp_d)
              n   <- as.integer(ret - Sys.Date())
              cols <- if (n < 0L) c("#fdecea", "#a02218") else if (n <= 4L) c("#fff4c2", "#7a5d00") else c("#e3f2fd", "#0d47a1")
              when <- if (n < 0L) sprintf("überfällig seit %d Tag%s", -n, if (n == -1L) "" else "en")
                      else if (n == 0L) "heute" else if (n == 1L) "morgen" else sprintf("in %d Tagen", n)
              ret_badge <- tags$span(
                style = sprintf("background:%s; color:%s; padding:2px 10px; border-radius:999px;
                                 font-size:12px; font-weight:700;", cols[1], cols[2]),
                icon("truck-medical"),
                sprintf(" Rücksendung an das DRK: %s (%s)", format_de_short(ret), when))
            }
            tags$div(
              class = "task-oneg",
              style = "display:flex; align-items:center; gap:8px; margin-top:6px; padding:8px 10px;
                       background:#f5faff; border-left:3px solid #1e88e5; border-radius:6px;
                       font-size:13px; flex-wrap:wrap;",
              tags$span(style = "font-weight:600; color:#1e3a5c;",
                        icon("calendar-day"), " Verfallsdatum der nächsten O neg-Konserve:"),
              dateInput(paste0("task_expiry_", r), label = NULL,
                        value = if (is.null(exp_d)) NA else exp_d,
                        format = "dd.mm.yyyy", language = "de", weekstart = 1, autoclose = TRUE),
              actionButton(paste0("task_expiry_save_", r),
                           label = tagList(icon("floppy-disk"), " Speichern"),
                           class = "btn btn-sm btn-save-remark"),
              ret_badge,
              tags$span(style = "font-size:11px; color:#1e3a5c; opacity:.85; width:100%;",
                        icon("info-circle"),
                        sprintf(" Rücksendung %d Tage vor dem Verfall. Nach der Rücksendung das Datum der nächsten Konserve eintragen.",
                                ONEG_RETURN_DAYS))
            )
          },
          # Fotometerlampe (CS 2): Datum des letzten Wechsels -> naechster Wechsel
          if (is_lamp_task(rv$current_device, task_name)) {
            ch_d <- task_meta_dates[[ as.character(r) ]]
            due_badge <- NULL
            if (!is.null(ch_d) && !is.na(ch_d)) {
              nxt <- lamp_next_due(ch_d)
              n   <- as.integer(nxt - Sys.Date())
              cols <- if (n < 0L) c("#fdecea", "#a02218") else if (n <= 4L) c("#fff4c2", "#7a5d00") else c("#e3f2fd", "#0d47a1")
              due_badge <- tags$span(
                style = sprintf("background:%s; color:%s; padding:2px 10px; border-radius:999px;
                                 font-size:12px; font-weight:700;", cols[1], cols[2]),
                icon("lightbulb"),
                sprintf(" Nächster Lampenwechsel: %s (%s)", format_de_short(nxt), due_when_text(n)))
            }
            tags$div(
              class = "task-oneg",
              style = "display:flex; align-items:center; gap:8px; margin-top:6px; padding:8px 10px;
                       background:#f5faff; border-left:3px solid #1e88e5; border-radius:6px;
                       font-size:13px; flex-wrap:wrap;",
              tags$span(style = "font-weight:600; color:#1e3a5c;",
                        icon("calendar-day"), " Lampe zuletzt gewechselt/kalibriert am:"),
              dateInput(paste0("task_lamp_", r), label = NULL,
                        value = if (is.null(ch_d)) NA else ch_d,
                        max = Sys.Date(),
                        format = "dd.mm.yyyy", language = "de", weekstart = 1, autoclose = TRUE),
              actionButton(paste0("task_lamp_save_", r),
                           label = tagList(icon("floppy-disk"), " Speichern"),
                           class = "btn btn-sm btn-save-remark"),
              due_badge,
              tags$span(style = "font-size:11px; color:#1e3a5c; opacity:.85; width:100%;",
                        icon("info-circle"),
                        sprintf(" Nächster Wechsel %d Tage (ca. 5 Wochen / 1000 Std.) nach dem eingetragenen Datum. Die Startseite erinnert daran. Nach jedem Wechsel das neue Datum eintragen.",
                                LAMP_INTERVAL_DAYS))
            )
          },
          if (is_last_replaced_task(task_name)) {
            date_id  <- paste0("task_lastrepl_",      r)
            date_btn <- paste0("task_lastrepl_save_", r)
            cur_date <- task_meta_dates[[ as.character(r) ]]
            if (is.null(cur_date) || is.na(cur_date)) cur_date <- NA
            # For COBAS Pro I/II compute the next-due Wednesday so the user
            # can see when the next replacement should happen.
            next_due  <- NA
            due_label <- NULL
            if (rv$current_device %in% c("g4", "g5") &&
                !is.null(cur_date) && !is.na(cur_date)) {
              months <- extract_replacement_months(task_name)
              next_due <- replacement_next_due(cur_date, months)
              if (!is.na(next_due)) {
                overdue_n <- as.integer(Sys.Date() - next_due)
                badge_bg  <- if (overdue_n < 0L) "#e3f2fd"
                else if (overdue_n == 0L) "#fff3cd"
                else "#fdecea"
                badge_fg  <- if (overdue_n < 0L) "#0d47a1"
                else if (overdue_n == 0L) "#7a5d00"
                else "#a02218"
                txt <- if (overdue_n < 0L)
                  sprintf("N\u00e4chster Austausch: %s",
                          format_de_short(next_due))
                else if (overdue_n == 0L)
                  sprintf("Heute f\u00e4llig (%s)",
                          format_de_short(next_due))
                else
                  sprintf("\u00dcberf\u00e4llig seit %d Tag%s (%s)",
                          overdue_n,
                          ifelse(overdue_n == 1L, "", "en"),
                          format_de_short(next_due))
                due_label <- tags$span(
                  style = sprintf(
                    "background:%s; color:%s; padding:2px 8px; border-radius:999px;
                     font-size:12px; font-weight:700; margin-left:8px;",
                    badge_bg, badge_fg),
                  icon("calendar-week"), " ", txt
                )
              }
            }
            tags$div(class = "task-lastreplaced",
                     style = "display:flex; align-items:center; gap:8px; margin-top:6px;
                       padding:8px 10px; background:#f5faff; border-left:3px solid #1e88e5;
                       border-radius:6px; font-size:13px; flex-wrap:wrap;",
                     tags$span(style = "font-weight:600; color:#1e3a5c;",
                               icon("calendar-day"), " Zuletzt getauscht am:"),
                     dateInput(date_id, label = NULL,
                               value = if (is.na(cur_date)) NA else cur_date,
                               max = Sys.Date(),
                               format = "dd.mm.yyyy", language = "de",
                               weekstart = 1, autoclose = TRUE),
                     actionButton(date_btn,
                                  label = tagList(icon("floppy-disk"), " Speichern"),
                                  class = "btn btn-sm btn-save-remark"),
                     if (rv$current_device %in% c("g4", "g5"))
                       tags$span(style = "font-size:11px; color:#1e3a5c; opacity:0.85;
                                    margin-left:4px;",
                                 icon("info-circle"),
                                 " Tats\u00e4chlichen Tauschtag eintragen. Der n\u00e4chste Termin ist immer ein Mittwoch (bei Feiertag n\u00e4chster Werktag)."),
                     due_label
            )
          }
        )
        
        if (collapse_active) {
          collapse_buffer <- append(collapse_buffer, list(row_ui))
        } else {
          ui_list <- append(ui_list, list(row_ui))
        }
      }   # end task row
    }     # end for loop
    
    # Flush a collapsible section that ran to the end of the table.
    if (collapse_active) {
      ui_list <- append(ui_list, list(
        tags$details(class = "task-collapse",
                     open = if (isTRUE(collapse_open)) NA else NULL,
                     tags$summary(collapse_header_tag),
                     collapse_buffer)
      ))
    }

    # ── Demnaechst faellig: vorzeitig erledigen ─────────────────────────────
    # Tasks due within the next 7 days. Ticked here (= today), the entry
    # counts for the upcoming due date (see early_entry_for()). Uses the same
    # input ids/observers as the daily list, so saving works as usual.
    if (length(soon_items)) {
      soon_rows <- lapply(soon_items, function(it) {
        r  <- it$r
        ea <- early_entry_for(it$header, it$due, ent_by_row[[ as.character(r) ]])
        if (!is.null(ea)) return(early_done_row(r, it$task, ea, it$due))
        tags$div(
          class = "task-item", id = paste0("task_row_", r),
          tags$div(class = "task-name", icon("clipboard"), " ", it$task,
                   tags$span(class = "soon-badge", icon("calendar-day"), " ",
                             sprintf("%s · fällig am %s", it$header, format_de_short(it$due)))),
          # Kommentarfeld immer sichtbar (nicht erst nach dem Haken) -- eigene
          # Klasse statt .task-controls, damit es nicht ausgeblendet wird.
          tags$div(class = "soon-controls",
                   tags$div(class = "task-checkbox",
                            checkboxInput(paste0("task_done_", r), label = "Vorzeitig erledigt", value = FALSE)),
                   tags$div(class = "task-remark",
                            textInput(paste0("task_rem_", r), label = NULL,
                                      value = today_remarks[[ as.character(r) ]]$text %||% "",
                                      placeholder = "Kommentar (optional), z. B. was vorbereitet oder erledigt wurde ...")))
        )
      })
      ui_list <- append(ui_list, list(tags$details(
        class = "soon-section",
        tags$summary(icon("calendar-week"),
                     sprintf(" Demnächst fällig – vorzeitig erledigen (%d)", length(soon_items))),
        tags$div(style = "font-size:12px; color:#455a64; margin:6px 0 10px;",
                 "Aufgaben, die in den nächsten 7 Tagen fällig werden. Hier abgehakt, ",
                 "zählen sie für den nächsten Fälligkeitstermin und erscheinen dann nicht mehr als offen."),
        soon_rows
      )))
    }

    do.call(tagList, ui_list)
  })
  
  # ---- "Ändern" (1.10.0) ------------------------------------------------
  # Setzt die Wahl einer heutigen Aufgabe zurueck, damit ein versehentliches
  # "Erledigt"/"Nicht erledigt" neu gewaehlt werden kann. Gleiche Regel wie
  # beim Entfernen des Hakens: nur eigene Eintraege, Admins alle. Der Grund
  # (z. B. NE) wird geloescht, der Bemerkungstext bleibt.
  observeEvent(input$task_reset, {
    req(rv$current_device, rv$data)
    r <- suppressWarnings(as.integer(input$task_reset$row))
    req(length(r) == 1L, !is.na(r), r >= 1L, r <= nrow(rv$data))
    dev   <- rv$current_device
    # Tagesliste: heute. Ueberfaellige Aufgaben: der Faelligkeitstag (data-due),
    # hoechstens 31 Tage zurueck, nie in der Zukunft.
    today <- tryCatch(as.Date(input$task_reset$due %||% ""), error = function(e) as.Date(NA))
    if (length(today) != 1L || is.na(today) || today > Sys.Date()) today <- Sys.Date()
    req(today >= Sys.Date() - 31L)
    day   <- as.integer(format(today, "%d"))
    mon   <- as.integer(format(today, "%m"))
    yr    <- as.integer(format(today, "%Y"))
    who   <- rv$user_initials %||% rv$user
    is_admin <- identical(rv$role, "admin")
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    stored <- trimws(read_cell_value(con, dev, r, day, mon, yr))
    n <- if (nzchar(stored))
      delete_cell_if_owner(con, dev, r, day, who, is_admin, month = mon, year = yr) else 0L
    if (nzchar(stored) && n == 0L) {
      showNotification(paste("Dieser Eintrag wurde von einer anderen Person gemacht",
                             "und kann nur von ihr oder einem Admin geändert werden."),
                       type = "warning", duration = 6)
    } else {
      rem <- tryCatch(load_remarks_for_date(con, dev, today), error = function(e) data.frame())
      rem <- if (nrow(rem)) rem[rem$row_index == r, , drop = FALSE] else rem
      # Grund (z. B. NE) und Vermerk "Nachgeholt am ..." entfernen, eigener
      # Text bleibt.
      if (nrow(rem) && (nzchar(trimws(rem$option_code[1] %||% "")) ||
                        grepl(LATE_NOTE_RE, trimws(rem$remark_text[1] %||% ""))))
        tryCatch(upsert_remark(con, dev, r, today,
                               strip_late_note(rem$remark_text[1] %||% ""), "",
                               who = rem$updated_by[1] %||% who, actor = who),
                 error = function(e) NULL)
      rv$remarks_rev <- isolate(rv$remarks_rev) + 1L
    }
    rv$table_status  <- load_cell_status_current(con, dev)
    rv$entries_rev   <- isolate(rv$entries_rev) + 1L
    rv$tasks_refresh <- isolate(rv$tasks_refresh) + 1L
  })

  # ---- "Alle erledigt" fuer einen Wartungsblock (1.10.0, COBAS Pro) ---------
  # Traegt fuer jede Aufgabe des Blocks einen eigenen Haken von heute ein.
  # Aufgaben, die heute schon einen Eintrag haben (erledigt oder ein Grund
  # wie NE), bleiben unveraendert.
  observeEvent(input$bulk_done, {
    req(rv$authed, rv$current_device, rv$data)
    hr <- suppressWarnings(as.integer(input$bulk_done$row))
    req(length(hr) == 1L, !is.na(hr), hr >= 1L, hr <= nrow(rv$data))
    dev <- rv$current_device
    hdr <- as.character(rv$data$Header[hr])
    req(bulk_done_allowed(dev, hdr), isTRUE(is_header_due_on(hdr, Sys.Date())))
    rows <- section_task_rows(rv$data, hr)
    req(length(rows))
    today <- as.integer(format(Sys.Date(), "%d"))
    who   <- rv$user_initials %||% rv$user
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    st <- tryCatch(load_cell_status_current(con, dev), error = function(e) data.frame())
    has_entry <- function(rr) {
      if (!is.data.frame(st) || !nrow(st)) return(FALSE)
      v <- st$value_text[st$row_index == rr & st$day == today]
      length(v) > 0L && nzchar(trimws(as.character(v[1])))
    }
    todo <- rows[!vapply(rows, has_entry, logical(1))]
    for (rr in todo)
      upsert_cell(con, dev, rr, today, paste0("\u2713 (", who, ")"), who)
    skipped <- length(rows) - length(todo)
    showNotification(
      paste0(length(todo), " Aufgabe", if (length(todo) == 1L) "" else "n",
             " als erledigt eingetragen",
             if (skipped) sprintf(" (%d hatte%s schon einen Eintrag)", skipped,
                                  if (skipped == 1L) "" else "n") else "", "."),
      type = "message", duration = 5)
    rv$table_status  <- load_cell_status_current(con, dev)
    rv$entries_rev   <- isolate(rv$entries_rev) + 1L
    rv$tasks_refresh <- isolate(rv$tasks_refresh) + 1L
  })

  # ---- Seitenleiste der taeglichen Aufgaben (1.10.0) -----------------------
  # Rueckmeldung: die Tagesliste wirkte leer. Rechts daneben: Fortschritt von
  # heute, Monatskalender mit den Wartungsterminen dieses Geraets und die
  # naechsten Termine. Nur Anzeige -- keine Eingaben, keine Namen.
  DE_MONTHS <- c("Januar", "Februar", "März", "April", "Mai", "Juni", "Juli",
                 "August", "September", "Oktober", "November", "Dezember")
  daily_cal_offset <- reactiveVal(0L)
  observeEvent(input$daily_cal_nav, {
    step <- suppressWarnings(as.integer(input$daily_cal_nav$step))
    if (is.na(step) || step == 0L) daily_cal_offset(0L)
    else daily_cal_offset(max(-12L, min(12L, daily_cal_offset() + step)))
  })
  observeEvent(rv$current_device, daily_cal_offset(0L), ignoreInit = TRUE)

  output$daily_side <- renderUI({
    req(rv$current_device, rv$data)
    today <- Sys.Date()
    df    <- rv$data
    hdrs  <- as.character(df$Header)
    tasks <- if ("Task" %in% names(df)) as.character(df$Task) else rep("", nrow(df))
    nav   <- function(step, label, title)
      tags$button(type = "button", class = "wp-cal-nav", title = title,
                  onclick = sprintf("Shiny.setInputValue('daily_cal_nav',{step:%d,n:Date.now()},{priority:'event'})", step),
                  label)

    # Fortschritt heute (gleiche Regel wie die Tagesliste)
    cs <- rv$table_status %||% data.frame()
    done_rows <- if (nrow(cs))
      cs$row_index[cs$day == as.integer(format(today, "%d")) &
                     nzchar(trimws(as.character(cs$value_text)))] else integer(0)
    cur <- ""; n_due <- 0L; n_done <- 0L
    for (r in seq_len(nrow(df))) {
      if (nzchar(hdrs[r])) { cur <- hdrs[r]; next }
      if (!nzchar(tasks[r]) || !is_task_relevant_on(cur, today)) next
      n_due <- n_due + 1L
      if (r %in% done_rows) n_done <- n_done + 1L
    }
    pct <- if (n_due) round(100 * n_done / n_due) else 0

    # Monatskalender
    off <- daily_cal_offset()
    ym  <- as.integer(format(today, "%Y")) * 12L + as.integer(format(today, "%m")) - 1L + off
    yy  <- ym %/% 12L; mm <- ym %% 12L + 1L
    first <- as.Date(sprintf("%04d-%02d-01", yy, mm))
    nxt   <- if (mm == 12L) as.Date(sprintf("%04d-01-01", yy + 1L))
             else as.Date(sprintf("%04d-%02d-01", yy, mm + 1L))
    days  <- seq(first, nxt - 1L, by = "day")
    due   <- schedule_due_by_day(hdrs, days, is_header_due_on)
    ctx   <- task_row_context(hdrs, tasks)
    lead  <- as.integer(format(first, "%u")) - 1L
    cells <- c(
      lapply(c("Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"), function(x) tags$div(class = "dow", x)),
      lapply(seq_len(lead), function(i) tags$div()),
      lapply(seq_along(days), function(i) {
        d <- days[i]; f <- due[[i]]
        tags$div(
          class = paste(c("day", if (as.integer(format(d, "%u")) >= 6L) "we",
                          if (length(f)) "due", if (d == today) "today",
                          if (d < today) "past"), collapse = " "),
          style = calendar_cell_style(f),
          title = paste(c(paste0(format(d, "%d.%m.%Y"),
                                 if (length(f)) paste0(" – ", paste(SCHEDULE_FAMILY_LABELS[f], collapse = " + "))
                                 else ""),
                          if (length(f)) due_task_lines(ctx, d, is_header_due_on)),
                        collapse = "\n"),
          as.integer(format(d, "%d")))
      }))
    dev_fams <- unique(stats::na.omit(vapply(unique(hdrs[nzchar(hdrs)]), schedule_family,
                                             character(1), USE.NAMES = FALSE)))
    dev_fams <- names(SCHEDULE_FAMILY_LABELS)[names(SCHEDULE_FAMILY_LABELS) %in% dev_fams]
    legend <- tags$div(class = "wp-legend",
      lapply(dev_fams, function(f) tags$div(
        tags$span(class = "wp-sw", style = calendar_cell_style(f)), SCHEDULE_FAMILY_LABELS[[f]])),
      if (length(dev_fams) > 1L) tags$div(
        tags$span(class = "wp-sw", style = calendar_cell_style(dev_fams[1:2])),
        "Mehrere Wartungen am selben Tag"),
      if (!length(dev_fams)) "Dieses Gerät hat nur tägliche Aufgaben bzw. Aufgaben bei Bedarf.")

    # Naechste Termine (heute + 120 Tage, hoechstens 5)
    up_days <- seq(today, today + 120L, by = "day")
    up_due  <- schedule_due_by_day(hdrs, up_days, is_header_due_on)
    hit     <- which(lengths(up_due) > 0L)[seq_len(min(5L, sum(lengths(up_due) > 0L)))]
    next_list <- if (length(hit)) tags$ul(class = "wp-next", lapply(hit, function(i) {
      d <- up_days[i]; f <- up_due[[i]]
      g <- due_groups_on(ctx, d, is_header_due_on)
      tags$li(title = paste(due_task_lines(ctx, d, is_header_due_on), collapse = "\n"),
              tags$span(class = "wp-sw", style = calendar_cell_style(f)),
              tags$span(if (d == today) tags$b("Heute") else format_de_short(d),
                        " · ", paste(SCHEDULE_FAMILY_LABELS[f], collapse = " + "),
                        if (length(g)) tags$span(class = "wp-next-grp",
                                                 paste0(" (", paste(g, collapse = ", "), ")"))))
    })) else tags$div(class = "side-sub", "Keine Termine in den nächsten 4 Monaten.")

    tagList(
      tags$div(class = "side-card",
        tags$h4(tags$span(icon("list-check"), " Heute"),
                tags$span(class = "side-sub",
                          if (n_due) sprintf("%d von %d erledigt", n_done, n_due)
                          else "keine fälligen Aufgaben")),
        if (n_due) tags$div(class = "side-progress", tags$span(style = sprintf("width:%d%%;", pct)))),
      tags$div(class = "side-card",
        tags$h4(nav(-1L, "‹", "Vormonat"),
                tags$span(sprintf("%s %d", DE_MONTHS[mm], yy)),
                nav(1L, "›", "Nächster Monat")),
        tags$div(class = "wp-cal", cells),
        legend,
        if (off != 0L) tags$button(type = "button", class = "wp-cal-today",
                                   onclick = "Shiny.setInputValue('daily_cal_nav',{step:0,n:Date.now()},{priority:'event'})",
                                   icon("rotate-left"), " Zum aktuellen Monat")),
      tags$div(class = "side-card",
        tags$h4(tags$span(icon("calendar-week"), " Nächste Termine")),
        next_list)
    )
  })

  # Refresh tasks button
  observeEvent(input$refresh_tasks, {
    req(rv$current_device)
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    rv$table_status <- load_cell_status_current(con, rv$current_device)
    rv$tasks_refresh <- isolate(rv$tasks_refresh) + 1L
    showNotification("Aufgaben aktualisiert", type = "message", duration = 2)
  })
  
  # ---- Admin: add a new task to any device ---------------------------------
  # Distinct schedule headers in a device's table (excludes device-section
  # headers which we treat as anything not matching a known schedule).
  # Reuses SCHEDULE_HEADER_NAMES (defined earlier) as the single source of
  # truth for recognized schedules, plus "Start-Up" which has no due-date
  # logic of its own but is still a valid admin-assignable section.
  KNOWN_SCHEDULES <- c(SCHEDULE_HEADER_NAMES, "Start-Up")
  schedule_headers_for_device <- function(con, device_id) {
    df <- tryCatch(load_device_table(con, device_id), error = function(e) NULL)
    if (is.null(df) || !nrow(df)) return(character(0))
    hdrs <- unique(df$Header[nzchar(df$Header)])
    intersect(hdrs, KNOWN_SCHEDULES)
  }
  # Insert a new empty task row (Header == "") under the LAST occurrence of
  # `header_text` in `df`, just before the next non-empty header (i.e. at the
  # end of that schedule's block).
  insert_task_under_header <- function(df, header_text, task_text) {
    if (is.null(df) || !nrow(df)) return(df)
    hdr_idx <- which(df$Header == header_text)
    if (!length(hdr_idx)) return(df)
    hi <- tail(hdr_idx, 1)
    later <- which(nzchar(df$Header))
    later <- later[later > hi]
    end_idx <- if (length(later)) min(later) - 1L else nrow(df)
    new_row <- df[hi, , drop = FALSE]
    new_row[1, ] <- ""
    new_row$Header <- ""
    new_row$Task   <- task_text
    before <- df[seq_len(end_idx), , drop = FALSE]
    after  <- if (end_idx < nrow(df)) df[(end_idx + 1L):nrow(df), , drop = FALSE] else df[0, , drop = FALSE]
    rbind(before, new_row, after)
  }
  
  output$admin_add_task_box <- renderUI({
    req(rv$authed)
    if (!identical(rv$role, "admin")) return(NULL)
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    devs <- tryCatch(
      DBI::dbGetQuery(con, "SELECT device_id, label FROM devices ORDER BY device_id"),
      error = function(e) data.frame(device_id = character(0), label = character(0))
    )
    devs <- devs[!(devs$device_id %in% RETIRED_DEVICE_IDS), , drop = FALSE]
    if (!nrow(devs)) {
      return(div(class = "alert alert-warning",
                 "Keine Geräte vorhanden \u2013 neue Aufgabe kann nicht hinzugefügt werden."))
    }
    dev_choices <- setNames(devs$device_id,
                            ifelse(nzchar(devs$label %||% ""),
                                   paste0(devs$label, " (", devs$device_id, ")"),
                                   devs$device_id))
    selected_dev <- rv$current_device %||% devs$device_id[1]
    box(width = 12, collapsible = TRUE, collapsed = FALSE,
        title = "Neue Aufgabe hinzufügen (Admin)",
        status = "warning", solidHeader = TRUE,
        fluidRow(
          column(4, selectInput("admin_new_task_device", "Gerät",
                                choices = dev_choices, selected = selected_dev)),
          column(4, uiOutput("admin_new_task_header_ui")),
          column(4, textInput("admin_new_task_text", "Aufgabe",
                              placeholder = "z. B. Filter wechseln"))
        ),
        actionButton("admin_add_task_btn", "Aufgabe hinzufügen",
                     class = "btn btn-warning", icon = icon("plus")),
        helpText("Die Aufgabe wird am Ende des gewählten Wartungsabschnitts eingefügt und sofort gespeichert.")
    )
  })
  
  output$admin_new_task_header_ui <- renderUI({
    req(rv$authed, identical(rv$role, "admin"))
    did <- input$admin_new_task_device %||% rv$current_device
    req(did)
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    hdrs <- schedule_headers_for_device(con, did)
    if (!length(hdrs)) {
      return(tagList(
        selectInput("admin_new_task_header", "Wartungsabschnitt", choices = character(0)),
        helpText("Keine Wartungsabschnitte für dieses Gerät gefunden.")
      ))
    }
    selectInput("admin_new_task_header", "Wartungsabschnitt", choices = hdrs)
  })
  
  observeEvent(input$admin_add_task_btn, {
    req(rv$authed)
    if (!identical(rv$role, "admin")) {
      showNotification("Nur Admins können Aufgaben hinzufügen.", type = "error"); return()
    }
    did   <- input$admin_new_task_device
    hdr   <- input$admin_new_task_header
    task  <- trimws(input$admin_new_task_text %||% "")
    if (is.null(did) || !nzchar(did)) {
      showNotification("Bitte ein Gerät wählen.", type = "error"); return()
    }
    if (is.null(hdr) || !nzchar(hdr)) {
      showNotification("Bitte einen Wartungsabschnitt wählen.", type = "error"); return()
    }
    if (!nzchar(task)) {
      showNotification("Bitte einen Aufgabennamen eingeben.", type = "error"); return()
    }
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    df  <- tryCatch(load_device_table(con, did) %||% create_initial_table(did),
                    error = function(e) NULL)
    if (is.null(df) || !nrow(df)) {
      showNotification("Gerätetabelle konnte nicht geladen werden.", type = "error"); return()
    }
    if (!any(df$Header == hdr)) {
      showNotification(sprintf("Abschnitt '%s' existiert für dieses Gerät nicht.", hdr),
                       type = "error"); return()
    }
    df_new <- insert_task_under_header(df, hdr, task)
    tryCatch({
      save_device_table(con, did, df_new, rv$user %||% "<admin>")
      showNotification(sprintf("Aufgabe in '%s' hinzugefügt.", hdr), type = "message")
      updateTextInput(session, "admin_new_task_text", value = "")
      # If admin edited the currently-open device, refresh in-memory data
      # so the new task appears immediately on the checklist.
      if (identical(did, rv$current_device)) {
        rv$data <- order_cols(df_new)
        rv$table_status <- load_cell_status_current(con, did)
        rv$tasks_refresh <- isolate(rv$tasks_refresh) + 1L
      }
    }, error = function(e) {
      showNotification(paste("Fehler beim Speichern:", conditionMessage(e)), type = "error")
    })
  })
  
  
  # Row moves (compute_move_remap, remap_row_indices, move_task_to_header)
  # live at top level, next to load_device_table(), so the one-time plan
  # migrations can use them too.

  # ---- Admin diagnostic: inspect raw cell_status/remark history for a device ----
  # Built to investigate the "wrong initials in Monatsübersicht" report: shows
  # exactly what's stored (row_index, day, value_text, updated_by, updated_at)
  # so a mismatch between the task now at that row and who the DB says touched
  # it becomes visible directly, instead of guessing from code alone.
  # ---- Admin: rebuild ONE device's task structure from the template -------
  # Safe, explicit, on-demand replacement for the old blanket auto-DELETE.
  # Use this when a device's stored task table is structurally broken/stale
  # (e.g. tasks showing in wrong columns from an old malformed save). It
  # replaces ONLY the task structure (headers + task texts) from the current
  # template; it does NOT touch device_cell_status / remarks (the actual
  # checkmark & remark history). If the template's row layout differs from
  # the stored one, history alignment is the same concern as any structural
  # edit -- so this warns explicitly and is gated behind a confirmation.
  # ---- Admin: "Alle Aufgaben sehen" -- every task across all devices with
  # its schedule (when/day due) and next due date. Read-only overview. -------
  output$admin_all_tasks_box <- renderUI({
    req(rv$authed)
    if (!identical(rv$role, "admin")) return(tags$p("Nur für Administratoren."))
    rv$tasks_refresh  # refresh if structure changes in-session
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    devs <- tryCatch(
      DBI::dbGetQuery(con, "SELECT device_id, label FROM devices ORDER BY device_id"),
      error = function(e) data.frame(device_id = character(0), label = character(0)))
    devs <- devs[!(devs$device_id %in% RETIRED_DEVICE_IDS), , drop = FALSE]
    if (!nrow(devs)) return(tags$p("Keine Geräte gefunden."))
    label_of <- setNames(devs$label, devs$device_id)
    
    # Same Arbeitsplatz grouping as the Geräte-Übersicht hub page.
    arbeitsplaetze <- list(
      list(name = "Arbeitsplatz 1 \u2013 H\u00e4matologie",            devices = c("g7", "g15")),
      list(name = "Arbeitsplatz 2 \u2013 Gerinnung",              devices = c("g1", "g6", "g16", "g11")),
      list(name = "Arbeitsplatz 3 \u2013 Klinische Chemie",       devices = c("g4", "g5", "g9")),
      list(name = "Arbeitsplatz 4 \u2013 Immunologie / Allergie", devices = c("g2", "g8", "g10")),
      list(name = "Arbeitsplatz 5 \u2013 Cobas 8100",             devices = c("g3", "g17"))
    )
    
    # Detect devices whose STORED structure differs from the current
    # template (headers + task texts). This is the usual cause of "the
    # overview shows the wrong Fälligkeit": the code/template was updated but
    # the device's saved table in the database is still the old version.
    # Read-only check -- it only flags; the admin fixes it with the rebuild
    # tool. (Header+Task signature ignores the day columns / history.)
    struct_sig <- function(df) {
      if (is.null(df) || !nrow(df)) return("")
      paste(paste0(as.character(df$Header), "\u241f", as.character(df$Task)),
            collapse = "\u2016")
    }
    stale_devices <- character(0)
    for (dd in devs$device_id) {
      stored <- tryCatch(load_device_table(con, dd), error = function(e) NULL)
      if (is.null(stored)) next  # never saved yet -> builds from template on open
      tmpl <- tryCatch(create_initial_table(dd), error = function(e) NULL)
      if (is.null(tmpl)) next
      if (!identical(struct_sig(stored), struct_sig(tmpl))) {
        stale_devices <- c(stale_devices, dd)
      }
    }
    stale_banner <- if (length(stale_devices)) {
      lbls <- vapply(stale_devices, function(d)
        unname(label_of[[d]] %||% d), character(1))   # Demo: ohne Geraete-Kennung
      tags$div(
        style = "background:#fff3cd; border:1px solid #ffe08a; color:#7a5c00;
                 border-radius:8px; padding:12px 16px; margin-bottom:16px;",
        tags$div(style = "font-weight:700; margin-bottom:4px;",
                 icon("triangle-exclamation"),
                 " Veraltete Aufgaben-Struktur erkannt"),
        tags$div(style = "font-size:13px;",
                 "Bei folgenden Geräten weicht die gespeicherte Struktur von der ",
                 "aktuellen Vorlage ab \u2013 die angezeigte Fälligkeit kann dadurch ",
                 "falsch sein: ",
                 tags$b(paste(lbls, collapse = ", ")), ". ",
                 "Bitte unter \u201eNeue Aufgabe hinzufügen\u201c \u2192 \u201eAufgaben-Struktur ",
                 "aus Vorlage neu aufbauen\u201c für diese Geräte aktualisieren.")
      )
    } else NULL
    
    # Build the task table for a single device (returns a box, or NULL).
    render_device_block <- function(did) {
      label <- label_of[[did]] %||% did
      df <- tryCatch(load_device_table(con, did) %||% create_initial_table(did),
                     error = function(e) NULL)
      if (is.null(df) || !nrow(df)) return(NULL)
      cur_hdr <- ""
      trows <- list()
      for (i in seq_len(nrow(df))) {
        h <- as.character(df$Header[i])
        if (nzchar(h)) { cur_hdr <- h; next }
        tk <- as.character(df$Task[i])
        if (!nzchar(tk)) next
        when_txt <- schedule_when_text(cur_hdr)
        if (!nzchar(when_txt)) when_txt <- cur_hdr
        nd <- tryCatch(schedule_next_due(cur_hdr), error = function(e) as.Date(NA))
        nd_txt <- if (!is.na(nd)) format_de_short(nd) else "\u2013"
        trows[[length(trows) + 1L]] <- tags$tr(
          tags$td(style = "padding:4px 10px 4px 0; vertical-align:top;", tk),
          tags$td(style = "padding:4px 10px 4px 0; vertical-align:top; white-space:nowrap;",
                  tags$span(style = "background:#eef2f7; color:#003B73; padding:1px 8px;
                                     border-radius:4px; font-size:12px; font-weight:600;",
                            when_txt)),
          tags$td(style = "padding:4px 0; vertical-align:top; white-space:nowrap; color:#555;",
                  nd_txt)
        )
      }
      if (!length(trows)) return(NULL)
      box(width = 12, collapsible = TRUE, collapsed = TRUE,
          title = sprintf("%s \u2013 %d Aufgaben",   # Demo: ohne Geraete-Kennung
                          if (nzchar(label)) label else did, length(trows)),   # Demo: ohne Geraete-Kennung
          status = "primary", solidHeader = FALSE,
          tags$table(
            style = "width:100%; border-collapse:collapse; font-size:13px;",
            tags$thead(tags$tr(
              tags$th(style = "text-align:left; padding:4px 10px 6px 0; border-bottom:2px solid #dee2e6;", "Aufgabe"),
              tags$th(style = "text-align:left; padding:4px 10px 6px 0; border-bottom:2px solid #dee2e6;", "Fälligkeit"),
              tags$th(style = "text-align:left; padding:4px 0 6px 0; border-bottom:2px solid #dee2e6;", "Nächster Termin")
            )),
            tags$tbody(trows)
          )
      )
    }
    
    assigned <- unlist(lapply(arbeitsplaetze, `[[`, "devices"))
    ap_sections <- lapply(arbeitsplaetze, function(ap) {
      dev_blocks <- Filter(Negate(is.null),
                           lapply(intersect(ap$devices, devs$device_id), render_device_block))
      if (!length(dev_blocks)) return(NULL)
      tagList(
        tags$h4(style = "margin:22px 0 10px; color:#003B73; border-bottom:2px solid #003B73;
                         padding-bottom:4px;",
                icon("layer-group"), " ", ap$name),
        dev_blocks
      )
    })
    ap_sections <- Filter(Negate(is.null), ap_sections)
    
    # Any device not assigned to an Arbeitsplatz -> "Sonstige Geräte".
    other_ids <- setdiff(devs$device_id, assigned)
    other_blocks <- Filter(Negate(is.null), lapply(other_ids, render_device_block))
    if (length(other_blocks)) {
      ap_sections <- c(ap_sections, list(tagList(
        tags$h4(style = "margin:22px 0 10px; color:#555; border-bottom:2px solid #999;
                         padding-bottom:4px;",
                icon("layer-group"), " Sonstige Geräte"),
        other_blocks
      )))
    }
    
    if (!length(ap_sections)) return(tags$p("Keine Aufgaben gefunden."))
    tagList(
      stale_banner,
      tags$p(style = "color:#555; margin-bottom:14px;",
             icon("circle-info"),
             " Überblick über alle definierten Aufgaben je Gerät \u2013 nach Arbeitsplatz ",
             "gruppiert wie auf der Geräte-Übersicht. Nur-Lese-Ansicht."),
      ap_sections
    )
  })
  
  output$admin_rebuild_box <- renderUI({
    req(rv$authed)
    if (!identical(rv$role, "admin")) return(NULL)
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    devs <- tryCatch(
      DBI::dbGetQuery(con, "SELECT device_id, label FROM devices ORDER BY device_id"),
      error = function(e) data.frame(device_id = character(0), label = character(0))
    )
    devs <- devs[!(devs$device_id %in% RETIRED_DEVICE_IDS), , drop = FALSE]
    if (!nrow(devs)) return(NULL)
    dev_choices <- setNames(devs$device_id,
                            ifelse(nzchar(devs$label %||% ""),
                                   paste0(devs$label, " (", devs$device_id, ")"),
                                   devs$device_id))
    box(width = 12, collapsible = TRUE, collapsed = TRUE,
        title = "Aufgaben-Struktur aus Vorlage neu aufbauen (Admin)",
        status = "danger", solidHeader = TRUE,
        fluidRow(
          column(6, selectInput("admin_rebuild_device", "Gerät",
                                choices = dev_choices,
                                selected = rv$current_device %||% devs$device_id[1]))
        ),
        actionButton("admin_rebuild_btn", "Struktur neu aufbauen",
                     class = "btn btn-danger", icon = icon("rotate")),
        helpText("Ersetzt NUR die Aufgaben-Struktur (Überschriften + Aufgabentexte) dieses ",
                 "Geräts durch die aktuelle Vorlage. Haken/Bemerkungen (Historie) werden NICHT ",
                 "gelöscht. Nur verwenden, wenn eine Tabelle beschädigt ist (z. B. Aufgaben in ",
                 "falschen Spalten). Bei geänderter Zeilenanzahl kann sich die Zuordnung alter ",
                 "Haken zu Aufgaben verschieben.")
    )
  })
  
  observeEvent(input$admin_rebuild_btn, {
    req(rv$authed)
    if (!identical(rv$role, "admin")) {
      showNotification("Nur Admins.", type = "error"); return()
    }
    did <- input$admin_rebuild_device
    req(did)
    showModal(modalDialog(
      title = "Struktur neu aufbauen?",
      paste0("Die Aufgaben-Struktur von '", did, "' wird durch die aktuelle Vorlage ersetzt. ",
             "Haken und Bemerkungen bleiben erhalten, können sich aber anderen Aufgaben zuordnen, ",
             "falls sich die Zeilenreihenfolge geändert hat. Fortfahren?"),
      footer = tagList(
        modalButton("Abbrechen"),
        actionButton("admin_rebuild_confirm", "Ja, neu aufbauen", class = "btn btn-danger")
      ),
      easyClose = TRUE
    ))
  })
  
  observeEvent(input$admin_rebuild_confirm, {
    req(rv$authed, identical(rv$role, "admin"))
    did <- input$admin_rebuild_device
    if (is.null(did) || !nzchar(did)) { removeModal(); return() }
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    tryCatch({
      fresh <- create_initial_table(did)
      save_device_table(con, did, fresh, rv$user %||% "<admin>")
      removeModal()
      showNotification(sprintf("Struktur von '%s' aus Vorlage neu aufgebaut.", did),
                       type = "message")
      if (identical(did, rv$current_device)) {
        rv$data <- order_cols(fresh)
        rv$table_status <- load_cell_status_current(con, did)
        rv$tasks_refresh <- isolate(rv$tasks_refresh) + 1L
      }
    }, error = function(e) {
      removeModal()
      showNotification(paste("Fehler:", conditionMessage(e)), type = "error")
    })
  })
  
  output$admin_diag_box <- renderUI({
    req(rv$authed)
    if (!identical(rv$role, "admin")) return(NULL)
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    devs <- tryCatch(
      DBI::dbGetQuery(con, "SELECT device_id, label FROM devices ORDER BY device_id"),
      error = function(e) data.frame(device_id = character(0), label = character(0))
    )
    devs <- devs[!(devs$device_id %in% RETIRED_DEVICE_IDS), , drop = FALSE]
    if (!nrow(devs)) return(NULL)
    dev_choices <- setNames(devs$device_id,
                            ifelse(nzchar(devs$label %||% ""),
                                   paste0(devs$label, " (", devs$device_id, ")"),
                                   devs$device_id))
    box(width = 12, collapsible = TRUE, collapsed = TRUE,
        title = "Diagnose: Rohdaten je Aufgabe (Admin)",
        status = "info", solidHeader = TRUE,
        fluidRow(
          column(4, selectInput("admin_diag_device", "Gerät",
                                choices = dev_choices,
                                selected = rv$current_device %||% devs$device_id[1])),
          column(4, numericInput("admin_diag_month", "Monat",
                                 value = as.integer(format(Sys.Date(), "%m")), min = 1, max = 12)),
          column(4, numericInput("admin_diag_year", "Jahr",
                                 value = as.integer(format(Sys.Date(), "%Y")), min = 2020, max = 2100))
        ),
        actionButton("admin_diag_run", "Rohdaten anzeigen", icon = icon("magnifying-glass")),
        tags$div(style = "margin-top:12px;", tableOutput("admin_diag_table")),
        helpText("Zeigt für jede gespeicherte Zelle: aktuelle Position (Zeile/Aufgabentext), Tag, ",
                 "gespeicherter Wert, wer ihn laut Datenbank gesetzt hat, und wann. Hilft zu erkennen, ",
                 "ob eine Zeile durch eine frühere Strukturänderung verschoben wurde.")
    )
  })
  
  observeEvent(input$admin_diag_run, {
    req(rv$authed, identical(rv$role, "admin"))
    did <- input$admin_diag_device
    mo  <- input$admin_diag_month
    yr  <- input$admin_diag_year
    req(did)
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    df <- tryCatch(load_device_table(con, did) %||% create_initial_table(did),
                   error = function(e) NULL)
    cs <- tryCatch(load_cell_status(con, did, mo, yr), error = function(e) NULL)
    if (is.null(df) || is.null(cs) || !nrow(cs)) {
      output$admin_diag_table <- renderTable({
        data.frame(Hinweis = "Keine Daten für diese Auswahl gefunden.")
      })
      return()
    }
    cur_hdr <- character(nrow(df))
    h <- ""
    for (i in seq_len(nrow(df))) {
      if (nzchar(df$Header[i])) h <- df$Header[i]
      cur_hdr[i] <- h
    }
    out <- data.frame(
      Zeile      = cs$row_index,
      Abschnitt  = ifelse(cs$row_index >= 1 & cs$row_index <= nrow(df),
                          cur_hdr[pmax(1, pmin(cs$row_index, nrow(df)))], NA),
      Aufgabe    = ifelse(cs$row_index >= 1 & cs$row_index <= nrow(df),
                          df$Task[pmax(1, pmin(cs$row_index, nrow(df)))], NA),
      Tag        = cs$day,
      Wert       = cs$value_text,
      Wer        = cs$updated_by,
      Zuletzt_am = format(as.POSIXct(cs$updated_at, tz = "Europe/Berlin"), "%Y-%m-%d %H:%M"),
      stringsAsFactors = FALSE
    )
    out <- out[order(out$Zeile, out$Tag), , drop = FALSE]
    output$admin_diag_table <- renderTable(out)
  })
  
  output$admin_edit_task_box <- renderUI({
    req(rv$authed)
    if (!identical(rv$role, "admin")) return(NULL)
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    devs <- tryCatch(
      DBI::dbGetQuery(con, "SELECT device_id, label FROM devices ORDER BY device_id"),
      error = function(e) data.frame(device_id = character(0), label = character(0))
    )
    devs <- devs[!(devs$device_id %in% RETIRED_DEVICE_IDS), , drop = FALSE]
    if (!nrow(devs)) return(NULL)
    dev_choices <- setNames(devs$device_id,
                            ifelse(nzchar(devs$label %||% ""),
                                   paste0(devs$label, " (", devs$device_id, ")"),
                                   devs$device_id))
    selected_dev <- rv$current_device %||% devs$device_id[1]
    box(width = 12, collapsible = TRUE, collapsed = FALSE,
        title = "Aufgabe bearbeiten (Admin)",
        status = "warning", solidHeader = TRUE,
        fluidRow(
          column(4, selectInput("admin_edit_task_device", "Gerät",
                                choices = dev_choices, selected = selected_dev)),
          column(8, uiOutput("admin_edit_task_picker_ui"))
        ),
        fluidRow(
          column(6, textInput("admin_edit_task_text", "Aufgabentext")),
          column(6, uiOutput("admin_edit_task_header_ui"))
        ),
        actionButton("admin_edit_task_save_btn", "Änderungen speichern",
                     class = "btn btn-warning", icon = icon("save")),
        actionButton("admin_delete_task_btn", "Aufgabe löschen",
                     class = "btn btn-danger", icon = icon("trash"),
                     style = "margin-left:8px;"),
        helpText("Ändert Text und/oder Wartungsabschnitt (Tag/Rhythmus) einer bestehenden Aufgabe. ",
                 "Wird der Abschnitt geändert, verschiebt sich die Aufgabe im Zeitplan; ihre bisherige ",
                 "Historie (Haken/Bemerkungen) wandert automatisch mit an die neue Stelle. ",
                 "Löschen entfernt die Aufgabe und ihre gesamte Historie unwiderruflich.")
    )
  })
  
  output$admin_edit_task_picker_ui <- renderUI({
    req(rv$authed, identical(rv$role, "admin"))
    did <- input$admin_edit_task_device %||% rv$current_device
    req(did)
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    df <- tryCatch(load_device_table(con, did) %||% create_initial_table(did),
                   error = function(e) NULL)
    if (is.null(df) || !nrow(df)) {
      return(selectInput("admin_edit_task_picker", "Aufgabe", choices = character(0)))
    }
    cur_hdr <- ""
    labels <- character(0)
    values <- character(0)
    for (i in seq_len(nrow(df))) {
      h <- df$Header[i]
      if (nzchar(h)) { cur_hdr <- h; next }
      t <- df$Task[i]
      if (!nzchar(t)) next
      labels <- c(labels, sprintf("[%s] %s", cur_hdr, t))
      values <- c(values, as.character(i))
    }
    if (!length(values)) {
      return(tagList(
        selectInput("admin_edit_task_picker", "Aufgabe", choices = character(0)),
        helpText("Keine Aufgaben für dieses Gerät gefunden.")
      ))
    }
    selectInput("admin_edit_task_picker", "Aufgabe", choices = setNames(values, labels))
  })
  
  output$admin_edit_task_header_ui <- renderUI({
    req(rv$authed, identical(rv$role, "admin"))
    selectInput("admin_edit_task_header", "Wartungsabschnitt (Tag/Rhythmus)",
                choices = KNOWN_SCHEDULES)
  })
  
  # Pre-fill text + header fields whenever the device or the picked task changes.
  observeEvent(list(input$admin_edit_task_device, input$admin_edit_task_picker), {
    did  <- input$admin_edit_task_device
    ridx <- suppressWarnings(as.integer(input$admin_edit_task_picker))
    req(did, !is.na(ridx))
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    df <- tryCatch(load_device_table(con, did) %||% create_initial_table(did),
                   error = function(e) NULL)
    if (is.null(df) || ridx < 1 || ridx > nrow(df)) return()
    updateTextInput(session, "admin_edit_task_text", value = df$Task[ridx] %||% "")
    cur_hdr <- ""
    for (i in seq_len(ridx)) if (nzchar(df$Header[i])) cur_hdr <- df$Header[i]
    updateSelectInput(session, "admin_edit_task_header", selected = cur_hdr)
  }, ignoreInit = TRUE)
  
  observeEvent(input$admin_edit_task_save_btn, {
    req(rv$authed)
    if (!identical(rv$role, "admin")) {
      showNotification("Nur Admins können Aufgaben bearbeiten.", type = "error"); return()
    }
    did      <- input$admin_edit_task_device
    ridx     <- suppressWarnings(as.integer(input$admin_edit_task_picker))
    new_text <- trimws(input$admin_edit_task_text %||% "")
    new_hdr  <- input$admin_edit_task_header
    if (is.null(did) || !nzchar(did) || is.na(ridx)) {
      showNotification("Bitte Gerät und Aufgabe wählen.", type = "error"); return()
    }
    if (!nzchar(new_text)) {
      showNotification("Aufgabentext darf nicht leer sein.", type = "error"); return()
    }
    if (is.null(new_hdr) || !nzchar(new_hdr)) {
      showNotification("Bitte einen Wartungsabschnitt wählen.", type = "error"); return()
    }
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    df <- tryCatch(load_device_table(con, did) %||% create_initial_table(did),
                   error = function(e) NULL)
    if (is.null(df) || ridx < 1 || ridx > nrow(df) || nzchar(df$Header[ridx])) {
      showNotification("Aufgabe konnte nicht gefunden werden (Tabelle hat sich evtl. geändert).",
                       type = "error"); return()
    }
    old_hdr <- ""
    for (i in seq_len(ridx)) if (nzchar(df$Header[i])) old_hdr <- df$Header[i]
    df$Task[ridx] <- new_text
    
    if (!identical(old_hdr, new_hdr)) {
      moved   <- move_task_to_header(df, ridx, new_hdr)
      df_new  <- moved$df
      tryCatch({
        remap_row_indices(con, did, moved$remap)
        save_device_table(con, did, df_new, rv$user %||% "<admin>")
        showNotification(sprintf("Aufgabe aktualisiert und nach '%s' verschoben.", new_hdr),
                         type = "message")
        if (identical(did, rv$current_device)) {
          rv$data <- order_cols(df_new)
          rv$table_status <- load_cell_status_current(con, did)
          rv$tasks_refresh <- isolate(rv$tasks_refresh) + 1L
        }
      }, error = function(e) {
        showNotification(paste("Fehler beim Speichern:", conditionMessage(e)), type = "error")
      })
    } else {
      tryCatch({
        save_device_table(con, did, df, rv$user %||% "<admin>")
        showNotification("Aufgabe aktualisiert.", type = "message")
        if (identical(did, rv$current_device)) {
          rv$data <- order_cols(df)
          rv$table_status <- load_cell_status_current(con, did)
          rv$tasks_refresh <- isolate(rv$tasks_refresh) + 1L
        }
      }, error = function(e) {
        showNotification(paste("Fehler beim Speichern:", conditionMessage(e)), type = "error")
      })
    }
  })
  
  # Remove task row `row_idx` entirely, along with its own history in all
  # four history tables, and shift every later row's row_index down by one
  # (via the same safe two-phase remap used for moves) so nothing after it
  # ends up misattributed to the wrong task.
  delete_task_row <- function(df, row_idx) {
    n <- nrow(df)
    if (row_idx < 1 || row_idx > n || nzchar(df$Header[row_idx]))
      return(list(df = df, remap = list()))
    remap <- list()
    if (row_idx < n) {
      for (k in (row_idx + 1L):n) remap[[as.character(k)]] <- k - 1L
    }
    df_new <- df[-row_idx, , drop = FALSE]
    list(df = df_new, remap = remap)
  }
  
  delete_task_history <- function(con, device_id, row_idx) {
    tables <- c("task_status", "device_cell_status", "device_task_remark", "device_task_meta")
    for (tbl in tables) {
      DBI::dbExecute(con, sprintf(
        "DELETE FROM %s WHERE device_id = $1 AND row_index = $2", tbl),
        params = list(device_id, row_idx))
    }
  }
  
  # "Aufgabe löschen": ask for confirmation before permanently removing a task.
  observeEvent(input$admin_delete_task_btn, {
    req(rv$authed)
    if (!identical(rv$role, "admin")) {
      showNotification("Nur Admins können Aufgaben löschen.", type = "error"); return()
    }
    ridx <- suppressWarnings(as.integer(input$admin_edit_task_picker))
    if (is.na(ridx)) {
      showNotification("Bitte eine Aufgabe wählen.", type = "error"); return()
    }
    task_label <- trimws(input$admin_edit_task_text %||% "")
    showModal(modalDialog(
      title = "Aufgabe löschen",
      paste0("Möchten Sie die Aufgabe '", task_label,
             "' wirklich endgültig löschen? Die gesamte Historie ",
             "(Haken/Bemerkungen) dieser Aufgabe geht dabei unwiderruflich verloren."),
      footer = tagList(
        modalButton("Abbrechen"),
        actionButton("admin_delete_task_confirm", "Löschen", class = "btn btn-danger")
      ),
      easyClose = TRUE
    ))
  })
  
  observeEvent(input$admin_delete_task_confirm, {
    req(rv$authed)
    if (!identical(rv$role, "admin")) { removeModal(); return() }
    did  <- input$admin_edit_task_device
    ridx <- suppressWarnings(as.integer(input$admin_edit_task_picker))
    if (is.null(did) || !nzchar(did) || is.na(ridx)) { removeModal(); return() }
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    df <- tryCatch(load_device_table(con, did) %||% create_initial_table(did),
                   error = function(e) NULL)
    if (is.null(df) || ridx < 1 || ridx > nrow(df) || nzchar(df$Header[ridx])) {
      removeModal()
      showNotification("Aufgabe konnte nicht gefunden werden (Tabelle hat sich evtl. geändert).",
                       type = "error"); return()
    }
    result <- delete_task_row(df, ridx)
    tryCatch({
      delete_task_history(con, did, ridx)
      remap_row_indices(con, did, result$remap)
      save_device_table(con, did, result$df, rv$user %||% "<admin>")
      removeModal()
      showNotification("Aufgabe gelöscht.", type = "message")
      if (identical(did, rv$current_device)) {
        rv$data <- order_cols(result$df)
        rv$table_status <- load_cell_status_current(con, did)
        rv$tasks_refresh <- isolate(rv$tasks_refresh) + 1L
      }
    }, error = function(e) {
      removeModal()
      showNotification(paste("Fehler beim Löschen:", conditionMessage(e)), type = "error")
    })
  })
  
  
  observeEvent(rv$data, {
    req(rv$data)
    data_rows <- which(rv$data$Header == "")
    # ensure_task_observers will create observers for new rows only
    ensure_task_observers(data_rows)
  }, ignoreNULL = TRUE)
  
  observeEvent(input$mark_today, {
    req(rv$current_device, rv$data)
    today <- as.integer(format(Sys.Date(), "%d"))
    if (today %in% rv$invalid_days) {
      showNotification("Heutiger Tag ist für den ausgewählten Monat ungültig.", type = "error")
      return()
    }
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    who <- rv$user_initials %||% rv$user
    data_rows <- which(rv$data$Header == "")
    for (r in data_rows) {
      upsert_cell(con, rv$current_device, r, today, paste0("\u2713 ", who), who)
    }
    rv$table_status <- load_cell_status_current(con, rv$current_device)
    # Sync visible checkboxes/selects so the UI matches the DB without
    # rebuilding the whole task list (which would re-fire every observer).
    for (r in data_rows) {
      updateCheckboxInput(session, paste0("task_done_", r), value = TRUE)
      updateSelectInput(session, paste0("task_opt_", r), selected = "")
    }
  })
  
  # Simple observer to update handsontable when table_status changes (like old code pattern)
  observe({
    req(rv$current_device, rv$data)
    # Re-render when any of these change
    rv$table_status
    rv$remarks_rev   # a Bemerkung was saved -> show it in the grid
    # Selected month/year drive which historical snapshot we show
    sel_m <- suppressWarnings(as.integer(input$month))
    sel_y <- suppressWarnings(as.integer(input$year))
    if (length(sel_m) != 1L || is.na(sel_m)) sel_m <- as.integer(format(Sys.Date(), "%m"))
    if (length(sel_y) != 1L || is.na(sel_y)) sel_y <- as.integer(format(Sys.Date(), "%Y"))
    
    cur_m <- as.integer(format(Sys.Date(), "%m"))
    cur_y <- as.integer(format(Sys.Date(), "%Y"))
    is_current <- (sel_m == cur_m && sel_y == cur_y)
    
    # Refresh invalid-day mask for the selected month/year
    rv$invalid_days <- calc_invalid_days(sel_y, sel_m)
    
    # For the current month use the live rv$table_status; for historical
    # months load a snapshot filtered by month/year so the user sees that
    # month's logs and the comments left by other users.
    view_status <- if (is_current) {
      rv$table_status
    } else {
      tryCatch({
        con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
        load_cell_status(con, rv$current_device, sel_m, sel_y)
      }, error = function(e) data.frame())
    }
    
    # Remarks (other users' Bemerkungen) for the selected month
    view_remarks <- tryCatch({
      con2 <- pg_con(); on.exit(dbDisconnect(con2), add = TRUE)
      load_remarks_for_month(con2, rv$current_device, sel_m, sel_y)
    }, error = function(e) data.frame())
    
    # Faelligkeiten des Monats (gelb = faellig, gruen = erledigt)
    view_due <- tryCatch({
      con3 <- pg_con(); on.exit(dbDisconnect(con3), add = TRUE)
      m_start <- as.Date(sprintf("%04d-%02d-01", sel_y, sel_m))
      m_end   <- m_start + (31L - length(calc_invalid_days(sel_y, sel_m))) - 1L
      ent_m <- load_entries_between(con3, rv$current_device, m_start - EARLY_WINDOW_DAYS, m_end)
      due_cells_for_month(rv$data, sel_m, sel_y, view_status, ent_m)
    }, error = function(e) list())

    output$tableRH <- renderRHandsontable({
      cells_readonly_for_headers(
        rv$data, rv$user_initials, view_status,
        rv$role, rv$invalid_days,
        month = sel_m, year = sel_y,
        read_only_all = !is_current,
        remarks_df = view_remarks,
        due_cells = view_due
      )
    })
  })
  
  # ---- Monatsuebersicht: Liste aller Bemerkungen des Monats ---------------
  output$monthly_remarks_list <- renderUI({
    req(rv$current_device, rv$data)
    rv$table_status; rv$remarks_rev; rv$tasks_refresh; rv$entries_rev
    sel_m <- suppressWarnings(as.integer(input$month))
    sel_y <- suppressWarnings(as.integer(input$year))
    if (length(sel_m) != 1L || is.na(sel_m)) sel_m <- as.integer(format(Sys.Date(), "%m"))
    if (length(sel_y) != 1L || is.na(sel_y)) sel_y <- as.integer(format(Sys.Date(), "%Y"))
    res <- tryCatch({
      con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
      list(rm = load_remarks_for_month(con, rv$current_device, sel_m, sel_y),
           cs = load_cell_status(con, rv$current_device, sel_m, sel_y))
    }, error = function(e) NULL)
    rm <- res$rm
    if (is.data.frame(rm) && nrow(rm)) {
      txt <- trimws(as.character(rm$remark_text)); txt[is.na(txt)] <- ""
      rm <- rm[nzchar(txt), , drop = FALSE]
    }
    head_tag <- tags$div(
      style = "font-weight:700; color:#003B73; margin:16px 0 6px 0; font-size:14px;",
      icon("comment"), " Bemerkungen in diesem Monat",
      if (is.data.frame(rm)) sprintf(" (%d)", nrow(rm)) else "")
    if (!is.data.frame(rm) || !nrow(rm))
      return(tagList(head_tag,
                     tags$p(style = "color:#777; font-size:13px;",
                            "Keine Bemerkungen in diesem Monat.")))
    rm <- rm[order(as.Date(rm$remark_date), rm$row_index), , drop = FALSE]
    cs <- res$cs
    entry_of <- function(r, d) {
      if (!is.data.frame(cs) || !nrow(cs)) return("")
      v <- cs$value_text[cs$row_index == r & cs$day == d]
      if (length(v)) as.character(v[1]) else ""
    }
    task_of <- function(r) {
      if (r < 1 || r > nrow(rv$data)) return(sprintf("Zeile %d", r))
      t <- as.character(rv$data$Task[r]); if (is.na(t) || !nzchar(t)) sprintf("Zeile %d", r) else t
    }
    cell <- "padding:4px 8px; border-bottom:1px solid #e6ebf1; vertical-align:top;"
    tagList(
      head_tag,
      tags$table(
        style = "width:100%; border-collapse:collapse; font-size:13px;",
        tags$thead(tags$tr(lapply(c("Datum", "Aufgabe", "Eintrag", "Bemerkung", "Von"),
                                  function(h) tags$th(style = paste(cell, "text-align:left; background:#eef3f8;"), h)))),
        tags$tbody(lapply(seq_len(nrow(rm)), function(i) {
          r   <- as.integer(rm$row_index[i]); d <- as.integer(rm$day[i])
          ent <- entry_of(r, d)
          opt <- as.character(rm$option_code[i] %||% ""); if (is.na(opt)) opt <- ""
          if (!nzchar(ent) && nzchar(opt)) ent <- opt
          tags$tr(
            tags$td(style = paste(cell, "white-space:nowrap;"),
                    format(as.Date(rm$remark_date[i]), "%d.%m.%Y")),
            tags$td(style = cell, task_of(r)),
            tags$td(style = paste(cell, "white-space:nowrap; font-weight:600;",
                                  if (startsWith(ent, "✓")) "color:#2e7d32;" else "color:#c62828;"),
                    if (nzchar(ent)) ent else "–"),
            tags$td(style = cell, as.character(rm$remark_text[i])),
            tags$td(style = paste(cell, "white-space:nowrap;"), as.character(rm$updated_by[i] %||% ""))
          )
        }))
      )
    )
  })
  
  # ---- Info / Wartung bei Bedarf ------------------------------------------
  # Vorschlag aus dem Labor (COBAS Pro, 23.10.2026): ausserplanmaessige
  # Arbeiten frei notieren. Eingabe in "Taegliche Aufgaben", Anzeige dort
  # (letzte 30 Tage), in der Monatsuebersicht und im PDF.
  info_can_delete <- function(by) {
    identical(rv$role, "admin") || identical(by, rv$user_initials %||% rv$user)
  }

  output$info_notes_ui <- renderUI({
    req(rv$authed, rv$current_device)
    rv$info_rev
    notes <- tryCatch({
      con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
      load_info_notes(con, rv$current_device, Sys.Date() - 30L, Sys.Date())
    }, error = function(e) data.frame())
    if (is.data.frame(notes) && nrow(notes))
      notes <- notes[order(as.Date(notes$note_date), notes$created_at, decreasing = TRUE), , drop = FALSE]
    tagList(
      tags$p(style = "color:#555; font-size:13px; margin-bottom:8px;",
             "Für Arbeiten außerhalb des Plans, z. B. Nadelreinigung oder ",
             "Messzellwechsel. Die Einträge erscheinen in der Monatsübersicht ",
             "und im PDF."),
      fluidRow(
        column(3, dateInput("info_date", "Datum:", value = Sys.Date(),
                            min = Sys.Date() - INFO_NOTE_MAX_DAYS, max = Sys.Date(),
                            language = "de", weekstart = 1, format = "dd.mm.yyyy")),
        column(9, textAreaInput("info_text", "Info:", value = "", rows = 3,
                                width = "100%",
                                placeholder = "z. B. Nadel gereinigt, Messzelle gewechselt ..."))
      ),
      actionButton("info_save", tagList(icon("floppy-disk"), " Info speichern"),
                   class = "btn btn-primary btn-sm"),
      tags$div(
        style = "margin-top:14px;",
        tags$div(style = "font-weight:700; color:#003B73; margin-bottom:6px;",
                 "Letzte 30 Tage"),
        if (is.data.frame(notes) && nrow(notes))
          info_notes_table(notes, info_can_delete)
        else tags$p(style = "color:#777; font-size:13px;", "Noch keine Einträge.")
      )
    )
  })

  observeEvent(input$info_save, {
    req(rv$authed, rv$current_device)
    txt <- trimws(input$info_text %||% "")
    d   <- tryCatch(as.Date(input$info_date), error = function(e) as.Date(NA))
    if (!nzchar(txt)) {
      showNotification("Bitte einen Text eingeben.", type = "warning"); return()
    }
    if (length(d) != 1L || is.na(d) || d > Sys.Date() ||
        d < Sys.Date() - INFO_NOTE_MAX_DAYS) {
      showNotification(sprintf("Bitte ein Datum aus den letzten %d Tagen wählen.",
                               INFO_NOTE_MAX_DAYS), type = "warning"); return()
    }
    if (nchar(txt) > INFO_NOTE_MAX_CHARS) {
      showNotification(sprintf("Der Text ist zu lang (höchstens %d Zeichen).",
                               INFO_NOTE_MAX_CHARS), type = "warning"); return()
    }
    ok <- tryCatch({
      con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
      add_info_note(con, rv$current_device, d, txt,
                    who = rv$user_initials %||% rv$user, role = rv$role)
      TRUE
    }, error = function(e) { message("Info-Fehler: ", conditionMessage(e)); FALSE })
    if (ok) {
      rv$info_rev <- rv$info_rev + 1L
      showNotification("Info gespeichert.", type = "message")
    } else {
      showNotification("Info konnte nicht gespeichert werden.", type = "error")
    }
  })

  observeEvent(input$info_edit, {
    req(rv$authed)
    id <- suppressWarnings(as.integer(input$info_edit))
    req(!is.na(id))
    note <- tryCatch({
      con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
      get_info_note(con, id)
    }, error = function(e) data.frame())
    if (!is.data.frame(note) || !nrow(note)) {
      showNotification("Eintrag nicht gefunden.", type = "warning"); return()
    }
    if (!info_can_delete(as.character(note$created_by[1]))) {
      showNotification("Nur eigene Einträge können bearbeitet werden.", type = "warning")
      return()
    }
    rv$info_pending_edit <- id
    nd <- as.Date(note$note_date[1])
    showModal(modalDialog(
      title = tagList(icon("pen"), " Info bearbeiten"),
      dateInput("info_edit_date", "Datum:", value = nd,
                min = min(nd, Sys.Date() - INFO_NOTE_MAX_DAYS), max = Sys.Date(),
                language = "de", weekstart = 1, format = "dd.mm.yyyy"),
      textAreaInput("info_edit_text", "Info:", value = as.character(note$note_text[1]),
                    rows = 4, width = "100%"),
      tags$p(style = "color:#777; font-size:12px;",
             "Die Änderung (vorher / nachher) wird im Änderungsprotokoll festgehalten."),
      footer = tagList(modalButton("Abbrechen"),
                       actionButton("info_edit_save", "Speichern",
                                    class = "btn btn-primary")),
      easyClose = TRUE))
  })

  observeEvent(input$info_edit_save, {
    req(rv$authed, rv$info_pending_edit)
    txt <- trimws(input$info_edit_text %||% "")
    d   <- tryCatch(as.Date(input$info_edit_date), error = function(e) as.Date(NA))
    if (!nzchar(txt)) {
      showNotification("Bitte einen Text eingeben. Zum Entfernen den Papierkorb nutzen.",
                       type = "warning"); return()
    }
    if (length(d) != 1L || is.na(d) || d > Sys.Date()) {
      showNotification("Bitte ein gültiges Datum wählen (nicht in der Zukunft).",
                       type = "warning"); return()
    }
    if (nchar(txt) > INFO_NOTE_MAX_CHARS) {
      showNotification(sprintf("Der Text ist zu lang (höchstens %d Zeichen).",
                               INFO_NOTE_MAX_CHARS), type = "warning"); return()
    }
    id <- rv$info_pending_edit
    n <- tryCatch({
      con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
      update_info_note(con, id, d, txt, who = rv$user_initials %||% rv$user,
                       is_admin = identical(rv$role, "admin"), role = rv$role)
    }, error = function(e) { message("Info-Fehler: ", conditionMessage(e)); -1L })
    if (n == -1L) {
      showNotification("Info konnte nicht gespeichert werden.", type = "error"); return()
    }
    rv$info_pending_edit <- NULL
    removeModal()
    if (n > 0) {
      rv$info_rev <- rv$info_rev + 1L
      showNotification("Info geändert.", type = "message")
    } else if (n == -2L) {
      showNotification("Keine Änderung.", type = "message")
    } else {
      showNotification("Nur eigene Einträge können bearbeitet werden.", type = "warning")
    }
  })

  observeEvent(input$info_delete, {
    req(rv$authed)
    id <- suppressWarnings(as.integer(input$info_delete))
    req(!is.na(id))
    rv$info_pending_delete <- id
    showModal(modalDialog(
      title = "Info löschen?",
      "Der Eintrag wird aus dem Wartungsplan entfernt. Im Änderungsprotokoll ",
      "bleibt festgehalten, wer ihn wann gelöscht hat.",
      footer = tagList(modalButton("Abbrechen"),
                       actionButton("info_delete_confirm", "Löschen",
                                    class = "btn btn-danger")),
      easyClose = TRUE))
  })

  observeEvent(input$info_delete_confirm, {
    req(rv$authed, rv$info_pending_delete)
    id <- rv$info_pending_delete
    rv$info_pending_delete <- NULL
    removeModal()
    n <- tryCatch({
      con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
      delete_info_note(con, id, who = rv$user_initials %||% rv$user,
                       is_admin = identical(rv$role, "admin"), role = rv$role)
    }, error = function(e) { message("Info-Fehler: ", conditionMessage(e)); -1L })
    if (n > 0) {
      rv$info_rev <- rv$info_rev + 1L
      showNotification("Info gelöscht.", type = "message")
    } else if (n == 0) {
      showNotification("Nur eigene Einträge können gelöscht werden.", type = "warning")
    } else {
      showNotification("Info konnte nicht gelöscht werden.", type = "error")
    }
  })

  # ---- Monatsuebersicht: Info / Wartung bei Bedarf des Monats -------------
  output$monthly_info_list <- renderUI({
    req(rv$current_device)
    rv$info_rev
    sel_m <- suppressWarnings(as.integer(input$month))
    sel_y <- suppressWarnings(as.integer(input$year))
    if (length(sel_m) != 1L || is.na(sel_m)) sel_m <- as.integer(format(Sys.Date(), "%m"))
    if (length(sel_y) != 1L || is.na(sel_y)) sel_y <- as.integer(format(Sys.Date(), "%Y"))
    notes <- tryCatch({
      con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
      load_info_notes_for_month(con, rv$current_device, sel_m, sel_y)
    }, error = function(e) data.frame())
    n <- if (is.data.frame(notes)) nrow(notes) else 0L
    tagList(
      tags$div(style = "font-weight:700; color:#003B73; margin:16px 0 6px 0; font-size:14px;",
               icon("circle-info"), sprintf(" %s in diesem Monat (%d)", INFO_NOTE_LABEL, n)),
      if (n) info_notes_table(notes, info_can_delete)
      else tags$p(style = "color:#777; font-size:13px;",
                  "Keine Info-Einträge in diesem Monat.")
    )
  })

  # ---- Nachtrag: Eintraege fuer einen frueheren Tag ergaenzen -------------
  # Rueckmeldung aus dem Labor: "Wie kann ich auf vorherige Tage zugreifen und
  # hier noch etwas nachtragen? Dies scheint nicht zu funktionieren."
  # Bisher liess sich nur ueber das Banner "Ueberfaellige Aufgaben" nachtragen,
  # und das zeigt ausschliesslich den zuletzt faelligen Termin. Die
  # Monatsuebersicht selbst ist reine Anzeige. Dieser Dialog erlaubt es, ein
  # beliebiges Datum der letzten 120 Tage zu waehlen und alle an diesem Tag
  # faelligen Aufgaben nachzutragen. Geschrieben wird mit explizitem
  # Monat/Jahr, damit der Eintrag im richtigen Monat landet; jede Aenderung
  # wird als Nachtrag im Audit-Trail protokolliert.
  NACHTRAG_MAX_DAYS <- 120L
  
  # include_all = TRUE: every task, also those NOT due on `d` (Rueckmeldung:
  # Fotometerlampe am 01.10. kalibriert, faellig erst am 14.10. -- liess sich
  # nicht eintragen). Lets users record a task done early.
  nachtrag_rows_for <- function(d, include_all = FALSE) {
    if (is.null(rv$data) || !nrow(rv$data)) return(integer(0))
    hdrs <- as.character(rv$data$Header)
    tsks <- if ("Task" %in% names(rv$data)) as.character(rv$data$Task) else rep("", length(hdrs))
    cur <- ""
    out <- integer(0)
    for (i in seq_along(hdrs)) {
      if (nzchar(hdrs[i])) {
        if (hdrs[i] %in% SCHEDULE_HEADER_NAMES) cur <- hdrs[i]
        else if (is_oneg_task("", hdrs[i])) cur <- ""   # O neg: no due date
        next
      }
      if (!nzchar(trimws(tsks[i]))) next
      if (isTRUE(include_all) || isTRUE(is_task_relevant_on(cur, d))) out <- c(out, i)
    }
    out
  }
  
  observeEvent(input$open_nachtrag, {
    req(rv$authed, rv$current_device, rv$data)
    showModal(modalDialog(
      title = tagList(icon("clock-rotate-left"), " Nachtrag f\u00fcr einen fr\u00fcheren Tag"),
      size = "l", easyClose = FALSE,
      tags$p(style = "font-size:13px; color:#555;",
             "Datum wählen – es werden alle Aufgaben angezeigt, die an ",
             "diesem Tag fällig waren. Wurde eine Aufgabe vorzeitig erledigt, ",
             "„Auch nicht fällige Aufgaben anzeigen“ ankreuzen. Jede ",
             "Änderung wird als Nachtrag im Änderungsprotokoll festgehalten."),
      dateInput("nachtrag_date", "Datum:",
                value    = Sys.Date() - 1L,
                min      = Sys.Date() - NACHTRAG_MAX_DAYS,
                max      = Sys.Date(),
                language = "de", weekstart = 1, format = "dd.mm.yyyy"),
      checkboxInput("nachtrag_all",
                    "Auch nicht fällige Aufgaben anzeigen (z. B. vorzeitig erledigt)",
                    value = FALSE),
      # Admins can record an entry on behalf of a colleague (e.g. when the
      # colleague could not enter it herself). The cell gets the colleague's
      # initials; the change log names the admin who entered it.
      if (identical(rv$role, "admin")) {
        ini <- tryCatch({
          con_u <- pg_con(); on.exit(dbDisconnect(con_u), add = TRUE)
          u <- DBI::dbGetQuery(con_u, "SELECT username, initials FROM app_users ORDER BY username")
          lab <- ifelse(is.na(u$initials) | !nzchar(u$initials), u$username, u$initials)
          sort(unique(lab))
        }, error = function(e) character(0))
        me <- rv$user_initials %||% rv$user
        selectInput("nachtrag_for", "Eingetragen für (Kürzel):",
                    choices = unique(c(me, ini)), selected = me)
      },
      tags$hr(),
      uiOutput("nachtrag_tasks"),
      footer = tagList(
        modalButton("Abbrechen"),
        actionButton("nachtrag_save", "Nachtrag speichern", class = "btn btn-primary")
      )
    ))
  })
  
  output$nachtrag_tasks <- renderUI({
    req(rv$current_device, rv$data)
    d <- input$nachtrag_date
    if (is.null(d) || is.na(as.Date(d)))
      return(tags$p("Bitte ein Datum w\u00e4hlen."))
    d <- as.Date(d)
    if (d > Sys.Date())
      return(tags$p(style = "color:#c62828;", "Zuk\u00fcnftige Tage k\u00f6nnen nicht nachgetragen werden."))
    
    rows     <- nachtrag_rows_for(d, isTRUE(input$nachtrag_all))
    due_rows <- nachtrag_rows_for(d, FALSE)
    if (!length(rows))
      return(tags$p(style = "color:#7f4f00;",
                    sprintf("F\u00fcr %s sind f\u00fcr dieses Ger\u00e4t keine Aufgaben f\u00e4llig.",
                            format_de_date(d))))
    
    mm <- as.integer(format(d, "%m")); yy <- as.integer(format(d, "%Y"))
    dd <- as.integer(format(d, "%d"))
    cs <- tryCatch({
      con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
      load_cell_status(con, rv$current_device, mm, yy)
    }, error = function(e) data.frame())
    rk <- tryCatch({
      con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
      load_remarks_for_date(con, rv$current_device, d)
    }, error = function(e) data.frame())
    
    val_of <- function(r) {
      if (!is.data.frame(cs) || !nrow(cs)) return("")
      s <- cs[cs$day == dd & cs$row_index == r, , drop = FALSE]
      if (nrow(s)) as.character(s$value_text[1]) else ""
    }
    rem_of <- function(r) {
      if (!is.data.frame(rk) || !nrow(rk)) return(list(text = "", opt = ""))
      s <- rk[rk$row_index == r, , drop = FALSE]
      if (!nrow(s)) return(list(text = "", opt = ""))
      list(text = s$remark_text[1] %||% "", opt = s$option_code[1] %||% "")
    }
    
    tagList(
      tags$div(style = "font-weight:700; margin-bottom:8px;",
               icon("calendar-day"), " ", format_de_date(d),
               tags$span(style = "font-weight:400; color:#777; margin-left:8px;",
                         sprintf("(%d Aufgabe(n))", length(rows)))),
      tags$div(
        style = "max-height:46vh; overflow-y:auto; padding-right:6px;",
        lapply(rows, function(r) {
          existing <- val_of(r)
          rmk      <- rem_of(r)
          task_txt <- as.character(rv$data$Task[r])
          done_now <- grepl("^\u2713", trimws(existing))
          # Same three-state controls as the daily list (Erledigt / Nicht
          # erledigt -> Grund). An existing code (NE, WE, ...) pre-selects
          # its reason, so the dialog shows what is stored.
          ex_code <- if (!done_now && nzchar(existing)) sub(" .*$", "", trimws(existing)) else ""
          if (!nzchar(ex_code) && !done_now) ex_code <- trimws(as.character(rmk$opt %||% ""))
          if (is.na(ex_code)) ex_code <- ""
          opt_codes <- sub("^([A-Za-z.\u00f8\u00d8]+).*", "\\1", TASK_OPTIONS)
          ex_opt <- if (nzchar(ex_code) && ex_code %in% opt_codes)
            TASK_OPTIONS[match(ex_code, opt_codes)] else ""
          state <- task_state_class(done_now, ex_opt)
          tags$div(
            style = sprintf("border-left:4px solid %s; background:%s;
                             padding:8px 10px; margin-bottom:8px; border-radius:4px;",
                            if (nzchar(existing)) "#2e7d32" else "#f57c00",
                            if (nzchar(existing)) "#f1f8f2" else "#fff8f0"),
            tags$div(style = "font-size:13px; font-weight:600; margin-bottom:6px;", task_txt,
                     if (!(r %in% due_rows))
                       tags$span(style = "margin-left:8px; font-size:11px; font-weight:600;
                                          background:#e3f2fd; color:#1565c0;
                                          padding:1px 6px; border-radius:4px;",
                                 "an diesem Tag nicht fällig")),
            if (nzchar(existing))
              tags$div(style = "font-size:11px; color:#2e7d32; margin-bottom:6px;",
                       icon("circle-check"), " Bereits eingetragen: ", existing,
                       if (done_now) " (bleibt so)"),
            tags$div(class = paste("task-controls", state),
                     tags$div(class = "task-checkbox",
                              checkboxInput(paste0("nach_done_", r), "Erledigt", value = done_now)),
                     tags$div(class = "task-nicht",
                              actionButton(paste0("nach_nicht_", r),
                                           label = tagList(icon("xmark"), " Nicht erledigt"),
                                           class = paste("btn btn-sm btn-nicht-erledigt",
                                                         if (state == "state-notdone") "is-ne" else ""))),
                     tags$div(class = "task-select",
                              selectInput(paste0("nach_opt_", r), label = NULL,
                                          choices = task_reason_choices(),
                                          selected = ex_opt, selectize = FALSE)),
                     tags$div(class = "task-remark",
                              textInput(paste0("nach_rem_", r), label = NULL,
                                        value = rmk$text,
                                        placeholder = task_remark_placeholder(state))))
          )
        })
      )
    )
  })
  
  observeEvent(input$nachtrag_save, {
    req(rv$authed, rv$current_device, rv$data)
    d <- input$nachtrag_date
    if (is.null(d) || is.na(as.Date(d))) {
      showNotification("Bitte ein Datum w\u00e4hlen.", type = "error"); return()
    }
    d <- as.Date(d)
    if (d > Sys.Date() || d < Sys.Date() - NACHTRAG_MAX_DAYS) {
      showNotification("Datum liegt ausserhalb des zul\u00e4ssigen Nachtragszeitraums.",
                       type = "error"); return()
    }
    rows <- nachtrag_rows_for(d, isTRUE(input$nachtrag_all))
    if (!length(rows)) { removeModal(); return() }
    
    who      <- rv$user_initials %||% rv$user
    is_admin <- identical(rv$role, "admin")
    # Initials the entry is made for (admins may choose a colleague).
    who_for  <- if (is_admin && nzchar(input$nachtrag_for %||% ""))
      input$nachtrag_for else who
    mm <- as.integer(format(d, "%m")); yy <- as.integer(format(d, "%Y"))
    dd <- as.integer(format(d, "%d"))
    n_changed <- 0L
    
    tryCatch({
      con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
      for (r in rows) {
        done <- isTRUE(input[[paste0("nach_done_", r)]])
        opt  <- input[[paste0("nach_opt_", r)]] %||% ""
        rem  <- trimws(input[[paste0("nach_rem_", r)]] %||% "")
        prev <- tryCatch(read_cell_value(con, rv$current_device, r, dd, mm, yy),
                         error = function(e) "")
        prev <- prev %||% ""
        
        # What the user sees wins: with "Erledigt" ticked the reason dropdown
        # is hidden, so the tick counts even if a reason was picked before.
        if (done) opt <- ""
        # Already ticked tasks keep their initials (see nachtrag_cell_value).
        new_val <- nachtrag_cell_value(done, opt, prev, who_for)

        if (!is.na(new_val)) {
          upsert_cell(con, rv$current_device, r, dd, new_val, who_for,
                      month = mm, year = yy, actor = who)
          log_event(con, "nachtrag.eintrag", entity_type = "zelle",
                    device_id = rv$current_device,
                    task_name = audit_task_name(con, rv$current_device, r),
                    ref_date = as.character(d), row_index = r,
                    old_value = prev, new_value = new_val,
                    details = sprintf("Nachtrag für %s (erfasst am %s)%s",
                                      format(d, "%d.%m.%Y"), format(Sys.Date(), "%d.%m.%Y"),
                                      if (!identical(who_for, who))
                                        sprintf(", eingetragen für %s", who_for) else ""),
                    who = who, role = if (is_admin) "admin" else "user")
          n_changed <- n_changed + 1L
        }
        
        if (nzchar(rem) || nzchar(opt)) {
          upsert_remark(con, rv$current_device, r, d, rem,
                        if (nzchar(opt)) sub("^([A-Za-z.øØ]+).*", "\\1", opt) else NA_character_,
                        who_for, actor = who,
                        # no reason chosen (e.g. now "Erledigt"): keep a stored
                        # code -- the tick closes an open NE (upsert_cell) and
                        # the NE stays documented, as in the daily list
                        keep_option = !nzchar(opt))
        }
      }
      rv$table_status  <- load_cell_status_current(con, rv$current_device)
      rv$tasks_refresh <- isolate(rv$tasks_refresh) + 1L
    }, error = function(e) {
      showNotification(paste("Nachtrag fehlgeschlagen:", conditionMessage(e)),
                       type = "error", duration = 8)
    })
    
    removeModal()
    showNotification(sprintf("Nachtrag f\u00fcr %s gespeichert (%d \u00c4nderung(en)).",
                             format(d, "%d.%m.%Y"), n_changed),
                     type = "message", duration = 5)
  })
  
  # Dateiname aus dem Geraetenamen statt der internen ID (g7 -> Haematologie)
  # und dem Monat des Plans, z. B. Wartungsplan_Haematologie_2026-10.pdf.
  # Umlaute werden umschrieben, alles ausser Buchstaben/Ziffern wird zu "_".
  plan_file_name <- function(did, month = NULL, year = NULL, prefix = "Wartungsplan",
                             ext = "pdf") {
    lab <- tryCatch({
      con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
      DBI::dbGetQuery(con, "SELECT label FROM devices WHERE device_id = $1",
                      params = list(did))$label[1]
    }, error = function(e) NA_character_)
    if (is.null(lab) || is.na(lab) || !nzchar(lab)) lab <- did %||% "Geraet"
    for (u in names(UMLAUT_ASCII)) lab <- gsub(u, UMLAUT_ASCII[[u]], lab, fixed = TRUE)
    lab <- substr(gsub("^_+|_+$", "", gsub("[^A-Za-z0-9]+", "_", lab)), 1, 60)
    m <- suppressWarnings(as.integer(month)); y <- suppressWarnings(as.integer(year))
    if (length(m) != 1L || is.na(m)) m <- as.integer(format(Sys.Date(), "%m"))
    if (length(y) != 1L || is.na(y)) y <- as.integer(format(Sys.Date(), "%Y"))
    sprintf("%s_%s_%04d-%02d.%s", prefix, lab, y, m, ext)
  }

  output$download_table_csv <- downloadHandler(
    filename = function()
      plan_file_name(rv$current_device, input$month, input$year, ext = "csv"),
    content = function(file) {
      req(rv$data)
      con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
      sel_m <- suppressWarnings(as.integer(input$month))
      sel_y <- suppressWarnings(as.integer(input$year))
      if (length(sel_m) != 1L || is.na(sel_m)) sel_m <- as.integer(format(Sys.Date(), "%m"))
      if (length(sel_y) != 1L || is.na(sel_y)) sel_y <- as.integer(format(Sys.Date(), "%Y"))
      over <- build_overlayed_table(rv$data,
                                    load_cell_status(con, rv$current_device, sel_m, sel_y))
      write.csv(over, file, row.names = FALSE, fileEncoding = "UTF-8")
    },
    contentType = "text/csv"
  )
  
  # ---- PDF-Export: Monatsplan ------------------------------------------------
  # Erzeugt das PDF direkt mit cairo_pdf (Base-R-Grafik). Es werden weder
  # LaTeX/xelatex noch eine .Rmd-Vorlage benoetigt -- genau daran ist der
  # bisherige Export auf dem Server gescheitert.
  output$download_table_pdf <- downloadHandler(
    filename = function()
      plan_file_name(rv$current_device, input$month, input$year),
    content = function(file) {
      req(rv$data, rv$current_device)
      showNotification("PDF wird erstellt \u2026", id = "pdf_generation",
                       duration = NULL, type = "message")
      on.exit(removeNotification(id = "pdf_generation"), add = TRUE)
      con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)

      sel_month <- suppressWarnings(as.integer(input$month))
      sel_year  <- suppressWarnings(as.integer(input$year))
      if (length(sel_month) != 1L || is.na(sel_month))
        sel_month <- as.integer(format(Sys.Date(), "%m"))
      if (length(sel_year) != 1L || is.na(sel_year))
        sel_year <- as.integer(format(Sys.Date(), "%Y"))

      cell_status <- load_cell_status(con, rv$current_device, sel_month, sel_year)
      pdf_df <- build_overlayed_table(rv$data, cell_status)

      device_info <- tryCatch(
        DBI::dbGetQuery(con, "SELECT label FROM devices WHERE device_id = $1",
                        params = list(rv$current_device)),
        error = function(e) data.frame(label = character(0)))
      device_label <- if (nrow(device_info) > 0) device_info$label[1] else rv$current_device

      serials <- tryCatch(load_device_serials(con, rv$current_device),
                          error = function(e) list())
      layout  <- tryCatch(load_device_layout(con, rv$current_device),
                          error = function(e) list(footer_text = NULL, version = NULL))
      footer_text <- if (!is.null(layout$footer_text) && nzchar(layout$footer_text))
        layout$footer_text else ""
      version_str <- if (!is.null(layout$version) && nzchar(layout$version))
        layout$version else ""

      month_str <- sprintf("%s %d", unname(.DE_MONTHS[sel_month]), sel_year)

      ok <- tryCatch({
        render_wartungsplan_pdf(
          file = file, table_data = pdf_df,
          device_label = device_label, month_str = month_str,
          report_date = format(Sys.Date(), "%d.%m.%Y"),
          serials = serials, footer_text = footer_text,
          version_str = version_str,
          sel_month = sel_month, sel_year = sel_year,
          option_meanings = OPTION_MEANINGS,
          initials_df = cell_status,
          remarks_df = tryCatch(load_remarks_for_month(con, rv$current_device, sel_month, sel_year),
                                error = function(e) NULL),
          info_df = tryCatch(load_info_notes_for_month(con, rv$current_device, sel_month, sel_year),
                             error = function(e) NULL)
        )
        file.exists(file) && file.info(file)$size > 0
      }, error = function(e) {
        message("PDF-Fehler: ", conditionMessage(e)); FALSE
      })

      if (isTRUE(ok)) {
        showNotification("PDF erfolgreich erstellt.", type = "message", duration = 5)
        tryCatch(log_event(con, "export.pdf", entity_type = "monatsplan",
                           entity_id = month_str, device_id = rv$current_device,
                           new_value = basename(file),
                           who = rv$user, role = rv$role),
                 error = function(e) NULL)
      } else {
        showNotification(
          paste0("PDF konnte nicht erstellt werden. Bitte einen Administrator ",
                 "informieren (Details stehen im Server-Log)."),
          type = "error", duration = 15)
      }
    },
    contentType = "application/pdf"
  )
  
  # ---- Admin: download the EMPTY maintenance plan (current structure) -------
  # Produces the same PDF as the normal export but with all day cells blank,
  # so it's a fresh printable checklist. Because the table comes from the
  # live device_tables structure (build_overlayed_table with NO cell status),
  # it automatically reflects any admin add/edit/delete of tasks -- no
  # separate template to keep in sync.
  output$download_empty_plan_pdf <- downloadHandler(
    filename = function()
      plan_file_name(input$empty_plan_device %||% rv$current_device,
                     input$empty_plan_month, input$empty_plan_year,
                     prefix = "Wartungsplan_leer"),
    content = function(file) {
      did <- input$empty_plan_device %||% rv$current_device
      if (is.null(did) || !nzchar(did)) {
        showNotification("Bitte zuerst ein Ger\u00e4t w\u00e4hlen.", type = "error")
        return()
      }
      showNotification("Leeres Wartungsplan-PDF wird erstellt \u2026",
                       id = "empty_pdf_generation", duration = NULL, type = "message")
      on.exit(removeNotification(id = "empty_pdf_generation"), add = TRUE)
      con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)

      # Aktuelle Struktur des Geraets (enthaelt Admin-Aenderungen), ohne
      # Eintraege -> alle Tagesfelder bleiben leer.
      df_struct <- tryCatch(load_device_table(con, did) %||% create_initial_table(did),
                            error = function(e) create_initial_table(did))
      empty_df <- build_overlayed_table(df_struct, data.frame(
        row_index = integer(0), day = integer(0), value_text = character(0)
      ))

      device_info <- tryCatch(
        DBI::dbGetQuery(con, "SELECT label FROM devices WHERE device_id = $1",
                        params = list(did)),
        error = function(e) data.frame(label = character(0)))
      device_label <- if (nrow(device_info) > 0) device_info$label[1] else did

      serials <- tryCatch(load_device_serials(con, did), error = function(e) list())
      layout  <- tryCatch(load_device_layout(con, did),
                          error = function(e) list(footer_text = NULL, version = NULL))
      footer_text <- if (!is.null(layout$footer_text) && nzchar(layout$footer_text))
        layout$footer_text else ""
      version_str <- if (!is.null(layout$version) && nzchar(layout$version))
        layout$version else ""

      sel_month <- suppressWarnings(as.integer(input$empty_plan_month))
      sel_year  <- suppressWarnings(as.integer(input$empty_plan_year))
      if (length(sel_month) != 1L || is.na(sel_month))
        sel_month <- as.integer(format(Sys.Date(), "%m"))
      if (length(sel_year) != 1L || is.na(sel_year))
        sel_year <- as.integer(format(Sys.Date(), "%Y"))
      month_str <- sprintf("%s %d", unname(.DE_MONTHS[sel_month]), sel_year)

      ok <- tryCatch({
        render_wartungsplan_pdf(
          file = file, table_data = empty_df,
          device_label = device_label, month_str = month_str,
          report_date = format(Sys.Date(), "%d.%m.%Y"),
          serials = serials, footer_text = footer_text,
          version_str = version_str,
          sel_month = sel_month, sel_year = sel_year,
          option_meanings = OPTION_MEANINGS
        )
        file.exists(file) && file.info(file)$size > 0
      }, error = function(e) {
        message("PDF-Fehler (leerer Plan): ", conditionMessage(e)); FALSE
      })

      if (isTRUE(ok))
        showNotification("Leeres Wartungsplan-PDF erstellt.",
                         type = "message", duration = 5)
      else
        showNotification("PDF konnte nicht erstellt werden.",
                         type = "error", duration = 15)
    },
    contentType = "application/pdf"
  )
  
  # UI for the empty-plan download (admin-only), shown on its own sidebar tab.
  output$empty_plan_box <- renderUI({
    req(rv$authed)
    if (!identical(rv$role, "admin")) {
      return(tags$p("Nur für Administratoren."))
    }
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    devs <- tryCatch(
      DBI::dbGetQuery(con, "SELECT device_id, label FROM devices ORDER BY device_id"),
      error = function(e) data.frame(device_id = character(0), label = character(0)))
    devs <- devs[!(devs$device_id %in% RETIRED_DEVICE_IDS), , drop = FALSE]
    if (!nrow(devs)) return(tags$p("Keine Geräte gefunden."))
    dev_choices <- setNames(devs$device_id,
                            ifelse(nzchar(devs$label %||% ""),
                                   paste0(devs$label, " (", devs$device_id, ")"),
                                   devs$device_id))
    box(width = 12, title = "Ungefülltes Wartungsplan herunterladen (Admin)",
        status = "primary", solidHeader = TRUE,
        selectInput("empty_plan_device", "Gerät",
                    choices = dev_choices,
                    selected = rv$current_device %||% devs$device_id[1]),
        fluidRow(
          column(6, selectInput("empty_plan_month", "Monat",
                                choices = setNames(1:12, unname(.DE_MONTHS)),
                                selected = as.integer(format(Sys.Date(), "%m")))),
          column(6, selectInput("empty_plan_year", "Jahr",
                                choices = seq(as.integer(format(Sys.Date(), "%Y")) - 1,
                                              as.integer(format(Sys.Date(), "%Y")) + 2),
                                selected = as.integer(format(Sys.Date(), "%Y"))))
        ),
        downloadButton("download_empty_plan_pdf", "Leeres Wartungsplan-PDF herunterladen",
                       class = "btn btn-primary"),
        helpText("Erzeugt einen leeren, druckbaren Wartungsplan mit der aktuellen ",
                 "Aufgabenstruktur des gewählten Geräts. Änderungen an Aufgaben ",
                 "(Hinzufügen/Bearbeiten/Löschen) werden automatisch berücksichtigt.")
    )
  })
  
  # ---- Feedback: submission form (all users) --------------------------------
  output$feedback_form_box <- renderUI({
    req(rv$authed)
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    devs <- tryCatch(
      DBI::dbGetQuery(con, "SELECT device_id, label FROM devices ORDER BY device_id"),
      error = function(e) data.frame(device_id = character(0), label = character(0)))
    devs <- devs[!(devs$device_id %in% RETIRED_DEVICE_IDS), , drop = FALSE]
    # A real value instead of "": Shiny's dropdown treats an empty value as
    # placeholder text, so the option was not offered in the list.
    dev_choices <- c("Allgemein / kein bestimmtes Gerät" = "__allgemein__")
    if (nrow(devs)) dev_choices <- c(dev_choices,
                                     setNames(devs$device_id, ifelse(nzchar(devs$label), paste0(devs$label, " (", devs$device_id, ")"), devs$device_id)))
    box(width = 12, title = "Ihr Feedback oder Problem", status = "primary", solidHeader = TRUE,
        tags$p(style = "color:#555;",
               "Teilen Sie uns Fehler, Verbesserungsvorschläge oder Probleme im ",
               "Wartungsplan mit. Ihre Meldung wird an die Administratoren weitergeleitet."),
        selectInput("feedback_device", "Betrifft Gerät (optional)", choices = dev_choices),
        selectInput("feedback_category", "Art der Meldung",
                    choices = c("Problem / Fehler" = "Problem",
                                "Verbesserungsvorschlag" = "Vorschlag",
                                "Frage" = "Frage",
                                "Sonstiges" = "Sonstiges")),
        textAreaInput("feedback_message", "Ihre Nachricht", rows = 5,
                      placeholder = "Beschreiben Sie hier Ihr Anliegen..."),
        actionButton("feedback_submit", "Absenden", class = "btn btn-primary", icon = icon("paper-plane"))
    )
  })
  
  observeEvent(input$feedback_submit, {
    req(rv$authed)
    msg <- trimws(input$feedback_message %||% "")
    if (!nzchar(msg)) {
      showNotification("Bitte geben Sie eine Nachricht ein.", type = "error"); return()
    }
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    ok <- tryCatch({
      dbExecute(con, "
        INSERT INTO app_feedback (created_by, device_id, category, message)
        VALUES ($1, $2, $3, $4)
      ", params = list(rv$user %||% "unbekannt",
                       {
                         fd <- input$feedback_device %||% ""
                         if (identical(fd, "__allgemein__")) "" else fd
                       },
                       input$feedback_category %||% "Sonstiges",
                       msg))
      TRUE
    }, error = function(e) FALSE)
    if (isTRUE(ok)) {
      updateTextAreaInput(session, "feedback_message", value = "")
      showNotification("Vielen Dank! Ihr Feedback wurde übermittelt.",
                       type = "message", duration = 6)
    } else {
      showNotification("Feedback konnte nicht gespeichert werden.", type = "error")
    }
  })
  
  # ---- Änderungsprotokoll / Audit-Trail (Admin) ------------------------------
  # Read-only viewer over app_audit_log with filters and CSV export. The table
  # is append-only -- there is deliberately no delete button, because an audit
  # trail that can be edited is worthless for an accreditation audit.
  audit_action_labels <- c(
    "anmeldung"                = "Anmeldung",
    "anmeldung.fehlgeschlagen" = "Anmeldung fehlgeschlagen",
    "passwort.geaendert"       = "Passwort ge\u00e4ndert",
    "passwort.zurueckgesetzt"  = "Passwort zur\u00fcckgesetzt (Sicherheitsfrage)",
    "passwort.reset.fehlgeschlagen" = "Passwort-Reset: falsche Antwort",
    "abmeldung"                = "Abmeldung",
    "eintrag.neu"              = "Eintrag erstellt",
    "eintrag.geaendert"        = "Eintrag ge\u00e4ndert",
    "eintrag.geloescht"        = "Eintrag gel\u00f6scht",
    "eintrag.bestand"          = "Eintrag (Bestand)",
    "bemerkung.neu"            = "Bemerkung erstellt",
    "bemerkung.geaendert"      = "Bemerkung ge\u00e4ndert",
    "bemerkung.geloescht"      = "Bemerkung gel\u00f6scht",
    "bemerkung.bestand"        = "Bemerkung (Bestand)",
    "info.neu"                 = "Info erstellt",
    "lampe.gewechselt"         = "Lampenwechsel eingetragen",
    "plan.migration"           = "Plan angepasst (System)",
    "info.geaendert"           = "Info ge\u00e4ndert",
    "info.geloescht"           = "Info gel\u00f6scht",
    "nachtrag.eintrag"         = "Nachtrag (fr\u00fcherer Tag)",
    "version.veroeffentlicht"  = "Neue Programmversion",
    "bestand.uebernommen"      = "Datenübernahme"
  )
  # Icon + colour per action, so the timeline is scannable at a glance.
  audit_style <- function(a) {
    switch(as.character(a),
      "anmeldung"                = list(i = "right-to-bracket", c = "sl-info"),
      "anmeldung.fehlgeschlagen" = list(i = "ban",              c = "sl-danger"),
      "passwort.geaendert"       = list(i = "key",              c = "sl-info"),
      "passwort.zurueckgesetzt"  = list(i = "key",              c = "sl-warn"),
      "passwort.reset.fehlgeschlagen" = list(i = "ban",         c = "sl-danger"),
      "abmeldung"                = list(i = "right-from-bracket", c = "sl-muted"),
      "eintrag.neu"              = list(i = "circle-plus",      c = "sl-ok"),
      "eintrag.geaendert"        = list(i = "pen",              c = "sl-warn"),
      "eintrag.geloescht"        = list(i = "trash",            c = "sl-danger"),
      "eintrag.bestand"          = list(i = "box-archive",      c = "sl-muted"),
      "bemerkung.neu"            = list(i = "comment-medical",  c = "sl-ok"),
      "bemerkung.geaendert"      = list(i = "comment-dots",     c = "sl-warn"),
      "bemerkung.geloescht"      = list(i = "comment-slash",    c = "sl-danger"),
      "bemerkung.bestand"        = list(i = "box-archive",      c = "sl-muted"),
      "info.neu"                 = list(i = "circle-info",      c = "sl-ok"),
      "lampe.gewechselt"         = list(i = "lightbulb",        c = "sl-info"),
      "info.geaendert"           = list(i = "pen",              c = "sl-warn"),
      "info.geloescht"           = list(i = "trash",            c = "sl-danger"),
      "nachtrag.eintrag"         = list(i = "clock-rotate-left", c = "sl-warn"),
      "version.veroeffentlicht"  = list(i = "tag",              c = "sl-version"),
      "bestand.uebernommen"      = list(i = "database",         c = "sl-muted"),
      list(i = "circle-dot", c = "sl-muted"))
  }
  audit_label <- function(a) {
    a <- as.character(a)
    lab <- unname(audit_action_labels[a])
    ifelse(is.na(lab), a, lab)
  }
  # "vor 3 Stunden" style relative time, like a commit list.
  audit_relative <- function(ts) {
    mins <- as.numeric(difftime(Sys.time(), ts, units = "mins"))
    vapply(mins, function(m) {
      if (is.na(m))     return("")
      if (m < 1)        return("gerade eben")
      if (m < 60)       return(sprintf("vor %d Min.", round(m)))
      if (m < 1440)     return(sprintf("vor %d Std.", round(m / 60)))
      if (m < 43200) {
        d <- round(m / 1440)
        return(if (d <= 1) "gestern" else sprintf("vor %d Tagen", d))
      }
      mo <- round(m / 43200)
      if (mo <= 1) "vor einem Monat" else sprintf("vor %d Monaten", mo)
    }, character(1))
  }
  
  # Filtered result set, shared by the table and the CSV download.
  audit_rows <- reactive({
    req(rv$authed, identical(rv$role, "admin"))
    rv$audit_refresh
    rng  <- input$audit_range
    from <- if (!is.null(rng)) as.Date(rng[1]) else Sys.Date() - 30
    to   <- if (!is.null(rng) && length(rng) > 1) as.Date(rng[2]) else Sys.Date()
    usr  <- trimws(input$audit_user %||% "")
    dev  <- input$audit_device %||% "__all__"
    act  <- input$audit_action %||% "__all__"
    txt  <- trimws(input$audit_search %||% "")
    lim  <- suppressWarnings(as.integer(input$audit_limit %||% 500))
    if (is.na(lim)) lim <- 500L
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    tryCatch(
      DBI::dbGetQuery(con, "
        SELECT a.ts, a.username, a.user_role, a.action, a.entity_type,
               a.entity_id, a.device_id, COALESCE(d.label, a.device_id) AS device_label,
               a.task_name, a.ref_date, a.row_index,
               a.old_value, a.new_value, a.details, a.app_version,
               a.session_id, a.client_ip
          FROM app_audit_log a
          LEFT JOIN devices d ON d.device_id = a.device_id
         WHERE a.ts >= $1::date AND a.ts < ($2::date + INTERVAL '1 day')
           AND ($3::text = '' OR a.username ILIKE '%' || $3::text || '%')
           AND ($4::text = '__all__' OR a.device_id = $4::text)
           AND ($5::text = '__all__' OR a.action   = $5::text)
           AND ($6::text = '' OR a.task_name ILIKE '%' || $6::text || '%'
                             OR a.entity_id ILIKE '%' || $6::text || '%'
                             OR a.new_value ILIKE '%' || $6::text || '%'
                             OR a.old_value ILIKE '%' || $6::text || '%'
                             OR a.details   ILIKE '%' || $6::text || '%')
         ORDER BY a.ts DESC
         LIMIT $7
      ", params = list(as.character(from), as.character(to), usr, dev, act,
                       txt, lim)),
      error = function(e) NULL)
  })
  
  output$audit_panel <- renderUI({
    req(rv$authed)
    if (!identical(rv$role, "admin"))
      return(tags$p("Nur f\u00fcr Administratoren."))
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    devs <- tryCatch(DBI::dbGetQuery(con,
                                     "SELECT device_id, label FROM devices ORDER BY device_id"),
                     error = function(e) NULL)
    dev_choices <- c("Alle Ger\u00e4te" = "__all__")
    if (!is.null(devs) && nrow(devs))
      dev_choices <- c(dev_choices,
                       setNames(devs$device_id,
                                paste0(devs$label, " (", devs$device_id, ")")))
    act_choices <- c("Alle Aktionen" = "__all__",
                     setNames(names(audit_action_labels),
                              unname(audit_action_labels)))
    tagList(
      tags$div(class = "audit-hint",
               icon("lock"),
               tags$b(" Revisionssicher: "),
               paste0("Dieses Protokoll wird nur erg\u00e4nzt. Eintr\u00e4ge k\u00f6nnen ",
                      "weder ge\u00e4ndert noch gel\u00f6scht werden. Eintr\u00e4ge mit der ",
                      "Kennzeichnung \u201eBestand\u201c stammen aus der Zeit vor ",
                      "Einf\u00fchrung des Protokolls und wurden einmalig \u00fcbernommen.")),
      uiOutput("audit_stats"),
      box(width = 12, status = "primary", solidHeader = FALSE,
          fluidRow(
            column(3, dateRangeInput("audit_range", "Zeitraum",
                                     start = Sys.Date() - 30, end = Sys.Date(),
                                     format = "dd.mm.yyyy", separator = " bis ",
                                     language = "de", weekstart = 1)),
            column(2, textInput("audit_user", "Benutzer", placeholder = "z. B. abe")),
            column(3, selectInput("audit_device", "Ger\u00e4t", choices = dev_choices)),
            column(2, selectInput("audit_action", "Aktion", choices = act_choices)),
            column(2, textInput("audit_search", "Volltextsuche",
                                placeholder = "Aufgabe, Wert \u2026"))
          ),
          fluidRow(
            column(12,
                   tags$div(style = "display:flex; align-items:center; gap:10px; flex-wrap:wrap;",
                            radioButtons("audit_view", NULL,
                                         choices = c("Verlauf" = "timeline",
                                                     "Tabelle" = "table"),
                                         selected = "timeline", inline = TRUE),
                            selectInput("audit_limit", NULL,
                                        choices = c("200 Eintr\u00e4ge" = 200,
                                                    "500 Eintr\u00e4ge" = 500,
                                                    "2.000 Eintr\u00e4ge" = 2000,
                                                    "10.000 Eintr\u00e4ge" = 10000),
                                        selected = 500, width = "160px"),
                            actionButton("audit_reload",
                                         label = tagList(icon("rotate"), " Aktualisieren"),
                                         class = "btn btn-default"),
                            downloadButton("audit_csv", "CSV-Export",
                                           class = "btn btn-primary"),
                            tags$span(style = "color:#6c757d; font-size:13px;",
                                      textOutput("audit_count", inline = TRUE))
                   )
            )
          )
      ),
      box(width = 12, title = "Protokolleintr\u00e4ge", status = "primary",
          solidHeader = TRUE,
          conditionalPanel("input.audit_view == 'timeline'",
                           uiOutput("audit_timeline")),
          conditionalPanel("input.audit_view == 'table'",
                           if (HAS_DT) DT::dataTableOutput("audit_table")
                           else uiOutput("audit_table_plain")))
    )
  })
  
  observeEvent(input$audit_reload, { rv$audit_refresh <- isolate(rv$audit_refresh) + 1L })
  
  # Small KPI strip above the filters: activity at a glance.
  output$audit_stats <- renderUI({
    d <- audit_rows()
    if (is.null(d) || !nrow(d)) return(NULL)
    is_change <- grepl("^(eintrag|bemerkung)\\.(neu|geaendert|geloescht)$", d$action)
    chip <- function(ico, num, lbl) tags$div(class = "audit-chip",
                                             icon(ico), tags$b(num), tags$span(lbl))
    tags$div(class = "audit-chips",
             chip("list", nrow(d), "Eintr\u00e4ge"),
             chip("pen-to-square", sum(is_change), "\u00c4nderungen"),
             chip("users", length(unique(na.omit(d$username[nzchar(d$username %||% "")]))),
                  "Personen"),
             chip("microchip", length(unique(na.omit(d$device_id[!is.na(d$device_id)]))),
                  "Ger\u00e4te"),
             chip("triangle-exclamation",
                  sum(d$action == "anmeldung.fehlgeschlagen", na.rm = TRUE),
                  "fehlgeschl. Anmeldungen"))
  })
  
  output$audit_count <- renderText({
    d <- audit_rows()
    if (is.null(d)) return("Protokoll nicht lesbar.")
    sprintf("%d Eintr\u00e4ge angezeigt.", nrow(d))
  })
  
  # ---- Verlaufsansicht (GitHub-artige Commit-Liste) --------------------------
  output$audit_timeline <- renderUI({
    d <- audit_rows()
    if (is.null(d)) return(tags$p("Protokoll nicht lesbar."))
    if (!nrow(d))  return(tags$p("Keine Eintr\u00e4ge f\u00fcr die gew\u00e4hlten Filter."))
    nn  <- function(x) { x <- as.character(x); ifelse(is.na(x), "", x) }
    ts  <- as.POSIXct(d$ts)
    rel <- audit_relative(ts)
    day <- format(ts, "%Y-%m-%d")
    
    rows <- lapply(seq_len(nrow(d)), function(i) {
      st  <- audit_style(d$action[i])
      who <- nn(d$username[i]); if (!nzchar(who)) who <- "\u2013"
      ini <- toupper(substr(who, 1, 2))
      ov  <- nn(d$old_value[i]); nv <- nn(d$new_value[i])
      
      # Headline: the task name if we have one, otherwise the generic object id.
      headline <- nn(d$task_name[i])
      if (!nzchar(headline)) headline <- nn(d$entity_id[i])
      if (!nzchar(headline)) headline <- audit_label(d$action[i])
      
      # Release entries render their bullet list instead of an old->new diff.
      is_release <- identical(as.character(d$action[i]), "version.veroeffentlicht")
      
      meta <- tagList(
        tags$span(class = "au-badge", audit_label(d$action[i])),
        if (nzchar(nn(d$device_label[i])))
          tags$span(class = "au-chip", icon("microchip"), " ", nn(d$device_label[i])),
        if (nzchar(nn(d$ref_date[i])))
          tags$span(class = "au-chip", icon("calendar-day"), " ",
                    format(as.Date(d$ref_date[i]), "%d.%m.%Y")),
        if (!is.na(d$row_index[i]))
          tags$span(class = "au-chip", "Zeile ", d$row_index[i]),
        if (nzchar(nn(d$app_version[i])) && !is_release)
          tags$span(class = "au-chip", "v", nn(d$app_version[i]))
      )
      
      body <- if (is_release) {
        tags$ul(class = "au-release",
                lapply(strsplit(nn(d$details[i]), "\n", fixed = TRUE)[[1]],
                       function(l) if (nzchar(trimws(l))) tags$li(l)))
      } else if (nzchar(ov) || nzchar(nv)) {
        tags$div(class = "au-diff",
                 tags$span(class = "au-old", if (nzchar(ov)) ov else "(leer)"),
                 tags$span(class = "au-arrow", HTML("&rarr;")),
                 tags$span(class = "au-new", if (nzchar(nv)) nv else "(leer)"))
      } else NULL
      
      tags$li(class = "au-item",
        tags$div(class = paste("au-dot", st$c), icon(st$i)),
        tags$div(class = "au-body",
          tags$div(class = "au-head",
                   tags$span(class = "au-avatar", ini),
                   tags$b(who),
                   tags$span(class = "au-title", headline),
                   tags$span(class = "au-time",
                             title = format(ts[i], "%d.%m.%Y %H:%M:%S"),
                             rel[i])),
          tags$div(class = "au-meta", meta),
          body,
          if (nzchar(nn(d$details[i])) && !is_release)
            tags$div(class = "au-details", icon("circle-info"), " ", nn(d$details[i]))
        )
      )
    })
    
    # Group by calendar day, like a commit history.
    out <- list()
    for (dd in unique(day)) {
      idx <- which(day == dd)
      out <- c(out, list(
        tags$div(class = "au-daysep",
                 icon("calendar"), " ",
                 to_german_date_str(format(as.Date(dd), "%A, %d.%m.%Y")),
                 tags$span(class = "au-daycount",
                           sprintf("%d Eintr\u00e4ge", length(idx)))),
        tags$ul(class = "au-list", rows[idx])))
    }
    tags$div(class = "audit-timeline", out)
  })
  
  # Shared display formatting for both the DT viewer and the CSV export.
  audit_display <- function(d) {
    nn <- function(x) { x <- as.character(x); ifelse(is.na(x), "", x) }
    out <- data.frame(
      Zeitpunkt = format(as.POSIXct(d$ts), "%d.%m.%Y %H:%M:%S"),
      Benutzer  = nn(d$username),
      Rolle     = nn(d$user_role),
      Aktion    = audit_label(d$action),
      Geraet    = nn(d$device_label),
      Aufgabe   = nn(d$task_name),
      Datum     = ifelse(is.na(d$ref_date), "",
                         format(as.Date(d$ref_date), "%d.%m.%Y")),
      Zeile     = nn(d$row_index),
      Vorher    = nn(d$old_value),
      Nachher   = nn(d$new_value),
      Details   = gsub("\n", " / ", nn(d$details), fixed = TRUE),
      Version   = nn(d$app_version),
      check.names = FALSE, stringsAsFactors = FALSE
    )
    names(out)[names(out) == "Geraet"] <- "Ger\u00e4t"
    out
  }
  
  if (HAS_DT) {
    output$audit_table <- DT::renderDataTable({
      d <- audit_rows()
      if (is.null(d) || !nrow(d))
        return(DT::datatable(
          data.frame(Hinweis = "Keine Eintr\u00e4ge im gew\u00e4hlten Zeitraum."),
          rownames = FALSE, options = list(dom = "t")))
      DT::datatable(audit_display(d), rownames = FALSE, filter = "top",
                    options = list(pageLength = 25, order = list(),
                                   scrollX = TRUE))
    })
  } else {
    output$audit_table_plain <- renderUI({
      d <- audit_rows()
      if (is.null(d) || !nrow(d))
        return(tags$p("Keine Eintr\u00e4ge im gew\u00e4hlten Zeitraum."))
      out <- utils::head(audit_display(d), 500)
      tags$div(style = "overflow-x:auto;",
               tags$table(class = "table table-striped table-condensed",
                          tags$thead(tags$tr(lapply(names(out), tags$th))),
                          tags$tbody(lapply(seq_len(nrow(out)), function(i)
                            tags$tr(lapply(out[i, ], function(v) tags$td(v)))))),
               tags$p(style = "color:#6c757d; font-size:12px;",
                      "Anzeige auf 500 Zeilen begrenzt \u2013 vollst\u00e4ndige ",
                      "Daten per CSV-Export."))
    })
  }
  
  output$audit_csv <- downloadHandler(
    filename = function()
      sprintf("Aenderungsprotokoll_%s.csv", format(Sys.time(), "%Y-%m-%d_%H%M")),
    content = function(file) {
      d <- audit_rows()
      out <- if (is.null(d) || !nrow(d)) data.frame() else audit_display(d)
      # UTF-8 BOM so Excel on Windows shows umlauts correctly; semicolon
      # separator matches the German Excel default.
      con_f <- file(file, open = "wb")
      on.exit(close(con_f), add = TRUE)
      writeBin(charToRaw("\ufeff"), con_f)
      writeBin(charToRaw(paste0(
        paste(utils::capture.output(
          utils::write.table(out, stdout(), sep = ";", row.names = FALSE,
                             qmethod = "double")),
          collapse = "\r\n"), "\r\n")), con_f)
    }
  )
  
  # ---- Feedback: admin inbox ------------------------------------------------
  output$feedback_admin_box <- renderUI({
    req(rv$authed)
    if (!identical(rv$role, "admin")) return(tags$p("Nur für Administratoren."))
    rv$feedback_refresh  # dependency so the list updates after resolve/delete
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    fb <- tryCatch(
      DBI::dbGetQuery(con, "SELECT id, created_at, created_by, device_id, category, message, resolved
                            FROM app_feedback ORDER BY resolved ASC, created_at DESC"),
      error = function(e) NULL)
    if (is.null(fb) || !nrow(fb)) return(tags$p("Noch keine Rückmeldungen eingegangen."))
    label_of <- tryCatch({
      d <- DBI::dbGetQuery(con, "SELECT device_id, label FROM devices")
      setNames(d$label, d$device_id)
    }, error = function(e) c())
    
    rows_ui <- lapply(seq_len(nrow(fb)), function(i) {
      r <- fb[i, ]
      dev_txt <- if (nzchar(r$device_id %||% ""))
        (label_of[[r$device_id]] %||% r$device_id) else "Allgemein"   # Demo: ohne Geraete-Kennung
      when <- tryCatch(format(as.POSIXct(r$created_at, tz = "Europe/Berlin"), "%d.%m.%Y %H:%M"),
                       error = function(e) "")
      is_res <- isTRUE(r$resolved)
      tags$div(
        style = sprintf("border:1px solid %s; border-left:5px solid %s; border-radius:8px;
                         padding:12px 16px; margin-bottom:12px; background:%s;",
                        if (is_res) "#cfe8cf" else "#ffe08a",
                        if (is_res) "#28a745" else "#f0ad4e",
                        if (is_res) "#f4fbf4" else "#fffdf5"),
        tags$div(style = "font-size:12px; color:#666; margin-bottom:4px;",
                 tags$b(r$category %||% ""), " \u00b7 ", dev_txt, " \u00b7 ",
                 "von ", tags$b(r$created_by %||% "?"), " \u00b7 ", when,
                 if (is_res) tags$span(style = "color:#28a745; font-weight:700;",
                                       " \u00b7 erledigt") else NULL),
        tags$div(style = "white-space:pre-wrap; margin:6px 0 10px;", r$message %||% ""),
        tags$div(
          actionButton(paste0("fb_toggle_", r$id),
                       label = if (is_res) "Als offen markieren" else "Als erledigt markieren",
                       class = if (is_res) "btn btn-sm btn-default" else "btn btn-sm btn-success"),
          actionButton(paste0("fb_delete_", r$id), label = "Löschen",
                       class = "btn btn-sm btn-danger", style = "margin-left:6px;")
        )
      )
    })
    n_open <- sum(!fb$resolved)
    tagList(
      tags$p(style = "color:#555; margin-bottom:14px;",
             icon("inbox"), sprintf(" %d Meldung(en), davon %d offen.", nrow(fb), n_open)),
      rows_ui
    )
  })
  
  # Dynamic observers for the per-feedback toggle/delete buttons.
  observe({
    req(rv$authed, identical(rv$role, "admin"))
    con <- pg_con(); on.exit(dbDisconnect(con), add = TRUE)
    ids <- tryCatch(DBI::dbGetQuery(con, "SELECT id FROM app_feedback")$id, error = function(e) integer(0))
    for (fid in ids) {
      local({
        this_id <- fid
        tog <- paste0("fb_toggle_", this_id)
        del <- paste0("fb_delete_", this_id)
        if (is.null(rv$fb_obs) || !(tog %in% rv$fb_obs)) {
          observeEvent(input[[tog]], {
            con2 <- pg_con(); on.exit(dbDisconnect(con2), add = TRUE)
            tryCatch(dbExecute(con2,
                               "UPDATE app_feedback SET resolved = NOT resolved WHERE id = $1",
                               params = list(this_id)), error = function(e) NULL)
            rv$feedback_refresh <- isolate(rv$feedback_refresh %||% 0L) + 1L
          }, ignoreInit = TRUE)
          observeEvent(input[[del]], {
            con2 <- pg_con(); on.exit(dbDisconnect(con2), add = TRUE)
            tryCatch(dbExecute(con2, "DELETE FROM app_feedback WHERE id = $1",
                               params = list(this_id)), error = function(e) NULL)
            rv$feedback_refresh <- isolate(rv$feedback_refresh %||% 0L) + 1L
          }, ignoreInit = TRUE)
          rv$fb_obs <- c(isolate(rv$fb_obs), tog)
        }
      })
    }
  })

  # Demo: Auto-Login, Hinweisleiste, Willkommensdialog (laeuft in server())
  source(file.path("R", "09_demo_server.R"), local = TRUE)
}

shinyApp(ui, server)
