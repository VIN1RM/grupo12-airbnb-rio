# Grupo 12 · Hospedagem no Rio de Janeiro (Inside Airbnb + IBGE)

Disciplina: Data Science · Engenharia de Software · Campus Anápolis (UniEvangélica)
Entrega final (3ª VA): do dado bruto à recomendação, com pitch em vídeo

## Vídeo do pitch

**Link do vídeo:** [Assistir ao pitch no YouTube (não listado)](https://youtu.be/3qIEq3pWUDY)

Slides do pitch: [`docs/pitch_slides.pdf`](docs/pitch_slides.pdf) · Resumo executivo (1 página): [`docs/resumo_executivo.pdf`](docs/resumo_executivo.pdf)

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
03_eda_visualizacao.ipynb      5 hipóteses, análise exploratória, 9 gráficos de 7 tipos, antes e depois, painel final
sql/
  consultas.sql                as 11 consultas e a VIEW do notebook 02
dados/
  brutos/                      listings.csv.gz + zips do IBGE (o 01 baixa os zips se faltarem)
  tratados/                    anuncios.csv, bairro_populacao.csv, bairro_alfabetizacao.csv (gerados pelo 01)
  projeto.db                   banco SQLite (~8 MB, gerado pelo 02)
figuras/                       PNGs dos gráficos e do painel final (gerados pelo 03)
docs/
  dicionario_dados.md          dicionário de dados, modelo do banco e regras de limpeza
  diagrama_pipeline.png        diagrama do fluxo do pipeline
  resumo_executivo.pdf         resumo de uma página: Big Idea, gráficos, recomendações e limitações
  pitch_slides.pdf             slides do pitch
```

## Como rodar

1. `python -m pip install pandas numpy scipy matplotlib jupyter ipykernel` (Python 3.10+ e matplotlib 3.6 ou mais novo)
2. Abrir e rodar **`01_extracao_integracao.ipynb`** com **Kernel → Restart & Run All** (gera `dados/tratados/`).
3. Abrir e rodar **`02_etl_sql.ipynb`** com **Kernel → Restart & Run All** (cria `dados/projeto.db`, a VIEW e `sql/consultas.sql`).
4. Abrir e rodar **`03_eda_visualizacao.ipynb`** com **Kernel → Restart & Run All** (lê a VIEW e gera `figuras/`, inclusive o painel final).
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

Cinco perguntas com hipóteses e regra de decisão escritas **antes** dos resultados:

| # | Hipótese | Status | Evidência |
|---|---|---|---|
| H1 | Preço total sobe com a capacidade, mas o preço por pessoa cai | **Confirmada** | ρ = +0,40 e ρ = −0,38; de R$ 178 (1 pessoa) a R$ 697 (7+) no total e de R$ 178 a R$ 82 por pessoa |
| H2 | Superhost tem nota maior, com diferença de preço pequena | **Confirmada** | nota +0,14 ponto; preço mediano nas casas inteiras −7% |
| H3 | Anfitriões profissionais se concentram em Copacabana, Ipanema e Barra e cobram mais | **Refutada** | maiores que a cidade em Ipanema (54%) e Copacabana (49%), não na Barra (41%); mediana de preço igual (R$ 450) |
| H4 | Bairro mais caro não é o de maior receita estimada | **Inconclusiva** | 3 dos 5 bairros coincidem; São Conrado cobra R$ 748 e fatura R$ 7 mil por ano estimados, Copacabana R$ 503 e R$ 37 mil |
| H5 | Correlação alfabetização × preço enfraquece nas casas inteiras (reaproveitada do CP2) | **Refutada** | ρ subiu de +0,37 para +0,49 |

Além das hipóteses, o notebook 03 traz boxplot por tipo de quarto, mapa de dispersão das diárias, o exercício de **antes e depois** (`figuras/09_antes.png` e `09_depois.png`) e uma **verificação com controles** (regressão do log da diária por bairro, tipo de quarto e capacidade). Resultado: bairro, tipo e capacidade juntos explicam cerca de 40% da variação do preço; dobrar a capacidade eleva a diária em ~30%; superhost cobra 7% menos e profissional 5% menos com esses fatores fixos.

Gráficos em `figuras/`: 9 gráficos de 7 tipos (histograma, barras agrupadas, barras horizontais, dispersão com bolhas, boxplot, mapa de dispersão e gráfico de pontos com intervalo), mais o par antes e depois e o painel final `11_painel_final.png`. Todos com título que diz a conclusão, eixos com unidade e fonte.

## Big Idea e recomendações

**Big Idea:** no Rio, quem escolhe bem o bairro, o tipo e o tamanho do imóvel ganha mais do que quem tenta compensar com selo de superhost ou volume de anúncios, e diária alta em bairro de pouca ocupação rende menos que diária média em bairro cheio.

**Público-alvo:** anfitrião iniciante ou pequeno investidor que decide onde e como anunciar um imóvel no Airbnb no Rio.

1. Decida primeiro bairro, tipo e tamanho do imóvel: são os fatores que mais pesam no preço.
2. Para diária total maior, mire grupos (capacidade 5+); para preço por pessoa maior, casais e viajantes sozinhos.
3. Não pague por selo de superhost nem por escala esperando cobrar mais: em imóveis parecidos eles cobram 7% e 5% menos. O selo vale pela nota (4,89 contra 4,75).
4. Compare receita e ocupação estimadas do bairro, não só a diária (Leblon, Ipanema e Barra combinam as duas; São Conrado cobra caro e fatura pouco).
5. Use a alfabetização do bairro como pista, não regra: provavelmente mede renda.

## Limitações

- Receita e ocupação são **estimativas** do Inside Airbnb (24% dos anúncios com ocupação zero), não reservas reais.
- Captura única (22/09/2026): sem sazonalidade, e a diária anunciada não é a paga.
- Diárias acima de R$ 1.425 foram removidas pelo IQR: o mercado de luxo fica de fora.
- Correlação não é causa; o modelo é linear e omite qualidade do imóvel, fotos, vista e andar.
- A análise por bairro usa 47 a 60 bairros; o intervalo de 95% do ρ das casas inteiras vai de cerca de +0,24 a +0,68.
- Os códigos de alfabetização do IBGE (`V00900`, `V00901`) ainda precisam de confirmação no dicionário oficial (ver `docs/dicionario_dados.md`).

## Status da entrega

- [x] Notebooks 01, 02 e 03 concluídos e rodando do início ao fim
- [x] `sql/consultas.sql` (11 consultas e a VIEW) e `dados/projeto.db`
- [x] `docs/dicionario_dados.md` e `docs/diagrama_pipeline.png`
- [x] `docs/resumo_executivo.pdf` e `docs/pitch_slides.pdf`
- [x] README final com tema, integrantes, fontes com links e como rodar
- [x] Link do vídeo do pitch na seção "Vídeo do pitch"
