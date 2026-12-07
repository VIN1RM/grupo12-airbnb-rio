-- Grupo 12 · Hospedagem no Rio de Janeiro (Inside Airbnb + IBGE)
-- Consultas do CP2 e CP3. Banco: dados/projeto.db (SQLite)
-- Tabelas: anuncios, bairro_populacao, bairro_alfabetizacao  |  VIEW: vw_anuncios_bairro
-- Para rodar:  sqlite3 dados/projeto.db < sql/consultas.sql

-- VIEW FINAL (usada pelo notebook 03)
DROP VIEW IF EXISTS vw_anuncios_bairro;

CREATE VIEW vw_anuncios_bairro AS
-- VIEW FINAL: 1 linha por anúncio, já unida ao perfil do bairro e com colunas derivadas.
-- É a única fonte de dados do notebook 03 (análise exploratória).
SELECT a.id,
       a.bairro,
       a.bairro_key,
       a.tipo_quarto,
       a.preco,
       a.capacidade,
       ROUND(a.preco * 1.0 / NULLIF(a.capacidade, 0), 2)  AS preco_por_pessoa,
       CASE WHEN a.preco < 200 THEN '1. até R$ 199'
            WHEN a.preco < 400 THEN '2. R$ 200 a 399'
            WHEN a.preco < 700 THEN '3. R$ 400 a 699'
            ELSE                    '4. R$ 700 ou mais' END AS faixa_preco,
       a.quartos,
       a.minimo_noites,
       a.num_avaliacoes,
       a.nota_media,
       a.nota_localizacao,
       a.nota_custo_beneficio,
       a.superhost,
       a.host_id,
       a.anuncios_do_anfitriao,
       CASE WHEN a.anuncios_do_anfitriao >= 3 THEN 'Profissional (3+ anúncios)'
            ELSE                                    'Pequeno (1 a 2 anúncios)' END AS perfil_anfitriao,
       a.disponibilidade_365,
       a.ocupacao_estimada_dias,
       a.receita_estimada,
       a.latitude,
       a.longitude,
       p.populacao,
       p.media_moradores,
       ROUND(al.taxa_alfabetizacao * 100, 2)              AS alfabetizacao_pct
FROM anuncios a
JOIN bairro_populacao     p  ON p.bairro_key  = a.bairro_key
JOIN bairro_alfabetizacao al ON al.bairro_key = a.bairro_key;

-- Q1. Os 10 bairros com mais anúncios e quanto custa, em média, a diária neles
SELECT bairro,
       COUNT(*)                AS anuncios,
       ROUND(AVG(preco), 2)    AS preco_medio,
       MIN(preco)              AS preco_min,
       MAX(preco)              AS preco_max
FROM anuncios
GROUP BY bairro
ORDER BY anuncios DESC
LIMIT 10;

-- Q2. Preço médio, quantidade e nota média por tipo de quarto (AVG ignora notas nulas)
SELECT tipo_quarto,
       COUNT(*)                   AS anuncios,
       ROUND(AVG(preco), 2)       AS preco_medio,
       ROUND(AVG(nota_media), 2)  AS nota_media
FROM anuncios
GROUP BY tipo_quarto
ORDER BY anuncios DESC;

-- Q3. JOIN DE 3 TABELAS: nos bairros com 100+ anúncios, como preço, densidade de anúncios e alfabetização se relacionam? (15 maiores preços)
SELECT a.bairro,
       COUNT(*)                                       AS anuncios,
       ROUND(AVG(a.preco), 2)                         AS preco_medio,
       p.populacao,
       ROUND(COUNT(*) * 1000.0 / p.populacao, 2)      AS anuncios_por_1000_hab,
       ROUND(al.taxa_alfabetizacao * 100, 2)          AS alfabetizacao_pct
FROM anuncios a
JOIN bairro_populacao     p  ON p.bairro_key  = a.bairro_key
JOIN bairro_alfabetizacao al ON al.bairro_key = a.bairro_key
GROUP BY a.bairro_key, a.bairro, p.populacao, al.taxa_alfabetizacao
HAVING COUNT(*) >= 100
ORDER BY preco_medio DESC
LIMIT 15;

-- Q4. QUALIDADE (chaves sem par): bairros do IBGE que não têm nenhum anúncio (LEFT JOIN + IS NULL)
SELECT p.bairro_key, p.populacao
FROM bairro_populacao p
LEFT JOIN anuncios a ON a.bairro_key = p.bairro_key
WHERE a.id IS NULL
ORDER BY p.populacao DESC;

-- Q5. QUALIDADE (nulos): quantos anúncios têm cada coluna vazia? (em SQLite, 'coluna IS NULL' vale 1 ou 0, então SUM conta os nulos)
SELECT COUNT(*)                              AS total_anuncios,
       SUM(nome IS NULL)                     AS nome_nulo,
       SUM(minimo_noites IS NULL)            AS minimo_noites_nulo,
       SUM(nota_media IS NULL)               AS nota_media_nula,
       ROUND(100.0 * SUM(nota_media IS NULL) / COUNT(*), 1) AS nota_media_nula_pct,
       SUM(quartos IS NULL)                  AS quartos_nulo,
       SUM(nota_localizacao IS NULL)         AS nota_localizacao_nula,
       SUM(nota_custo_beneficio IS NULL)     AS nota_custo_beneficio_nula
FROM anuncios;

-- Q6. QUALIDADE (duplicidades e chaves sem par): painel de verificações, o esperado é 0 em todas
SELECT 'ids duplicados em anuncios' AS verificacao,
       COUNT(*) - COUNT(DISTINCT id) AS ocorrencias
FROM anuncios
UNION ALL
SELECT 'bairros duplicados em bairro_populacao',
       COUNT(*) - COUNT(DISTINCT bairro_key)
FROM bairro_populacao
UNION ALL
SELECT 'anuncios sem bairro no IBGE',
       COUNT(*)
FROM anuncios a
LEFT JOIN bairro_populacao p ON p.bairro_key = a.bairro_key
WHERE p.bairro_key IS NULL
UNION ALL
SELECT 'bairros sem linha em bairro_alfabetizacao',
       COUNT(*)
FROM bairro_populacao p
LEFT JOIN bairro_alfabetizacao al ON al.bairro_key = p.bairro_key
WHERE al.bairro_key IS NULL;

-- Q7. Base para a pergunta-guia: por bairro com 30+ anúncios, preço médio × alfabetização × população (sem LIMIT, usada para calcular a correlação em pandas)
SELECT a.bairro,
       COUNT(*)                              AS anuncios,
       AVG(a.preco)                          AS preco_medio,
       p.populacao,
       p.media_moradores,
       ROUND(al.taxa_alfabetizacao * 100, 2) AS alfabetizacao_pct
FROM anuncios a
JOIN bairro_populacao     p  ON p.bairro_key  = a.bairro_key
JOIN bairro_alfabetizacao al ON al.bairro_key = a.bairro_key
GROUP BY a.bairro_key, a.bairro, p.populacao, p.media_moradores, al.taxa_alfabetizacao
HAVING COUNT(*) >= 30;

-- Q8. CASE + subconsulta escalar: distribuição dos anúncios por faixa de preço da diária
SELECT CASE WHEN preco < 200 THEN '1. até R$ 199'
            WHEN preco < 400 THEN '2. R$ 200 a 399'
            WHEN preco < 700 THEN '3. R$ 400 a 699'
            ELSE                  '4. R$ 700 ou mais' END   AS faixa_preco,
       COUNT(*)                                             AS anuncios,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM anuncios), 1) AS pct_do_total,
       ROUND(AVG(nota_media), 2)                            AS nota_media
FROM anuncios
GROUP BY faixa_preco
ORDER BY faixa_preco;

-- Q9. CTE + função de janela: preço MEDIANO por bairro (SQLite não tem MEDIAN), bairros com 100+ anúncios
WITH ordenado AS (
    SELECT bairro_key, bairro, preco,
           ROW_NUMBER() OVER (PARTITION BY bairro_key ORDER BY preco) AS posicao,
           COUNT(*)     OVER (PARTITION BY bairro_key)                AS n
    FROM anuncios
),
mediana AS (
    -- no meio da lista: 1 linha (n ímpar) ou 2 linhas (n par), e a média delas é a mediana
    SELECT bairro_key, bairro, n, AVG(preco) AS preco_mediano
    FROM ordenado
    WHERE posicao IN ((n + 1) / 2, (n + 2) / 2)
    GROUP BY bairro_key, bairro, n
)
SELECT bairro, n AS anuncios, ROUND(preco_mediano, 2) AS preco_mediano
FROM mediana
WHERE n >= 100
ORDER BY preco_mediano DESC
LIMIT 10;

-- Q10. Subconsulta: em quais bairros (100+ anúncios) mais anúncios custam acima da diária média da cidade?
SELECT bairro,
       COUNT(*)                                                    AS anuncios,
       SUM(preco > (SELECT AVG(preco) FROM anuncios))              AS acima_da_media_da_cidade,
       ROUND(100.0 * SUM(preco > (SELECT AVG(preco) FROM anuncios)) / COUNT(*), 1) AS pct_acima
FROM anuncios
GROUP BY bairro_key, bairro
HAVING COUNT(*) >= 100
ORDER BY pct_acima DESC
LIMIT 10;

-- Q11. QUALIDADE (consistência): valores impossíveis nas colunas novas (esperado 0 em todos)
SELECT 'ocupacao_estimada_dias fora de 0 a 365' AS verificacao,
       COUNT(*) AS ocorrencias
FROM anuncios WHERE ocupacao_estimada_dias NOT BETWEEN 0 AND 365
UNION ALL
SELECT 'receita_estimada negativa', COUNT(*)
FROM anuncios WHERE receita_estimada < 0
UNION ALL
SELECT 'coordenadas fora da região do Rio', COUNT(*)
FROM anuncios WHERE latitude NOT BETWEEN -23.1 AND -22.7 OR longitude NOT BETWEEN -43.8 AND -43.1
UNION ALL
SELECT 'capacidade menor que 1', COUNT(*)
FROM anuncios WHERE capacidade < 1
UNION ALL
SELECT 'notas fora de 0 a 5', COUNT(*)
FROM anuncios WHERE nota_media NOT BETWEEN 0 AND 5 OR nota_localizacao NOT BETWEEN 0 AND 5 OR nota_custo_beneficio NOT BETWEEN 0 AND 5;
