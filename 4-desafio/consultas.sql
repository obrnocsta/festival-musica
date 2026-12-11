-- 👣Passo 1 — Definir a pergunta de negócio, a métrica e a categoria da tabela nova --

-- Pergunta de negócio: Qual é o valor médio, a dispersão e o volume de ingressos vendidos por dia da semana do festival? --
-- Métrica: 'fato_ingresso.valor' --
-- Categoria da tabela nova: 'dim_dia_festival.dia_semana' --
-- Decisão que o resultado apoiaria: Direcionar as campanhas de marketing, considerando o valor dos ingressos, para melhorar as vendas dos dias da sema a com menor público --

-- 👣Passo 2 — Obter o banco --

-- Consulta 01 · Banco e tabelas --
USE db_festival_musica;

SHOW TABLES;

-- Consulta 02 · Colunas e tipos das tabelas --
DESCRIBE dim_atracao;
DESCRIBE dim_dia_festival;
DESCRIBE fato_ingresso;

-- FK dim_atracao = atracao_id --
-- FK dim_dia_festival = dia_festival_id --

-- 👣Passo 3 — Desenhar o DER --

-- Nos projetos SQL estou usando MariaDB com o HeidiSQL ao invés do MySQL com Workbench, minha máquina não suporta o uso desses programas com outros durante as aulas... e como o HeidiSQL não tem uma função nativa para gerar diagramas visuais eu utilizei a ferramenta online drawDB para montar o modelo. Exportei a criação do banco de dados e suas tabelas em arquivo .sql, subi no drawDB e usei a função dele para criar o diagrama. Isso mantém meu ambiente pra estudos mais leve --

-- 👣Passo 4 — Checar o banco antes de consultar --

-- Consulta 03 · Linhas por tabela --
SELECT 'dim_atracao' AS tabela, COUNT(*) AS linhas FROM dim_atracao
UNION ALL
SELECT 'dim_dia_festival', COUNT(*) FROM dim_dia_festival
UNION ALL
SELECT 'fato_ingresso', COUNT(*) FROM fato_ingresso;

-- Consulta 04 · Chave primária única --
SELECT COUNT(*) AS linhas, COUNT(DISTINCT atracao_id) AS ids_distintos
FROM dim_atracao;

SELECT COUNT(*) AS linhas, COUNT(DISTINCT dia_festival_id) AS ids_distintos
FROM dim_dia_festival;

SELECT COUNT(*) AS linhas, COUNT(DISTINCT venda_id) AS ids_distintos
FROM fato_ingresso;

-- Consulta 05 · Chave estrangeira --
SELECT
    SUM(CASE WHEN f.atracao_id IS NULL THEN 1 ELSE 0 END) AS fk_vazia,
    SUM(CASE WHEN f.atracao_id IS NOT NULL AND d.atracao_id IS NULL THEN 1 ELSE 0 END) AS fk_sem_cadastro
FROM fato_ingresso f
LEFT JOIN dim_atracao d ON f.atracao_id = d.atracao_id;

SELECT
    SUM(CASE WHEN f.dia_festival_id IS NULL THEN 1 ELSE 0 END) AS fk_vazia,
    SUM(CASE WHEN f.dia_festival_id IS NOT NULL AND d.dia_festival_id IS NULL THEN 1 ELSE 0 END) AS fk_sem_cadastro
FROM fato_ingresso f
LEFT JOIN dim_dia_festival d ON f.dia_festival_id = d.dia_festival_id;
 
SELECT
    SUM(CASE WHEN f.venda_id IS NULL THEN 1 ELSE 0 END) AS fk_vazia,
    SUM(CASE WHEN f.venda_id IS NOT NULL AND d.venda_id IS NULL THEN 1 ELSE 0 END) AS fk_sem_cadastro
FROM fato_ingresso f
LEFT JOIN fato_ingresso d ON f.venda_id = d.venda_id;

-- Consulta 06 · Valores ausentes --
-- coluna numérica 'valor' analisada --
SELECT COUNT(*) AS total,
       COUNT(valor) AS preenchidos,
       COUNT(*) - COUNT(valor) AS ausentes
FROM fato_ingresso;

-- coluna numérica 'data_hora_venda' analisada --
SELECT COUNT(*) AS total,
       COUNT(data_hora_venda) AS preenchidos,
       COUNT(*) - COUNT(data_hora_venda) AS ausentes
FROM fato_ingresso;

-- Leitura de conferência --
-- A tabela dim_dimensao possui 10.100 registros, a dim_dia_festival possui 144 registros e a fato_ingresso possui 55.000 registros. --
-- As chaves primárias são únicas em todas as tabelas e as chaves estrangeiras da tabela fato são iguais as chaves primárias das tabelas dimensões. --
-- A métrica usada, 'valor' da tabela fato, não possui valores ausêntes. --
-- Não há valor ausente na coluna 'data_hora_venda' e na métrica usada, coluna 'valor'. --

-- 👣Passo 5 — Confirmar a cardinalidade com SQL --

-- Consulta 07 · Quantos registros da fato por item da dimensão --
SELECT atracao_id, COUNT(*) AS registros
FROM fato_ingresso
GROUP BY atracao_id
ORDER BY registros DESC
LIMIT 10;

SELECT dia_festival_id, COUNT(*) AS registros
FROM fato_ingresso
GROUP BY dia_festival_id
ORDER BY registros DESC
LIMIT 10;

-- Consulta 08 · Linhas antes e depois do INNER JOIN --

SELECT
    (SELECT COUNT(*) FROM fato_ingresso) AS linhas_fato,
    (SELECT COUNT(*)
     FROM fato_ingresso f
     INNER JOIN dim_atracao d ON f.atracao_id = d.atracao_id) AS linhas_depois_do_join;

SELECT
    (SELECT COUNT(*) FROM fato_ingresso) AS linhas_fato,
    (SELECT COUNT(*)
     FROM fato_ingresso f
     INNER JOIN dim_dia_festival d ON f.dia_festival_id = d.dia_festival_id) AS linhas_depois_do_join;
     
-- Leitura da cardinalidade --
-- A quantidade de registros antes e depois do 'INNER JOIN' é a mesma e isso confirma a cardinalidade de 1:N considerando a ligação dos registros das tabelas dim_atracao, dim_dia_festival e fato_ingresso. --

-- 👣Passo 6 — Primeira consulta: INNER JOIN e agregação --

-- Consulta 09 · Métrica por categoria da tabela nova --
SELECT n.dia_semana AS dia_semana,                
       COUNT(*) AS registros,
       ROUND(AVG(f.valor), 2) AS media,         
       ROUND(STDDEV_SAMP(f.valor), 2) AS desvio_padrao
FROM fato_ingresso f
INNER JOIN dim_dia_festival n ON f.dia_festival_id = n.dia_festival_id
GROUP BY n.dia_semana
ORDER BY media DESC;

-- 👣Passo 7 — Salvar as consultas e escrever o primeiro insight --

-- Insight da primeira consulta
-- O dia da semana com maior média é 'quarta' com 475,49 contra o dia da semana com a menor média que é 'sabado' com 465,13. A diferença de 10,36 significa que existe uma variação na média de preço dos ingressos vendidos entre os dias da semana, considerando que os dias úteis puxam o valor médio para cima --
-- Com 6.937 registros, o desvio padrão de 'quarta' é de 465,63 mesmo sendo o segundo menor em volume de vendas entre os dias da semana. Essa variação mostra que os preços dos ingressos vendidos nesse dia são bastante dispersos --
-- Decisão: A organização do festival de música pode manter a variedade de categorias de ingressos nas próximas edições, considerando que a ´média de preço se mantém estável entre os dias da semana mesmo com alta dispersão, focando campanhas de vendas nos dias com menos registros 'sexta' e 'quarta' --

-- 👣Passo 8 — Ampliar as consultas: LEFT JOIN, RIGHT JOIN, múltiplos JOINs e subqueries --

-- Consulta 10 · Itens da dimensão sem nenhum registro (LEFT JOIN) --
SELECT d.dia_festival_id, COUNT(f.dia_festival_id) AS registros
FROM dim_dia_festival d
LEFT JOIN fato_ingresso f ON f.dia_festival_id = d.dia_festival_id
GROUP BY d.dia_festival_id
HAVING COUNT(f.dia_festival_id) = 0;

-- Consulta 11 · A mesma pergunta com RIGHT JOIN --
SELECT d.dia_festival_id, COUNT(f.dia_festival_id) AS registros
FROM fato_ingresso f
RIGHT JOIN dim_dia_festival d ON f.dia_festival_id = d.dia_festival_id
GROUP BY d.dia_festival_id
HAVING COUNT(f.dia_festival_id) = 0;

-- Consulta 12 · Múltiplos JOINs e HAVING --
SELECT d.genero_musical AS genero_musical,
       n.dia_semana AS dia_semana,
       COUNT(*) AS registros,
       ROUND(AVG(f.valor), 2) AS media,
       ROUND(STDDEV_SAMP(f.valor), 2) AS desvio_padrao
FROM fato_ingresso f
INNER JOIN dim_atracao d ON f.atracao_id = d.atracao_id
INNER JOIN dim_dia_festival n ON f.dia_festival_id = n.dia_festival_id
GROUP BY d.genero_musical, n.dia_semana
HAVING COUNT(*) >= 10                  
ORDER BY media DESC;

-- Consulta 13 · Média e mediana por grupo --
-- Leitura ao lado da Consulta 09 grupo 'dia_semana' --
SELECT dia_semana,
       COUNT(*) AS registros,
       ROUND(AVG(x), 2) AS media,
       ROUND(AVG(CASE WHEN rn IN (FLOOR((qtd + 1) / 2), CEIL((qtd + 1) / 2)) THEN x END), 2) AS mediana
FROM (
    SELECT n.dia_semana AS dia_semana,
           f.valor AS x,
           ROW_NUMBER() OVER (PARTITION BY n.dia_semana ORDER BY f.valor) AS rn,
           COUNT(*) OVER (PARTITION BY n.dia_semana) AS qtd
    FROM fato_ingresso f
    INNER JOIN dim_dia_festival n ON f.dia_festival_id = n.dia_festival_id
    WHERE f.valor IS NOT NULL
) AS t
GROUP BY dia_semana
ORDER BY media DESC;

-- Consulta 14 · Subquery no WHERE --
SELECT f.dia_festival_id, f.valor
FROM fato_ingresso f
WHERE f.valor > (SELECT AVG(valor) FROM fato_ingresso)
ORDER BY f.valor DESC
LIMIT 10;

-- Consulta 15 · Subquery no FROM --
SELECT g.dia_semana, g.registros, g.media
FROM (
    SELECT n.dia_semana AS dia_semana,
           COUNT(*) AS registros,
           ROUND(AVG(f.valor), 2) AS media
    FROM fato_ingresso f
    INNER JOIN dim_dia_festival n ON f.dia_festival_id = n.dia_festival_id
    GROUP BY n.dia_semana
) AS g
WHERE g.media > (SELECT AVG(valor) FROM fato_ingresso)
ORDER BY g.media DESC;

-- Leitura das consultas ampliadas --
-- Não existe itens sem registros tanto na tabela 'dim_dia_festival' quanto na tabela 'fato_ingresso', isso diz que foram vendidos ingressos em todos os dias registrados em 'dim_dia_festival' --
-- O grupo com a maior média é 'quarta' com 475,49 e a mediana confirma isso, pois ela possui a maior mediana entre os outros dias com 293,86 --
-- O grupo com o maior desvio padrão é 'reggae' na 'quarta' 536,81 e ele possui 166 registros --
-- Os grupos com menos registros na tabela 'fato_ingresso' são os que apresentam as maiores médias de preço, pois poucas vendas de ingressos caros puxam a média para cima quando o volume total de vendas é menor --

-- 👣Passo 9 — Criar as consultas de análise --

-- Consulta 16 · Consulta de análise --
SELECT f.venda_id,
       f.data_hora_venda,
       f.valor,
       f.tipo_ingresso,
       d.genero_musical,
       n.dia_semana
FROM fato_ingresso f
LEFT JOIN dim_atracao d ON f.atracao_id = d.atracao_id
LEFT JOIN dim_dia_festival n ON f.dia_festival_id = n.dia_festival_id
LIMIT 100;

-- Consulta 17 · Conferir a Consulta 16 --
-- 17a) A consulta de análise tem as mesmas linhas da fato?
SELECT (SELECT COUNT(*) FROM fato_ingresso) AS linhas_fato,
       (SELECT COUNT(*)
        FROM fato_ingresso f
        LEFT JOIN dim_atracao d ON f.atracao_id = d.atracao_id
        LEFT JOIN dim_dia_festival n ON f.dia_festival_id = n.dia_festival_id) AS linhas_analise;

-- 17b) A consulta de análise, agregada, devolve o mesmo que a Consulta 09?
SELECT a.dia_semana AS grupo,
       COUNT(*) AS registros,
       ROUND(AVG(a.valor), 2) AS media
FROM (
    -- cole aqui a Consulta 16, sem o ponto e vírgula final
	SELECT f.venda_id,
		f.data_hora_venda,
      f.valor,
      f.tipo_ingresso,
      d.genero_musical,
      n.dia_semana
	FROM fato_ingresso f
	LEFT JOIN dim_atracao d ON f.atracao_id = d.atracao_id
	LEFT JOIN dim_dia_festival n ON f.dia_festival_id = n.dia_festival_id
) AS a
GROUP BY a.dia_semana
ORDER BY media DESC;

-- Consulta 18 · Evolução por mês (opcional) --
-- A pergunta não envolve tempo, mas realizo a consulta por curiosidade --
SELECT DATE_FORMAT(data_hora_venda, '%Y-%m') AS mes,
       COUNT(*) AS registros,
       ROUND(AVG(valor), 2) AS media
FROM fato_ingresso
GROUP BY DATE_FORMAT(data_hora_venda, '%Y-%m')
ORDER BY mes;

-- 👣Passo 10 — Reconciliar um número com o Notebook do Desafio 02 --

-- 19a) Contagem, média e desvio padrão amostral
SELECT COUNT(valor) AS preenchidos,
       ROUND(AVG(valor), 2) AS media,
       ROUND(STDDEV_SAMP(valor), 2) AS desvio_padrao
FROM fato_ingresso;

-- 19b) Mediana
SELECT ROUND(AVG(x), 2) AS mediana
FROM (
    SELECT valor AS x,
           ROW_NUMBER() OVER (ORDER BY valor) AS rn,
           COUNT(*) OVER () AS qtd
    FROM fato_ingresso
    WHERE valor IS NOT NULL
) AS t
WHERE rn IN (FLOOR((qtd + 1) / 2), CEIL((qtd + 1) / 2));

-- Reconciliação com o Notebook do Desafio 02 --
-- Medida comparada foi a 'média' e a 'mediana' --
-- Notebook do desafio 02 com os valores 469.54 e 290.00 --
-- SQL na consulta 19 com os valores 469,54 e 290,01 --
-- O valor da 'média' conferem, mas o valor da 'mediana' não - isso pode ter sido por conta de algum registro diferente entre as bases usadas para o Notebok e SQL (os registros usados nas consultas SQL foram inseridos na criação da base de dados contra a adição da base de dados via arquivo nas consultas do Notebook)--