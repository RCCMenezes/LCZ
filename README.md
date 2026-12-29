# LCZ Explorer

Aplicação web que mostra as Zonas Climáticas Locais (LCZ, *Local Climate Zones*) de uma cidade. Escreve-se o nome do local e a aplicação devolve o mapa, a área de cada classe em gráfico e um ficheiro CSV.

A interface é em Python (Gradio), o processamento é em R (pacote LCZ4r) e tudo corre num contentor Docker.

> **Resultados exploratórios.** Vêm do mapa mundial de LCZ e não foram validados com dados locais. Não devem ser usados como única base para decisões.

## Como usar

É preciso ter o Docker instalado e ligação à internet.

```bash
docker build -t lcz-explorer .
docker run -d --name lcz-explorer -p 7860:7860 -v lcz-cache:/app/cache lcz-explorer
```

A construção instala o R e os pacotes geoespaciais, por isso demora. A imagem ocupa cerca de 3,5 GB.

Depois, abrir http://localhost:7860, escrever um local (por exemplo, `Rio de Janeiro`) e carregar em «Executar R». O recorte do Rio de Janeiro vem incluído em `exemplos/` e abre logo. As outras cidades são lidas do Zenodo na primeira vez, o que pode levar alguns minutos quando o servidor está lento.

## Como funciona

1. O LCZ4r procura o limite da cidade no OpenStreetMap (serviço Nominatim).
2. Lê do Zenodo só a parte do mapa mundial que cobre esse limite.
3. Calcula a área de cada classe e cria o mapa, o gráfico e o CSV.
4. Guarda o recorte da cidade em `cache/`, para não voltar a pedi-lo.

Se um dos servidores não responder, a aplicação tenta até três vezes e depois mostra uma mensagem clara.

## Classes LCZ

| Código | Classe | Código | Classe |
|---|---|---|---|
| 1 | Compacto, edifícios altos | 10 | Indústria pesada |
| 2 | Compacto, edifícios médios | 11 (A) | Floresta densa |
| 3 | Compacto, edifícios baixos | 12 (B) | Árvores dispersas |
| 4 | Aberto, edifícios altos | 13 (C) | Arbustos e mato |
| 5 | Aberto, edifícios médios | 14 (D) | Vegetação baixa |
| 6 | Aberto, edifícios baixos | 15 (E) | Rocha nua ou pavimentado |
| 7 | Edifícios leves e baixos | 16 (F) | Solo exposto ou areia |
| 8 | Edifícios grandes e baixos | 17 (G) | Água |
| 9 | Construção esparsa | | |

## Limitações

- O mapa mundial tem uma resolução de 100 m, adequada à escala da cidade e não à do edifício.
- O limite usado é o que o OpenStreetMap devolve para o nome escrito. Convém juntar o país.
- A aplicação depende de o Zenodo e o Nominatim estarem disponíveis, exceto para o Rio de Janeiro, já incluído, e para as cidades já guardadas em `cache/`.

## Licença

O código deste repositório está sob a licença [MIT](LICENSE). O mapa mundial, o LCZ4r e os dados do OpenStreetMap mantêm as licenças próprias, indicadas abaixo.

## Créditos

- **LCZ4r**, de [Max Anjos](https://bymaxanjos.github.io/LCZ4r/authors.html), licença MIT: obtenção do mapa, cálculo das áreas e cores das classes. [Código](https://github.com/ByMaxAnjos/LCZ4r)
- **Mapa mundial de LCZ**, licença CC BY 4.0: Demuzere, M., Kittner, J., Martilli, A., Mills, G., Moede, C., Stewart, I. D., van Vliet, J. e Bechtel, B. (2022). *Global map of Local Climate Zones*. Zenodo. https://doi.org/10.5281/zenodo.6364594. O LCZ4r lê a versão 3.0.0, de 2023: https://doi.org/10.5281/zenodo.8419340. O ficheiro `exemplos/lcz_rio_de_janeiro.tif` é um recorte dessa versão pelo limite do município do Rio de Janeiro no OpenStreetMap, sem alterar as classes, e mantém a licença [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
- **Limites das cidades**: © colaboradores do [OpenStreetMap](https://www.openstreetmap.org/copyright), licença ODbL.
