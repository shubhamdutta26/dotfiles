#!/usr/bin/env Rscript

start_time <- proc.time()

# ==================================================
# 1. Configuration
# ==================================================

options(
  repos = c(
    CRAN = "https://packagemanager.posit.co/cran/latest"
  ),
  pak.upgrade = FALSE,
  pak.ask = FALSE,
  pak.sysreqs = FALSE,
  Ncpus = max(1L, parallel::detectCores() - 1L),
  timeout = 600
)

# Arch Linux configuration
Sys.setenv(
  DOWNLOAD_STATIC_LIBV8 = "1",
  R_REMOTES_UPGRADE = "never"
)

# ==================================================
# 2. Configure personal R library
# ==================================================

user_lib <- Sys.getenv("R_LIBS_USER")

dir.create(
  user_lib,
  recursive = TRUE,
  showWarnings = FALSE
)

.libPaths(c(user_lib, .libPaths()))

# ==================================================
# 3. Helper functions
# ==================================================

is_installed <- function(pkg) {
  pkg %in% rownames(installed.packages())
}

missing_packages <- function(packages) {
  packages[!vapply(packages, is_installed, logical(1))]
}

install_cran <- function(packages) {
  missing <- missing_packages(packages)

  for (pkg in setdiff(packages, missing)) {
    message("[SKIP] ", pkg, " already installed")
  }

  if (length(missing)) {
    pak::pkg_install(
      missing,
      lib = user_lib,
      upgrade = FALSE,
      ask = FALSE
    )
  }
}

# ==================================================
# 4. Bootstrap pak
# ==================================================

if (!is_installed("pak")) {
  install.packages("pak", lib = user_lib)
} else {
  message("[SKIP] pak already installed")
}

# ==================================================
# 5. CRAN packages
# ==================================================

# Install V8 separately
install_cran("V8")

cran_packages <- c(
  "ragg",
  "tidyverse",
  "gt",
  "ggtext",
  "ggsci",
  "here",
  "devtools",
  "drc",
  "janitor",
  "quarto",
  "prismatic",
  "pheatmap",
  "BiocManager",
  "languageserver",
  "lintr",
  "reticulate"
)

install_cran(cran_packages)

# ==================================================
# 6. Bioconductor packages
# ==================================================

# bioc_packages <- c(
#   "msa"
# )

# missing_bioc <- missing_packages(bioc_packages)

# if (length(missing_bioc)) {
#   BiocManager::install(
#     missing_bioc,
#     lib = user_lib,
#     ask = FALSE,
#     update = FALSE
#   )
# } else {
#   message("[SKIP] Bioconductor packages already installed")
# }

# ==================================================
# 7. GitHub packages
# ==================================================

github_packages <- c(
  sdtools = "shubhamdutta26/sdtools"
)

for (pkg in names(github_packages)) {
  if (is_installed(pkg)) {
    message("[SKIP] ", pkg, " already installed")
  } else {
    pak::pkg_install(
      github_packages[[pkg]],
      lib = user_lib,
      upgrade = FALSE,
      ask = FALSE
    )
  }
}

# ==================================================
# 8. Verify all packages
# ==================================================

all_packages <- unique(c(
  "pak",
  "V8",
  cran_packages,
  # bioc_packages,
  names(github_packages)
))

failed <- missing_packages(all_packages)

if (length(failed)) {
  stop(
    "Missing packages: ",
    paste(failed, collapse = ", ")
  )
}

# ==================================================
# 9. Report elapsed time
# ==================================================

elapsed <- (proc.time() - start_time)[3]

cat("\nAll requested R packages are installed.\n")

cat(
  sprintf(
    "Elapsed time: %02d:%02d:%04.1f (h:m:s)\n",
    as.integer(elapsed %/% 3600),
    as.integer((elapsed %% 3600) %/% 60),
    elapsed %% 60
  )
)

