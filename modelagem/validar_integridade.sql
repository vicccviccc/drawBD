-- Conferencias de integridade do banco de teste.
-- Rodar depois do DDL e DML. Todas as linhas devem ter zero problemas.
-- Este arquivo nao altera os dados.
USE cemiterio_atividade;

SELECT 'cobrancas com valor diferente dos itens ou sem itens' AS verificacao,
       COUNT(*) AS problemas
FROM (
    SELECT c.idCobranca
    FROM Cobranca c
    LEFT JOIN ItemCobranca i ON i.idCobranca = c.idCobranca
    GROUP BY c.idCobranca, c.valor
    HAVING COUNT(i.idServico) = 0 OR c.valor <> COALESCE(SUM(i.quantidade * i.precoPraticado), 0)
) AS divergencias
UNION ALL
SELECT 'sepultamentos anteriores ao falecimento', COUNT(*)
FROM Sepultamento s
JOIN Falecido f ON f.idFalecido = s.Falecido_idFalecido
WHERE s.data_sepultamento < f.data_falecimento
UNION ALL
SELECT 'exumacoes anteriores ao sepultamento', COUNT(*)
FROM Exumacao e
JOIN Sepultamento s ON s.id_sepultamento = e.Sepultamento_id_sepultamento
WHERE e.data_exumacao < s.data_sepultamento
UNION ALL
SELECT 'jazigos com capacidade ou status divergente', COUNT(*)
FROM (
    SELECT j.id_jazigo, j.capacidade_maxima, j.status_ocupacao,
           COUNT(CASE WHEN e.idExumacao IS NULL THEN s.id_sepultamento END) AS ocupados
    FROM Jazigo j
    LEFT JOIN Sepultamento s ON s.Jazigo_id_jazigo = j.id_jazigo
    LEFT JOIN Exumacao e ON e.Sepultamento_id_sepultamento = s.id_sepultamento
    GROUP BY j.id_jazigo, j.capacidade_maxima, j.status_ocupacao
    HAVING ocupados > j.capacidade_maxima
        OR (j.status_ocupacao = 'Ocupado' AND ocupados < j.capacidade_maxima)
        OR (j.status_ocupacao = 'Disponivel' AND ocupados >= j.capacidade_maxima)
) AS ocupacao;
