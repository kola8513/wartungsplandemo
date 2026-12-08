# =============================================================================
# build_guide.R -- prints the demo reader guides (docs/anleitung/*.html) to PDF.
#
#   Rscript tools/build_guide.R          (run in the folder wartungsplandemo, on a PC with Chrome)
#
# Output (linked from the demo's "?" menu, see WP_DOC_PDF in R/08_demo.R):
#   www/wartungsplan-demo-anleitung.pdf   (German)
#   www/wartungsplan-demo-guide-en.pdf    (English)
# =============================================================================

chrome <- Filter(file.exists, c(
  "C:/Program Files/Google/Chrome/Application/chrome.exe",
  "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe",
  "/usr/bin/google-chrome", "/usr/bin/chromium"))[1]
if (is.na(chrome)) stop("Chrome or Edge not found.")

guides <- c("docs/anleitung/anleitung_de.html" = "www/wartungsplan-demo-anleitung.pdf",
            "docs/anleitung/guide_en.html"     = "www/wartungsplan-demo-guide-en.pdf")

for (src in names(guides)) {
  out <- normalizePath(guides[[src]], mustWork = FALSE)
  url <- paste0("file:///", utils::URLencode(gsub("\\\\", "/", normalizePath(src))))
  q   <- function(x) shQuote(x, type = if (.Platform$OS.type == "windows") "cmd" else "sh")
  status <- system2(chrome, c("--headless=new", "--disable-gpu", "--no-pdf-header-footer",
                              q(paste0("--print-to-pdf=", out)), q(url)),
                    stdout = FALSE, stderr = FALSE)
  if (status != 0 || !file.exists(out)) stop("PDF not created: ", out)
  message(sprintf("%s -> %s (%d pages)", src, guides[[src]], pdftools::pdf_info(out)$pages))
}
