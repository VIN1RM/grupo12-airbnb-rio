-- Grupo 12 · Hospedagem no Rio de Janeiro (Inside Airbnb + IBGE)
-- Consultas do CP2. Banco: dados/projeto.db (SQLite)
-- Tabelas: anuncios, bairro_populacao, bairro_alfabetizacao
-- Para rodar:  sqlite3 dados/projeto.db < sql/consultas.sql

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
       ROUND(100.0 * SUM(nota_media IS NULL) / COUNT(*), 1) AS nota_media_nula_pct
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
