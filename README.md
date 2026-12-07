# Grupo 12 · Hospedagem no Rio de Janeiro (Inside Airbnb + IBGE)

Disciplina: Data Science · Engenharia de Software · Campus Anápolis (UniEvangélica)
Checkpoint: **CP3, perguntas, hipóteses e rascunho do painel** (CP1: fontes e primeiro merge · CP2: banco SQLite e primeiras consultas)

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

**Chave de junção:** bairro (`neighbourhood_cleansed` no Airbnb × `NM_BAIRRO` no IBGE), normalizado sem acento, em maiúsculas e sem espaços extras. Dois bairros com grafia diferente (`FREGUESIA (ILHA)` e `OSVALDO CRUZ`) foram harmonizados com `difflib`.

## Estrutura

```
README.md
01_extracao_integracao.ipynb   extração, limpeza e junções (merge outer/left/inner, concat, join)
02_etl_sql.ipynb               carga no SQLite, 11 consultas SQL, VIEW final e conferência com Pandas
03_eda_visualizacao.ipynb      5 perguntas e hipóteses, análise univariada e bivariada, gráficos e Big Idea
sql/
  consultas.sql                as 11 consultas e a VIEW do notebook 02
dados/
  brutos/                      listings.csv.gz + zips do IBGE (o 01 baixa os zips se faltarem)
  tratados/                    anuncios.csv, bairro_populacao.csv, bairro_alfabetizacao.csv (gerados pelo 01)
  projeto.db                   banco SQLite (~8 MB, gerado pelo 02)
figuras/                       PNGs dos gráficos (gerados pelo 03)
```

## Como rodar

1. `python -m pip install pandas matplotlib jupyter ipykernel` (matplotlib 3.6 ou mais novo)
2. Abrir e rodar **`01_extracao_integracao.ipynb`** com **Kernel → Restart & Run All** (gera `dados/tratados/`).
3. Abrir e rodar **`02_etl_sql.ipynb`** com **Kernel → Restart & Run All** (cria `dados/projeto.db`, a VIEW e `sql/consultas.sql`).
4. Abrir e rodar **`03_eda_visualizacao.ipynb`** com **Kernel → Restart & Run All** (lê a VIEW e gera `figuras/`).
5. Para rodar só as consultas no terminal: `sqlite3 dados/projeto.db < sql/consultas.sql`

## Resultado das junções (notebook 01)

| Seção | Operação | Linhas |
|---|---|---|
| 4 | `merge` outer 1:1 (IBGE básico × alfabetização) | 162 bairros |
| 5 | `merge` left m:1 (anúncios × IBGE), `indicator=True` e `validate="m:1"` | 39.933 antes e depois, 0 sem par |
| 6 | `merge` inner m:1 (anúncios) e 1:1 (bairros) | 39.933 e 156 |
| 7 | `concat` axis=0 (empilhar por tipo de quarto) e axis=1 (colar IBGE) | 39.933 e 162 |
| 8 | `join` left e outer pelo índice | 156 e 162 |

- 156 bairros do Airbnb têm correspondência no IBGE. Os 6 bairros do IBGE sem anúncio (Costa Barros, Deodoro, Gericinó, Jacarezinho, Lapa e Vila Kennedy) não aparecem nem no arquivo bruto.
- Dois bairros tinham grafia diferente e foram harmonizados com `difflib`: `FREGUESIA (ILHA)` (IBGE: `FREGUESIA (ILHA DO GOVERNADOR)`) e `OSVALDO CRUZ` (Airbnb, com **v**) × `OSWALDO CRUZ` (IBGE, com **w**).

## Banco SQLite (notebook 02)

| Objeto | Linhas | Chave | Conteúdo |
|---|---|---|---|
| `bairro_populacao` | 162 | `bairro_key` (PK) | população e domicílios por bairro (IBGE básico) |
| `bairro_alfabetizacao` | 162 | `bairro_key` (PK e FK) | alfabetizadas, não alfabetizadas e taxa por bairro (IBGE) |
| `anuncios` | 39.933 | `id` (PK), `bairro_key` (FK) | 21 colunas dos anúncios do Inside Airbnb já limpos (preço, tipo, capacidade, anfitrião, ocupação e receita estimadas, coordenadas, notas) |
| `vw_anuncios_bairro` (VIEW) | 39.933 | `id` | os anúncios já unidos ao perfil do bairro, com preço por pessoa, faixa de preço e perfil do anfitrião; é a fonte do notebook 03 |

Consultas (`sql/consultas.sql`): Q1 bairros com mais anúncios · Q2 preço por tipo de quarto · **Q3 JOIN de 3 tabelas** · Q4 bairros sem anúncio (chaves sem par) · Q5 nulos · Q6 duplicidades e chaves sem par · Q7 base para a correlação · Q8 faixas de preço (`CASE` e subconsulta) · Q9 mediana por bairro (CTE e função de janela) · Q10 anúncios acima da média da cidade (subconsulta) · Q11 consistência dos valores. No final do notebook 02, o resultado da Q9 e o de uma agregação da VIEW são conferidos com Pandas.

Observação: os nomes das colunas do IBGE (`V0001` a `V0007`, `V00900` e `V00901`) foram interpretados por consistência dos valores e devem ser confirmados no dicionário de dados do IBGE.

## Análise exploratória (notebook 03)

Cinco perguntas com hipóteses e regra de decisão escritas **antes** dos resultados. Status provisório:

| # | Hipótese | Status | Evidência |
|---|---|---|---|
| H1 | Preço total sobe com a capacidade, mas o preço por pessoa cai | **Confirmada** | ρ = +0,40 e ρ = −0,38; de R$ 178 (1 pessoa) a R$ 697 (7+) no total e de R$ 178 a R$ 82 por pessoa |
| H2 | Superhost tem nota maior, com diferença de preço pequena | **Confirmada** | nota +0,14 ponto; preço mediano nas casas inteiras −7% |
| H3 | Anfitriões profissionais se concentram em Copacabana, Ipanema e Barra e cobram mais | **Refutada** | maiores que a cidade em Ipanema (54%) e Copacabana (49%), não na Barra (41%); mediana de preço igual (R$ 450) |
| H4 | Bairro mais caro não é o de maior receita estimada | **Inconclusiva** | 3 dos 5 bairros coincidem; São Conrado cobra R$ 748 e fatura R$ 7 mil por ano estimados, Copacabana R$ 503 e R$ 37 mil |
| H5 | Correlação alfabetização × preço enfraquece nas casas inteiras (reaproveitada do CP2) | **Refutada** | ρ subiu de +0,37 para +0,49 |

Gráficos em `figuras/` (6 gráficos e 1 mosaico do rascunho do painel), cada um com título que diz a conclusão, eixos com unidade e fonte. Público-alvo e Big Idea (primeira versão) estão no final do notebook 03.

## Status

- [x] CP1: fontes escolhidas e documentadas, limpeza, chave harmonizada, merge com `indicator=True` e `validate=`
- [x] CP2: notebook 01 concluído (inner, left, outer, concat, join)
- [x] CP2: notebook 02 com carga no SQLite (tipos, PK e FK definidos) e consultas comentadas
- [x] CP2: `sql/consultas.sql`, `dados/projeto.db` e `dados/tratados/`
- [x] CP3: notebook 02 concluído (11 consultas, VIEW final e conferência com Pandas)
- [x] CP3: notebook 03 com 5 perguntas e hipóteses, análise univariada e bivariada, 6 gráficos e rascunho do painel
- [x] CP3: gráficos exportados em `figuras/` e primeira versão de público-alvo e Big Idea
