# =============================================================================
# 02_theme.R
# Colour constants and the fresh/AdminLTE theme.
# Erzeugt von make_demo.R aus ../wartungsplan-test/app.R (v1.13.0) -- nicht von Hand aendern.
# =============================================================================


# ----------------------------- THEME (fresh/AdminLTE) -------------------------
DARK_BLUE <- "#003B73"
MID_TEAL  <- "#136377"
LIGHT_BG  <- "#eaeaea"

apptheme <- create_theme(
  adminlte_color(light_blue = DARK_BLUE),
  adminlte_sidebar(
    width = "250px",
    dark_bg = MID_TEAL,
    dark_hover_bg = "#0f5262",
    dark_color = "#FFFFFF"
  ),
  adminlte_global(content_bg = LIGHT_BG)
)
