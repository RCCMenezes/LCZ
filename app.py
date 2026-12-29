import gradio as gr
import subprocess
import os
import time

RSCRIPT = "Rscript"
R_SCRIPT_FILE = "r_scripts/lcz.R"
OUTPUT_DIR = "outputs"

MAX_TENTATIVAS = 3
ESPERA_SEGUNDOS = 5
LIMITE_SEGUNDOS = 300

# Limites de rede para o R (GDAL), para não ficar parado se o servidor não responder
R_ENV = {
    **os.environ,
    "GDAL_HTTP_CONNECTTIMEOUT": "20",
    "GDAL_HTTP_LOW_SPEED_TIME": "30",
    "GDAL_HTTP_LOW_SPEED_LIMIT": "100",
}

LOCAL_NAO_ENCONTRADO = 2
FALHA_DE_REDE = 3


def executar_r(city):
    """Corre o script R e devolve o código de saída."""
    try:
        return subprocess.run(
            [RSCRIPT, R_SCRIPT_FILE, city], env=R_ENV, timeout=LIMITE_SEGUNDOS
        ).returncode
    except subprocess.TimeoutExpired:
        return FALHA_DE_REDE


def so_mensagem(texto):
    return None, None, None, texto, ""

def run_lcz(city):
    if not city or city.strip() == "":
        yield so_mensagem("⚠️ Informe um local válido.")
        return

    # Cada tentativa é um processo R novo: o GDAL guarda em memória que o ficheiro falhou
    for tentativa in range(1, MAX_TENTATIVAS + 1):
        if tentativa == 1:
            yield so_mensagem("⏳ A processar...")
        else:
            yield so_mensagem(
                "⏳ O servidor não respondeu. "
                f"Tentativa {tentativa} de {MAX_TENTATIVAS}..."
            )
            time.sleep(ESPERA_SEGUNDOS)

        codigo = executar_r(city)
        if codigo != FALHA_DE_REDE:
            break

    if codigo == LOCAL_NAO_ENCONTRADO:
        yield so_mensagem(
            f"❌ Não encontrei «{city.strip()}». Verifique o nome ou junte o país, "
            "por exemplo: Porto, Portugal."
        )
        return
    if codigo == FALHA_DE_REDE:
        yield so_mensagem(
            "❌ Não foi possível obter o mapa agora: o servidor de mapas (Zenodo) ou o de "
            f"localização (OpenStreetMap) não respondeu em {MAX_TENTATIVAS} tentativas. "
            "Tente de novo daqui a alguns minutos."
        )
        return
    if codigo != 0:
        yield so_mensagem("❌ Ocorreu um erro ao processar este local. O detalhe está no registo da aplicação.")
        return

    safe = city.replace(" ", "_")

    map_png  = os.path.join(OUTPUT_DIR, f"lcz_map_{safe}.png")
    area_png = os.path.join(OUTPUT_DIR, f"lcz_area_{safe}.png")
    csv_file = os.path.join(OUTPUT_DIR, f"lcz_area_{safe}.csv")
    txt_file = os.path.join(OUTPUT_DIR, f"lcz3_area_{safe}.txt")

    with open(txt_file, "r", encoding="utf-8") as f:
        lcz3_text = f.read()

    yield map_png, area_png, csv_file, "✔️ Processamento concluído", lcz3_text


with gr.Blocks(title="LCZ Explorer (R + Python + Docker)") as demo:
    gr.Markdown("## 🌆 LCZ Explorer")

    city_input = gr.Textbox(label="Cidade", placeholder="Ex: Porto, Portugal")
    run_btn = gr.Button("Executar R")
    status = gr.Markdown()

    with gr.Row():
        map_img  = gr.Image(label="Mapa LCZ", type="filepath", show_label=False)
        area_img = gr.Image(label="Distribuição de LCZ", type="filepath", show_label=False)

    lcz3_area = gr.Markdown()
    csv_out = gr.File(label="Download CSV")

    run_btn.click(
        fn=run_lcz,
        inputs=city_input,
        outputs=[map_img, area_img, csv_out, status, lcz3_area]
    )

demo.queue()
demo.launch(server_name="0.0.0.0", server_port=7860)
