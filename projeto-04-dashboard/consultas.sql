-- ==================================================
-- DESAFIO 04 | POSTO DE SAÚDE
-- CONFERÊNCIA DO BANCO E ANÁLISE POR PROFISSIONAL
-- ==================================================

USE db_posto_saude;

-- ==========================================================================
-- PERGUNTA DE NEGÓCIO
-- ==========================================================================
-- Quais especialidades profissionais apresentam diferenças no tempo médio
-- de espera dos pacientes e como essas informações podem apoiar a
-- distribuição dos profissionais e a melhoria do atendimento no posto
-- de saúde?
-- ==========================================================================

-- --------------------------------------------------
-- CONSULTA 01 | BANCO E TABELAS
-- --------------------------------------------------

SHOW TABLES;

-- --------------------------------------------------
-- CONSULTA 02 | ESTRUTURA DAS TABELAS
-- --------------------------------------------------

DESCRIBE fato_atendimento;
DESCRIBE dim_paciente;
DESCRIBE dim_profissional;


-- --------------------------------------------------
-- CONSULTA 03 | QUANTIDADE DE REGISTROS POR TABELA
-- --------------------------------------------------

SELECT 'dim_paciente' AS tabela, COUNT(*) AS linhas FROM dim_paciente
UNION ALL
SELECT 'dim_profissional', COUNT(*) FROM dim_profissional
UNION ALL
SELECT 'fato_atendimento', COUNT(*) FROM fato_atendimento;


-- --------------------------------------------------
-- CONSULTA 04 | UNICIDADE DAS CHAVES PRIMÁRIAS
-- --------------------------------------------------

SELECT COUNT(*) AS linhas, COUNT(DISTINCT paciente_id) AS ids_distintos
FROM dim_paciente;

SELECT COUNT(*) AS linhas, COUNT(DISTINCT profissional_id) AS ids_distintos
FROM dim_profissional;

SELECT COUNT(*) AS linhas, COUNT(DISTINCT atendimento_id) AS ids_distintos
FROM fato_atendimento;


-- --------------------------------------------------
-- CONSULTA 05 | INTEGRIDADE DAS CHAVES ESTRANGEIRAS
-- --------------------------------------------------

-- Verificação da chave estrangeira de pacientes
SELECT
    SUM(CASE WHEN f.paciente_id IS NULL THEN 1 ELSE 0 END) AS fk_vazia,
    SUM(CASE WHEN f.paciente_id IS NOT NULL AND d.paciente_id IS NULL THEN 1 ELSE 0 END) AS fk_sem_cadastro
FROM fato_atendimento f
LEFT JOIN dim_paciente d ON f.paciente_id = d.paciente_id;


-- Verificação da chave estrangeira de profissionais
SELECT
    SUM(CASE WHEN f.profissional_id IS NULL THEN 1 ELSE 0 END) AS fk_vazia,
    SUM(CASE WHEN f.profissional_id IS NOT NULL AND d.profissional_id IS NULL THEN 1 ELSE 0 END) AS fk_sem_cadastro
FROM fato_atendimento f
LEFT JOIN dim_profissional d ON f.profissional_id = d.profissional_id;


-- --------------------------------------------------
-- CONSULTA 06 | VERIFICAÇÃO DE VALORES AUSENTES
-- --------------------------------------------------

-- Verificação da métrica tempo_espera_min
SELECT COUNT(*) AS total,
       COUNT(tempo_espera_min) AS preenchidos,
       COUNT(*) - COUNT(tempo_espera_min) AS ausentes
FROM fato_atendimento;


-- Verificação da coluna data_hora_chegada
SELECT COUNT(*) AS total,
       COUNT(data_hora_chegada) AS preenchidos,
       COUNT(*) - COUNT(data_hora_chegada) AS ausentes
FROM fato_atendimento; 

-- --------------------------------------------------
-- LEITURA DA CONFERÊNCIA
-- --------------------------------------------------

-- Quantidade de linhas e unicidade das chaves primárias:
-- A tabela dim_paciente possui 10.500 registros e 10.500 IDs
-- distintos. A dim_profissional possui 72 registros e 72 IDs
-- distintos. Já a fato_atendimento possui 42.000 registros
-- e 42.000 IDs distintos. Portanto, não foram identificadas
-- duplicidades nas chaves primárias.

-- Integridade das chaves estrangeiras:
-- Não foram identificadas chaves estrangeiras vazias ou sem
-- correspondência nas dimensões. Tanto as referências aos
-- pacientes quanto aos profissionais apresentam integridade
-- referencial.

-- Valores ausentes na métrica e impacto na análise:
-- A coluna tempo_espera_min possui 42.000 valores preenchidos
-- e nenhum valor ausente. Portanto, todos os registros possuem
-- informação disponível para os cálculos da métrica.

-- Valores ausentes em outras colunas:
-- A coluna data_hora_chegada possui 42.000 valores
-- preenchidos e nenhum valor ausente, permitindo realizar
-- análises temporais sem perda de registros por ausência
-- dessa informação.


-- --------------------------------------------------
-- CONSULTA 07 | FREQUÊNCIA DE REGISTROS POR DIMENSÃO
-- --------------------------------------------------

-- Frequência de atendimentos por profissional
SELECT profissional_id, COUNT(*) AS registros
FROM fato_atendimento
GROUP BY profissional_id
ORDER BY registros DESC
LIMIT 5; 

-- Frequência de atendimentos por paciente
SELECT paciente_id, COUNT(*) AS registros
FROM fato_atendimento
GROUP BY paciente_id
ORDER BY registros DESC
LIMIT 5;


-- --------------------------------------------------
-- CONSULTA 08 | CONFERÊNCIA DA CARDINALIDADE
-- --------------------------------------------------

-- Relacionamento entre fato e dimensão de profissionais
SELECT
    (SELECT COUNT(*) FROM fato_atendimento) AS linhas_fato,
    (SELECT COUNT(*)
     FROM fato_atendimento f
     INNER JOIN dim_profissional d ON f.profissional_id = d.profissional_id) AS linhas_depois_do_join;

-- Relacionamento entre fato e dimensão de pacientes
SELECT
    (SELECT COUNT(*) FROM fato_atendimento) AS linhas_fato,
    (SELECT COUNT(*)
     FROM fato_atendimento f
     INNER JOIN dim_paciente d ON f.paciente_id = d.paciente_id) AS linhas_depois_do_join;
     

-- --------------------------------------------------
-- LEITURA DA CARDINALIDADE
-- --------------------------------------------------

-- Relacionamento com profissionais:
-- O INNER JOIN entre fato_atendimento e dim_profissional
-- manteve as 42.000 linhas da tabela fato, sem perda ou
-- multiplicação de registros.

-- Relacionamento com pacientes:
-- O INNER JOIN entre fato_atendimento e dim_paciente
-- também manteve as 42.000 linhas da tabela fato, sem
-- perda ou multiplicação de registros.

-- Correspondência com o DER:
-- Os resultados confirmam os relacionamentos 1:N previstos
-- no modelo estrela, em que cada profissional e paciente
-- pode estar associado a vários atendimentos, enquanto
-- cada atendimento referencia um único paciente e profissional.


-- ----------------------------------------------------
-- CONSULTA 09 | MÉTRICA POR ESPECIALIDADE PROFISSIONAL
-- ----------------------------------------------------

SELECT n.especialidade AS grupo,                
       COUNT(*) AS registros,
       ROUND(AVG(f.tempo_espera_min), 2) AS media,         
       ROUND(STDDEV_SAMP(f.tempo_espera_min), 2) AS desvio_padrao
FROM fato_atendimento f
INNER JOIN dim_profissional n ON f.profissional_id = n.profissional_id    
GROUP BY n.especialidade
ORDER BY media DESC;

-- --------------------------------------------------
-- INSIGHT DA PRIMEIRA CONSULTA
-- --------------------------------------------------

-- Grupo com a maior média:
--  A especialidade de atenção básica apresenta a maior
-- média de espera, com 63,92 minutos.

-- Comparação entre grupos:
-- As médias de espera são próximas entre as três
-- especialidades. Atenção básica apresenta 63,92 minutos,
-- saúde da família 63,51 minutos e urgência e emergência
-- 62,84 minutos. A diferença entre a maior e a menor
-- média é de apenas 1,08 minuto.

-- Interpretação do desvio-padrão:
-- Os desvios-padrão também são próximos, variando entre
-- 51,17 e 52,40 minutos. Isso indica uma dispersão elevada
-- dos tempos de espera em relação às médias nas três
-- especialidades.

-- Decisão apoiada:
-- Os resultados indicam que o tempo médio de espera é
-- semelhante entre as especialidades. Recomenda-se investigar
-- outros fatores que possam influenciar a espera, como o
-- nível de triagem e o volume de atendimentos, antes de
-- propor mudanças na distribuição dos profissionais.


-- --------------------------------------------------
-- CONSULTA 10 | PROFISSIONAIS SEM ATENDIMENTOS
-- --------------------------------------------------

SELECT
    d.profissional_id,
    d.nome_exibicao,
    d.especialidade,
    COUNT(f.atendimento_id) AS registros
FROM dim_profissional d
LEFT JOIN fato_atendimento f
    ON d.profissional_id = f.profissional_id
GROUP BY
    d.profissional_id,
    d.nome_exibicao,
    d.especialidade
HAVING COUNT(f.atendimento_id) = 0;


-- ---------------------------------------------------------
-- CONSULTA 11 | PROFISSIONAIS SEM ATENDIMENTOS (RIGHT JOIN)
-- ---------------------------------------------------------

SELECT
    d.profissional_id,
    d.nome_exibicao,
    d.especialidade,
    COUNT(f.atendimento_id) AS registros
FROM fato_atendimento f
RIGHT JOIN dim_profissional d
    ON f.profissional_id = d.profissional_id
GROUP BY
    d.profissional_id,
    d.nome_exibicao,
    d.especialidade
HAVING COUNT(f.atendimento_id) = 0;


-- --------------------------------------------------
-- CONSULTA 12 | ATENDIMENTOS POR SEXO E ESPECIALIDADE
-- --------------------------------------------------

SELECT
    p.sexo,
    n.especialidade,
    COUNT(*) AS registros,
    ROUND(AVG(f.tempo_espera_min), 2) AS media_espera,
    ROUND(STDDEV_SAMP(f.tempo_espera_min), 2) AS desvio_padrao
FROM fato_atendimento f
INNER JOIN dim_paciente p ON f.paciente_id = p.paciente_id
INNER JOIN dim_profissional n ON f.profissional_id = n.profissional_id
GROUP BY p.sexo, n.especialidade
HAVING COUNT(*) >= 10
ORDER BY p.sexo, n.especialidade;


-- --------------------------------------------------
-- CONSULTA 13 | MÉDIA E MEDIANA POR ESPECIALIDADE
-- --------------------------------------------------

WITH tempos_ordenados AS (
    SELECT
        n.especialidade,
        f.tempo_espera_min,
        ROW_NUMBER() OVER (PARTITION BY n.especialidade ORDER BY f.tempo_espera_min) AS posicao,
        COUNT(*) OVER (PARTITION BY n.especialidade) AS total
    FROM fato_atendimento f
    INNER JOIN dim_profissional n ON f.profissional_id = n.profissional_id
    WHERE f.tempo_espera_min IS NOT NULL
)

SELECT
    especialidade,
    COUNT(*) AS registros,
    ROUND(AVG(tempo_espera_min), 2) AS media,
    ROUND(AVG(
        CASE
            WHEN posicao IN (FLOOR((total + 1) / 2), FLOOR((total + 2) / 2))
            THEN tempo_espera_min
        END
    ), 2) AS mediana
FROM tempos_ordenados
GROUP BY especialidade
ORDER BY media DESC;


-- --------------------------------------------------
-- CONSULTA 14 | 10 ATENDIMENTOS ACIMA DA MÉDIA GERAL
-- --------------------------------------------------

SELECT
    atendimento_id,
    paciente_id,
    profissional_id,
    nivel_triagem,
    tempo_espera_min
FROM fato_atendimento
WHERE tempo_espera_min > (
    SELECT AVG(tempo_espera_min)
    FROM fato_atendimento
)
ORDER BY tempo_espera_min DESC
LIMIT 10;


-- --------------------------------------------------
-- CONSULTA 15 | ESPECIALIDADES ACIMA DA MÉDIA GERAL
-- --------------------------------------------------

SELECT
    n.especialidade,
    COUNT(*) AS registros,
    ROUND(AVG(f.tempo_espera_min), 2) AS media_espera
FROM fato_atendimento f
INNER JOIN dim_profissional n
    ON f.profissional_id = n.profissional_id
GROUP BY n.especialidade
HAVING AVG(f.tempo_espera_min) > (
    SELECT AVG(tempo_espera_min)
    FROM fato_atendimento
)
ORDER BY media_espera DESC;


-- --------------------------------------------------
-- LEITURA DAS CONSULTAS AMPLIADAS
-- --------------------------------------------------

-- Consultas 10 e 11 | Profissionais sem atendimentos:
-- A Consulta 10 não retornou registros, indicando que
-- não foram encontrados profissionais sem atendimentos.
-- A Consulta 11 utiliza RIGHT JOIN para realizar a mesma
-- verificação. Confirmar seu resultado antes de concluir
-- que todos os 72 profissionais possuem atendimentos.

-- Consultas 12 e 13 | Comparação entre os grupos:
-- Na Consulta 12, o grupo outro da especialidade urgência
-- e emergência apresentou a maior média, com 68,25 minutos
-- e 333 registros. Entre as categorias F e M, a maior
-- média foi observada no grupo M da atenção básica,
-- com 64,30 minutos.
--
-- Na Consulta 13, a mediana foi de 51 minutos nas três
-- especialidades. Como essa consulta não separa os dados
-- por sexo, seus resultados não permitem comparar
-- diretamente as medianas dos grupos da Consulta 12.

-- Consulta 12 | Desvio-padrão:
-- Entre os resultados apresentados, o grupo masculino
-- da saúde da família apresentou desvio-padrão de
-- 52,72 minutos, com 3.850 registros.
-- A comparação com todos os grupos depende da conferência
-- dos dois valores de desvio-padrão ainda não apresentados.

-- Consultas 14 e 15 | Relação entre os resultados:
-- Na Consulta 14, os 10 maiores tempos de espera pertencem
-- à classificação azul, variando entre 312 e 358 minutos.
-- Na Consulta 15, atenção básica e saúde da família foram
-- as especialidades com médias acima da média geral.
-- Os resultados mostram pontos que merecem investigação,
-- mas não permitem estabelecer uma relação direta entre
-- a classificação azul e as especialidades com maior média.


-- --------------------------------------------------
-- CONSULTA 16 | BASE CONSOLIDADA PARA O DASHBOARD
-- --------------------------------------------------

SELECT
    f.atendimento_id,
    f.data_hora_chegada,
    f.tempo_espera_min,
    f.nivel_triagem,
    f.desfecho,
    f.sintoma_principal,
    p.sexo,
    p.bairro,
    p.tipo_convenio,
    n.especialidade,
    n.cargo
FROM fato_atendimento f
LEFT JOIN dim_paciente p
    ON f.paciente_id = p.paciente_id
LEFT JOIN dim_profissional n
    ON f.profissional_id = n.profissional_id;
    
    
-- --------------------------------------------------
-- CONSULTA 17A | CONFERÊNCIA DA BASE CONSOLIDADA
-- --------------------------------------------------

SELECT
    (SELECT COUNT(*) FROM fato_atendimento) AS total_original,
    (SELECT COUNT(*) FROM (
        SELECT f.atendimento_id
        FROM fato_atendimento f
        LEFT JOIN dim_paciente p
            ON f.paciente_id = p.paciente_id
        LEFT JOIN dim_profissional n
            ON f.profissional_id = n.profissional_id
    ) AS base_consolidada) AS total_consolidado;


-- --------------------------------------------------
-- CONSULTA 17B | CONFERÊNCIA DAS MÉDIAS POR ESPECIALIDADE
-- --------------------------------------------------

SELECT
    especialidade,
    COUNT(*) AS registros,
    ROUND(AVG(tempo_espera_min), 2) AS media_espera
FROM (
    SELECT
        f.tempo_espera_min,
        n.especialidade
    FROM fato_atendimento f
    LEFT JOIN dim_paciente p
        ON f.paciente_id = p.paciente_id
    LEFT JOIN dim_profissional n
        ON f.profissional_id = n.profissional_id
) AS base_consolidada
GROUP BY especialidade
ORDER BY media_espera DESC;


-- --------------------------------------------------
-- CONSULTA 18 | EVOLUÇÃO MENSAL DOS ATENDIMENTOS
-- --------------------------------------------------

SELECT
    DATE_FORMAT(data_hora_chegada, '%Y-%m') AS mes,
    COUNT(*) AS registros,
    ROUND(AVG(tempo_espera_min), 2) AS media_espera
FROM fato_atendimento
GROUP BY DATE_FORMAT(data_hora_chegada, '%Y-%m')
ORDER BY mes;


-- --------------------------------------------------
-- CONSULTA 19A | INDICADORES GERAIS
-- --------------------------------------------------

SELECT
    COUNT(*) AS total_atendimentos,
    ROUND(AVG(tempo_espera_min), 2) AS media_espera,
    ROUND(STDDEV_SAMP(tempo_espera_min), 2) AS desvio_padrao
FROM fato_atendimento;


-- --------------------------------------------------
-- CONSULTA 19B | MEDIANA GERAL
-- --------------------------------------------------

WITH tempos_ordenados AS (
    SELECT
        tempo_espera_min,
        ROW_NUMBER() OVER (ORDER BY tempo_espera_min) AS posicao,
        COUNT(*) OVER () AS total
    FROM fato_atendimento
    WHERE tempo_espera_min IS NOT NULL
)

SELECT
    COUNT(*) AS registros,
    ROUND(AVG(
        CASE
            WHEN posicao IN (FLOOR((total + 1) / 2), FLOOR((total + 2) / 2))
            THEN tempo_espera_min
        END
    ), 2) AS mediana
FROM tempos_ordenados;


-- ==========================================================================
-- RECONCILIAÇÃO COM O NOTEBOOK DO DESAFIO 02
-- ==========================================================================

-- Medida comparada: Média
-- Notebook (Desafio 02): 63,40 minutos
-- SQL (Consulta 19A): 63,40 minutos
-- Bate? Sim. Os valores são iguais.

-- Medida comparada: Mediana
-- Notebook (Desafio 02): 51,00 minutos
-- SQL (Consulta 19B): 51,00 minutos
-- Bate? Sim. Os valores são iguais.

-- Medida comparada: Desvio padrão amostral
-- Notebook (Desafio 02): 51,79 minutos
-- SQL (Consulta 19A): 51,79 minutos
-- Bate? Sim. Os valores são iguais.

-- Conclusão:
-- As três medidas estatísticas apresentaram resultados iguais
-- no Python e no SQL, confirmando a consistência dos cálculos
-- realizados com a base de dados analisada.

-- ==========================================================================