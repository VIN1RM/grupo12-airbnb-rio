# Grupo 12 · Hospedagem no Rio de Janeiro (Inside Airbnb + IBGE)

Disciplina: Data Science · Engenharia de Software · Campus Anápolis (UniEvangélica)
Checkpoint: **CP1, fontes aprovadas e primeiro merge validado**

## Tema e pergunta-guia

**Tema:** Turismo, hospedagem no Rio de Janeiro.

**Pergunta-guia:** quanto custa uma diária no Rio e o perfil do bairro (população, domicílios, alfabetização) ajuda a explicar a diferença de preço?

## Integrantes - 8º Período turma A

- Geovanna Teresa Felix - 2313275
- Rafael França Martins - 2310947
- Samuel Elias Morais Pereira - 2310544
- Vinícius Rodrigues Martins - 2311066

## Fontes de dados

| # | Papel | Nome | Publicador | Link | Data da coleta | Formato |
|---|---|---|---|---|---|---|
| 1 | **Principal** | Inside Airbnb, `listings.csv.gz` (Rio de Janeiro) | Inside Airbnb | https://insideairbnb.com/get-the-data/ | captura de 22/09/2026 | CSV (gzip) |
| 2 | Nova | Censo Demográfico 2022, Agregados por Bairro, **básico** (população e domicílios) | IBGE | https://ftp.ibge.gov.br/Censos/Censo_Demografico_2022/Agregados_por_Setores_Censitarios/Agregados_por_Bairro_csv/Agregados_por_bairros_basico_BR_20260520.zip | arquivo publicado em 20/05/2026; baixado em 02/12/2026 | CSV (zip) |
| 3 | Nova | Censo Demográfico 2022, Agregados por Bairro, **alfabetização** | IBGE | https://ftp.ibge.gov.br/Censos/Censo_Demografico_2022/Agregados_por_Setores_Censitarios/Agregados_por_Bairro_csv/Agregados_por_bairros_alfabetizacao_BR.zip | arquivo publicado em 12/11/2024; baixado em 02/12/2026 | CSV (zip) |

As fontes 2 e 3 vêm de um publicador diferente da fonte principal (IBGE vs. Inside Airbnb).

**Chave de junção:** bairro (`neighbourhood_cleansed` no Airbnb × `NM_BAIRRO` no IBGE), normalizado sem acento, em maiúsculas e sem espaços extras. Dois bairros com grafia diferente (`FREGUESIA (ILHA)` e `OSWALDO CRUZ`) foram harmonizados com `difflib`.

## Estrutura

```
README.md
01_extracao_integracao.ipynb   notebook do CP1 (versão parcial)
dados/
  brutos/                      listings.csv.gz (+ zips do IBGE, baixados pelo notebook)
  processados/                 listings_integrado.csv (gerado pelo notebook)
```

## Como rodar

1. `python -m pip install pandas jupyter ipykernel`
2. Abrir `01_extracao_integracao.ipynb` e usar **Kernel → Restart & Run All**.
   Os zips do IBGE são baixados automaticamente para `dados/brutos/` se ainda não estiverem lá.

## Resultado do primeiro merge

- Anúncios do Airbnb (após limpeza): **39.933** antes e depois do merge, sem multiplicação de linhas.
- Com correspondência no IBGE: **39.933 (100%)**; sem correspondência: **0**.
- Bairros do IBGE sem anúncio na captura: **6**.
- Explicação detalhada no notebook, seção 5.

## Status do CP1

- [x] Fontes escolhidas e documentadas
- [x] Leitura e limpeza básica (tipos, textos, ausentes, duplicidades)
- [x] Harmonização da chave de junção
- [x] Merge com `indicator=True` e `validate="m:1"` (e `"1:1"` entre as tabelas do IBGE)
