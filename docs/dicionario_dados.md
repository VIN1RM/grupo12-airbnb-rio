# Dicionário de dados

Projeto **Hospedagem no Rio de Janeiro (Inside Airbnb + IBGE)**, Grupo 12. Este documento descreve as fontes, as tabelas do banco `dados/projeto.db` (SQLite), a VIEW final e as regras de limpeza.

## 1. Fontes e arquivos brutos

| Fonte | Publicador | Arquivo em `dados/brutos/` | Formato | Coleta | O que traz |
|---|---|---|---|---|---|
| Inside Airbnb, Rio de Janeiro | Inside Airbnb | `listings.csv.gz` | CSV (gzip), 48.247 linhas e 90 colunas | captura de 22/09/2026 | 1 linha por anúncio |
| Censo 2022, Agregados por Bairro, básico | IBGE | `Agregados_por_bairros_basico_BR_20260520.zip` | CSV (zip) | arquivo de 20/05/2026; baixado em 02/12/2026 | população e domicílios por bairro (Brasil: 17.576 bairros; Rio: 162) |
| Censo 2022, Agregados por Bairro, alfabetização | IBGE | `Agregados_por_bairros_alfabetizacao_BR.zip` | CSV (zip) | arquivo de 12/11/2024; baixado em 02/12/2026 | alfabetização por bairro (Rio: 162) |

Links: https://insideairbnb.com/get-the-data/ e https://ftp.ibge.gov.br/Censos/Censo_Demografico_2022/Agregados_por_Setores_Censitarios/Agregados_por_Bairro_csv/

## 2. Diagrama do pipeline

![Diagrama do pipeline](diagrama_pipeline.png)

```mermaid
flowchart LR
  A[Inside Airbnb<br/>listings.csv.gz] --> N1
  B[IBGE básico<br/>zip/CSV] --> N1
  C[IBGE alfabetização<br/>zip/CSV] --> N1
  N1[01_extracao_integracao<br/>limpeza, chave bairro_key, merges] --> T[dados/tratados/*.csv]
  T --> N2[02_etl_sql<br/>SQLite, 11 consultas, VIEW]
  N2 --> DB[(dados/projeto.db)]
  N2 --> SQL[sql/consultas.sql]
  DB --> N3[03_eda_visualizacao<br/>hipóteses, gráficos, painel]
  N3 --> F[figuras/*.png]
  N3 --> D[docs/: resumo, slides, vídeo]
```

## 3. Modelo do banco

```
bairro_populacao (bairro_key PK) ──┬── 1:1 ── bairro_alfabetizacao (bairro_key PK/FK)
                                   └── 1:N ── anuncios (id PK, bairro_key FK)
```

- `bairro_populacao`: 162 linhas (um por bairro do Rio).
- `bairro_alfabetizacao`: 162 linhas.
- `anuncios`: 39.933 linhas.
- `vw_anuncios_bairro` (VIEW): 39.933 linhas × 26 colunas; é a única fonte do notebook 03.

## 4. Tabela `anuncios`

Fonte: Inside Airbnb. Nulos e faixa de valores conferidos no banco.

| Coluna | Tipo | Coluna original | Descrição | Unidade | Nulos | Faixa observada |
|---|---|---|---|---|---|---|
| `id` | INTEGER (PK) | `id` | Identificador do anúncio no Airbnb. | — | 0 | — |
| `nome` | TEXT | `name` | Título do anúncio. | texto | 0 | — |
| `bairro` | TEXT | `neighbourhood_cleansed` | Nome do bairro como vem no Inside Airbnb (usado nos gráficos). | texto | 0 | — |
| `bairro_key` | TEXT (FK) | `derivada de neighbourhood_cleansed` | Chave de junção: bairro sem acento, em maiúsculas, sem espaços extras; 2 grafias corrigidas com difflib (FREGUESIA (ILHA) e OSVALDO CRUZ). Aponta para bairro_populacao. | texto | 0 | — |
| `tipo_quarto` | TEXT | `room_type` | Tipo de acomodação: Entire home/apt, Private room, Shared room ou Hotel room. | categoria | 0 | — |
| `preco` | REAL | `price` | Diária anunciada. No arquivo bruto vem como texto com $ e vírgula; foi convertida para número. Registros sem preço e acima do limite do IQR (R$ 1.425) foram removidos. | R$ por noite | 0 | 18.97 a 1425 |
| `minimo_noites` | INTEGER | `minimum_nights` | Mínimo de noites por reserva. | noites | 266 | 1 a 365 |
| `num_avaliacoes` | INTEGER | `number_of_reviews` | Número total de avaliações recebidas. | avaliações | 0 | 0 a 814 |
| `nota_media` | REAL | `review_scores_rating` | Nota média geral. Nula quando o anúncio não tem avaliação (mantida nula, sem imputação). | 0 a 5 | 6.278 | 1 a 5 |
| `capacidade` | INTEGER | `accommodates` | Número máximo de hóspedes. | pessoas | 0 | 1 a 16 |
| `host_id` | INTEGER | `host_id` | Identificador do anfitrião. | — | 0 | — |
| `superhost` | INTEGER | `host_is_superhost` | 1 se o anfitrião é Superhost, 0 se não (no bruto: 't' e 'f'). | 0 ou 1 | 0 | 0 a 1 |
| `anuncios_do_anfitriao` | INTEGER | `calculated_host_listings_count` | Quantos anúncios o anfitrião tem. Com 3 ou mais, o anfitrião é classificado como profissional. | anúncios | 0 | 1 a 171 |
| `quartos` | INTEGER | `bedrooms` | Número de quartos. | quartos | 19 | 0 a 32 |
| `disponibilidade_365` | INTEGER | `availability_365` | Dias disponíveis para reserva nos próximos 365 dias. | dias | 0 | 0 a 365 |
| `ocupacao_estimada_dias` | INTEGER | `estimated_occupancy_l365d` | Dias ocupados nos últimos 365 dias, ESTIMADOS por modelo do Inside Airbnb (não são reservas reais). | dias (0 a 255) | 0 | 0 a 255 |
| `receita_estimada` | REAL | `estimated_revenue_l365d` | Receita dos últimos 365 dias, ESTIMADA por modelo do Inside Airbnb (diária × ocupação estimada). | R$ por ano | 0 | 0 a 362355 |
| `latitude` | REAL | `latitude` | Latitude do anúncio (coordenada aproximada fornecida pelo Airbnb). | graus | 0 | -23.0726 a -22.7505 |
| `longitude` | REAL | `longitude` | Longitude do anúncio (coordenada aproximada fornecida pelo Airbnb). | graus | 0 | -43.7104 a -43.1038 |
| `nota_localizacao` | REAL | `review_scores_location` | Nota média de localização. | 0 a 5 | 6.279 | 1 a 5 |
| `nota_custo_beneficio` | REAL | `review_scores_value` | Nota média de custo-benefício. | 0 a 5 | 6.280 | 1 a 5 |

## 5. Tabela `bairro_populacao`

Fonte: IBGE, Censo 2022, Agregados por Bairro (básico), município do Rio de Janeiro (código 3304557).

| Coluna | Tipo | Coluna original | Descrição | Unidade | Situação da interpretação |
|---|---|---|---|---|---|
| `bairro_key` | TEXT (PK) | `NM_BAIRRO` | Nome do bairro normalizado (mesma regra de anuncios.bairro_key). | texto | — |
| `populacao` | INTEGER | `V0001` | Total de pessoas residentes no bairro (Censo 2022). | pessoas | interpretada pelos valores; confirmar |
| `domicilios_total` | INTEGER | `V0002` | Total de domicílios. | domicílios | interpretada pelos valores; confirmar |
| `domicilios_particulares` | INTEGER | `V0003` | Total de domicílios particulares. | domicílios | interpretada (V0003 + V0004 = V0002); confirmar |
| `domicilios_coletivos` | INTEGER | `V0004` | Total de domicílios coletivos. | domicílios | interpretada (V0003 + V0004 = V0002); confirmar |
| `media_moradores` | REAL | `V0005` | Média de moradores em domicílios particulares ocupados. | pessoas por domicílio | descrição conferida em nota do IBGE |
| `domicilios_ocupados` | INTEGER | `V0007` | Total de domicílios particulares ocupados. | domicílios | interpretada (V0001 / V0007 ≈ V0005); confirmar |

## 6. Tabela `bairro_alfabetizacao`

Fonte: IBGE, Censo 2022, Agregados por Bairro (alfabetização).

| Coluna | Tipo | Coluna original | Descrição | Unidade | Situação da interpretação |
|---|---|---|---|---|---|
| `bairro_key` | TEXT (PK, FK) | `NM_BAIRRO` | Nome do bairro normalizado; aponta para bairro_populacao. | texto | — |
| `alfabetizadas` | INTEGER | `V00900` | Pessoas alfabetizadas no bairro. | pessoas | interpretada pelos valores; confirmar |
| `nao_alfabetizadas` | INTEGER | `V00901` | Pessoas não alfabetizadas no bairro. | pessoas | interpretada pelos valores; confirmar |
| `taxa_alfabetizacao` | REAL | `derivada` | alfabetizadas ÷ (alfabetizadas + não alfabetizadas). Entre 0 e 1 (CHECK no banco). | proporção | calculada no notebook 01 |

> **Atenção:** os arquivos do IBGE trazem só os códigos (`V0001`, `V00900` etc.). O significado de cada um foi **inferido pela consistência dos valores** (por exemplo, V0003 + V0004 = V0002, e taxa de 97,8% no município), e só a V0005 teve a descrição conferida em material do IBGE (média de moradores em domicílios particulares ocupados). A confirmação final depende do dicionário de dados oficial do IBGE (arquivo xlsx que acompanha a divulgação dos Agregados por Setores Censitários). Isso afeta só a descrição das colunas, não os cálculos.

## 7. VIEW `vw_anuncios_bairro`

Uma linha por anúncio, já unida ao perfil do bairro. As consultas e a VIEW estão em `sql/consultas.sql`.

| Coluna(s) | Descrição |
|---|---|
| `id`, `bairro`, `bairro_key`, `tipo_quarto`, `preco`, `capacidade`, `quartos`, `minimo_noites`, `num_avaliacoes`, `nota_media`, `nota_localizacao`, `nota_custo_beneficio`, `superhost`, `host_id`, `anuncios_do_anfitriao`, `disponibilidade_365`, `ocupacao_estimada_dias`, `receita_estimada`, `latitude`, `longitude` | Copiadas de anuncios, com o mesmo significado. |
| `preco_por_pessoa` | preco ÷ capacidade (R$ por pessoa por noite). Nula se capacidade for 0. |
| `faixa_preco` | Faixa da diária: '1. até R$ 199', '2. R$ 200 a 399', '3. R$ 400 a 699' ou '4. R$ 700 ou mais'. |
| `perfil_anfitriao` | 'Profissional (3+ anúncios)' se anuncios_do_anfitriao ≥ 3; senão 'Pequeno (1 a 2 anúncios)'. |
| `populacao`, `media_moradores` | Do bairro do anúncio (bairro_populacao). |
| `alfabetizacao_pct` | taxa_alfabetizacao × 100 (alfabetização do bairro, em %). |

## 8. Regras de limpeza e decisões

1. **Preço:** texto com `$` e vírgula virou número. 4.100 anúncios sem preço foram removidos.
2. **Outliers:** diárias fora do intervalo do IQR (limite superior de R$ 1.425,00) foram removidas, 4.214 anúncios. Resultado: 48.247 → 39.933 anúncios.
3. **Duplicidades:** 0 ids duplicados; 0 bairros duplicados no IBGE.
4. **Chave de junção:** `bairro_key` = nome sem acento, em maiúsculas e sem espaços extras. Duas grafias foram harmonizadas com `difflib` (FREGUESIA (ILHA) e OSVALDO CRUZ, 20 anúncios).
5. **Merge anúncios × IBGE:** `left`, `validate='m:1'`, `indicator=True`: 39.933 linhas antes e depois, 0 sem correspondência.
6. **Bairros sem anúncio:** 6 bairros do IBGE (Costa Barros, Deodoro, Gericinó, Jacarezinho, Lapa e Vila Kennedy) não aparecem nem no arquivo bruto do Airbnb.
7. **Nulos:** notas e `minimo_noites` e `quartos` ficam nulos (nota nula = anúncio sem avaliação); não há imputação. O `AVG` do SQL e o `mean` do Pandas ignoram nulos.
8. **Superhost:** `'t'`/`'f'` viraram 1/0.
9. **Ocupação e receita:** são **estimativas** do Inside Airbnb; 24% dos anúncios têm ocupação estimada igual a zero.

## 9. Arquivos tratados (`dados/tratados/`)

| Arquivo | Linhas | Vira a tabela |
|---|---|---|
| `anuncios.csv` | 39.933 | `anuncios` |
| `bairro_populacao.csv` | 162 | `bairro_populacao` |
| `bairro_alfabetizacao.csv` | 162 | `bairro_alfabetizacao` |
