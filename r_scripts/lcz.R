message("SCRIPT ATUALIZADO")

args <- commandArgs(trailingOnly = TRUE)

if (length(args) < 1) {
  stop("Uso: Rscript lcz.R \"Nome da Cidade\"")
}

city_name <- args[1]
safe_name <- gsub(" ", "_", city_name)

out_dir <- "outputs"
if (!dir.exists(out_dir)) dir.create(out_dir, recursive = TRUE)

out_png <- file.path(out_dir, paste0("lcz_area_", safe_name, ".png"))
out_csv <- file.path(out_dir, paste0("lcz_area_", safe_name, ".csv"))
out_map <- file.path(out_dir, paste0("lcz_map_", safe_name, ".png"))
out_txt <- file.path(out_dir, paste0("lcz3_area_", safe_name, ".txt"))

suppressPackageStartupMessages({
  library(LCZ4r)
  library(ggplot2)
  library(terra)
})

# ===============================
# CORES E NOMES LCZ (1–17)
# Cores do pacote LCZ4r (lcz_cal_area / lcz_plot_map)
# ===============================
cores_lcz <- c(
  "#910613", "#D9081C", "#FF0A22",
  "#C54F1E", "#FF6628", "#FF985E",
  "#FDED3F", "#BBBBBB", "#FFCBAB",
  "#565656", "#006A18", "#00A926",
  "#628432", "#B5DA7F", "#000000",
  "#FCF7B1", "#656BFA"
)

lcz_labels_pt <- c(
  "Compacto – edifícios altos",
  "Compacto – edifícios médios",
  "Compacto – edifícios baixos",
  "Aberto – edifícios altos",
  "Aberto – edifícios médios",
  "Aberto – edifícios baixos",
  "Edifícios leves e baixos",
  "Edifícios grandes e baixos",
  "Construção esparsa",
  "Indústria pesada",
  "Floresta densa",
  "Árvores dispersas",
  "Arbustos e mato",
  "Vegetação baixa",
  "Rocha nua ou pavimentado",
  "Solo exposto ou areia",
  "Água"
)
stopifnot(length(cores_lcz) == 17, length(lcz_labels_pt) == 17)

# Percentagens com duas casas decimais e vírgula (ex.: 51,38%)
fmt_perc <- function(x) paste0(formatC(x, format = "f", digits = 2, decimal.mark = ","), "%")

cores_lcz_named  <- setNames(cores_lcz, as.character(1:17))
labels_lcz_named <- setNames(lcz_labels_pt, as.character(1:17))

# ===============================
# OBTER MAPA LCZ
# ===============================
message(">> Obtendo mapa LCZ para: ", city_name)

# O recorte de cada cidade fica guardado em cache/. Se já existir, não volta ao Zenodo.
# Códigos de saída lidos pelo app.py: 2 = local não encontrado, 3 = falha de rede.
cache_dir <- "cache"
if (!dir.exists(cache_dir)) dir.create(cache_dir, recursive = TRUE)
cache_key  <- gsub("[^[:alnum:]]+", "_", tolower(trimws(city_name)))
cache_file <- file.path(cache_dir, paste0("lcz_", cache_key, ".tif"))

sair <- function(codigo, texto) {
  message(">> ERRO: ", texto)
  quit(save = "no", status = codigo)
}

# O Rio de Janeiro vem incluído em exemplos/ e abre sem depender do Zenodo.
exemplo_file <- file.path("exemplos", paste0("lcz_", sub("_(brasil|brazil)$", "", cache_key), ".tif"))
if (file.exists(exemplo_file)) cache_file <- exemplo_file

lcz_map <- NULL
if (file.exists(cache_file)) {
  lcz_map <- tryCatch(terra::rast(cache_file) + 0, error = function(e) NULL)
  if (!is.null(lcz_map)) message(">> Recorte lido da cache: ", cache_file)
}

if (is.null(lcz_map)) {
  avisos_leitura <- character(0)
  lcz_map <- tryCatch(
    withCallingHandlers(
      lcz_get_map(city = city_name),
      warning = function(w) {
        if (grepl("curl|http|tiff|read", conditionMessage(w), ignore.case = TRUE)) {
          avisos_leitura <<- c(avisos_leitura, conditionMessage(w))
        }
      }
    ),
    error = function(e) {
      m <- conditionMessage(e)
      if (grepl("can't be found|No polygonal boundary", m)) sair(2, m)
      sair(3, m)
    }
  )
  # Um recorte incompleto não é aceite nem guardado
  if (length(avisos_leitura) > 0) sair(3, paste(avisos_leitura, collapse = " | "))
  if (all(is.na(terra::values(lcz_map)))) sair(2, "o recorte não tem células LCZ")

  # Escreve primeiro num ficheiro temporário, para nunca deixar um recorte a meio
  tmp <- tempfile(tmpdir = cache_dir, fileext = ".tif")
  terra::writeRaster(lcz_map, tmp, datatype = "INT1U", overwrite = TRUE)
  file.rename(tmp, cache_file)
  message(">> Recorte guardado: ", cache_file)
}
names(lcz_map) <- "lcz"

# ===============================
# ÁREA POR CLASSE
# ===============================
p0  <- lcz_cal_area(lcz_map)
bar <- as.data.frame(p0$data)

bar$lcz <- factor(bar$lcz, levels = 1:17)

# ===============================
# ÁREA LCZ 3 (ha)
# ===============================
bar_lcz3 <- bar[bar$lcz == 3, ]

if (nrow(bar_lcz3) == 0) {
  area_lcz3_ha <- 0
} else {
  area_lcz3_ha <- bar_lcz3$area_km2 * 100
}

writeLines(
  paste0(
    "LCZ 3 (Compacto – edifícios baixos): ",
    round(area_lcz3_ha, 2),
    " ha"
  ),
  out_txt
)

# ===============================
# GRÁFICO DE ÁREA
# ===============================
p <- ggplot(bar, aes(x = lcz, y = area_km2, fill = lcz)) +
  geom_col() +
  geom_text(
    aes(label = fmt_perc(area_perc)),
    vjust = -0.3,
    size = 3
  ) +
  scale_fill_manual(
    values = cores_lcz_named,
    labels = labels_lcz_named,
    name   = "Classe LCZ"
  ) +
  labs(
    title = paste("Distribuição de LCZ –", city_name),
    x = "Código LCZ",
    y = expression("Área (km"^2*")")
  ) +
  theme_minimal()

ggsave(out_png, p, width = 10, height = 6, dpi = 300)
write.csv(bar, out_csv, row.names = FALSE)

# ===============================
# MAPA LCZ COM LEGENDA
# ===============================
png(out_map, width = 1400, height = 900)

layout(matrix(c(1, 2), nrow = 1), widths = c(2.6, 1.4))

# O raster traz a sua própria tabela de cores, que se sobrepõe a col=.
# Numa cópia, só para desenhar, usa-se a tabela de cores acima.
lcz_plot <- lcz_map
coltab(lcz_plot) <- data.frame(value = 1:17, col = cores_lcz)
classes_presentes <- sort(as.integer(as.character(bar$lcz)))

par(mar = c(4, 4, 4, 2))
plot(
  lcz_plot,
  legend = FALSE,
  main = paste("Mapa LCZ –", city_name)
)

par(mar = c(4, 0, 4, 0))
plot.new()
legend(
  "left",
  legend = paste(classes_presentes, "-", lcz_labels_pt[classes_presentes]),
  fill   = cores_lcz[classes_presentes],
  title  = "Classe LCZ",
  cex    = 1.5,
  y.intersp = 1.3,
  bty    = "n"
)

dev.off()

message(">> LCZ finalizado com sucesso")
