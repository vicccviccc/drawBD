-- Consultas para conferir o resultado da atividade no Workbench.
-- Selecione o schema cemiterio_atividade no Workbench antes de executar.
-- As consultas iniciais sao da atividade anterior.

-- 1. Ver as tabelas e a quantidade de registros em cada uma.
SELECT TABLE_NAME AS tabela
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'cemiterio_atividade'
ORDER BY TABLE_NAME;

SELECT 'Responsavel' AS tabela, COUNT(*) AS registros FROM Responsavel
UNION ALL SELECT 'Jazigo', COUNT(*) FROM Jazigo
UNION ALL SELECT 'Falecido', COUNT(*) FROM Falecido
UNION ALL SELECT 'Sepultamento', COUNT(*) FROM Sepultamento
UNION ALL SELECT 'Exumacao', COUNT(*) FROM Exumacao
UNION ALL SELECT 'Cobranca', COUNT(*) FROM Cobranca
UNION ALL SELECT 'ResponsavelEmail', COUNT(*) FROM ResponsavelEmail
UNION ALL SELECT 'TipoServico', COUNT(*) FROM TipoServico
UNION ALL SELECT 'ItemCobranca', COUNT(*) FROM ItemCobranca;

-- 2. Aqui aparece o 1:N: Helena tem dois jazigos.
SELECT r.nome, j.codigo_localizacao, j.tipo_estrutura
FROM Responsavel r
JOIN Jazigo j ON j.Responsavel_idResponsavel = r.idResponsavel
ORDER BY r.idResponsavel, j.id_jazigo;

-- 3. Aqui aparece o N:N: a cobranca pode ter mais de um servico.
SELECT c.idCobranca, r.nome, s.descricao, i.quantidade,
       i.precoPraticado, i.quantidade * i.precoPraticado AS subtotal
FROM ItemCobranca i
JOIN Cobranca c ON c.idCobranca = i.idCobranca
JOIN Responsavel r ON r.idResponsavel = c.Responsavel_idResponsavel
JOIN TipoServico s ON s.idServico = i.idServico
ORDER BY c.idCobranca, i.idServico;

-- 4. Comparei o valor da cobranca com a soma dos seus itens.
-- A diferenca deve ser zero em todas as cobrancas.
SELECT c.idCobranca, c.valor,
       COALESCE(SUM(i.quantidade * i.precoPraticado), 0) AS soma_itens,
       c.valor - COALESCE(SUM(i.quantidade * i.precoPraticado), 0) AS diferenca
FROM Cobranca c
LEFT JOIN ItemCobranca i ON i.idCobranca = c.idCobranca
GROUP BY c.idCobranca, c.valor
ORDER BY c.idCobranca;

-- 5. Valores das cobrancas pagas e pendentes.
SELECT status_pagamento, COUNT(*) AS quantidade, SUM(valor) AS total
FROM Cobranca
GROUP BY status_pagamento
ORDER BY status_pagamento;

-- 6. Sepultamentos e exumacoes. Os mais recentes nao foram exumados.
SELECT f.nome, s.data_sepultamento, e.data_exumacao, e.autorizacao_legal
FROM Sepultamento s
JOIN Falecido f ON f.idFalecido = s.Falecido_idFalecido
LEFT JOIN Exumacao e ON e.Sepultamento_id_sepultamento = s.id_sepultamento
ORDER BY s.data_sepultamento;

-- 7. Conferi a ocupacao contando somente quem ainda nao foi exumado.
SELECT j.codigo_localizacao, j.capacidade_maxima, j.status_ocupacao,
       COUNT(CASE WHEN e.idExumacao IS NULL THEN s.id_sepultamento END) AS ocupados,
       j.capacidade_maxima -
       COUNT(CASE WHEN e.idExumacao IS NULL THEN s.id_sepultamento END) AS vagas
FROM Jazigo j
LEFT JOIN Sepultamento s ON s.Jazigo_id_jazigo = j.id_jazigo
LEFT JOIN Exumacao e ON e.Sepultamento_id_sepultamento = s.id_sepultamento
GROUP BY j.id_jazigo, j.codigo_localizacao, j.capacidade_maxima, j.status_ocupacao
ORDER BY j.id_jazigo;

-- INVESTIGAÇÃO PARA SANEAMENTO (UPDATES)
-- Auditoria ficticia em marco de 2027. Executar antes das alteracoes.

-- U1 - A familia Duarte confirmou os dados cadastrais na auditoria simulada. O filtro usa o CPF unico e a coluna nova ainda nao conferida.
SELECT idResponsavel, nome, cadastro_conferido
FROM Responsavel
WHERE cpf = '000.000.000-01' AND cadastro_conferido = 0;
-- Resultado encontrado: pendente de execucao no MySQL.

-- U2 - Conferir o cadastro da familia Nogueira pelo CPF, sem presumir a chave primaria.
SELECT idResponsavel, nome, cadastro_conferido
FROM Responsavel
WHERE cpf = '000.000.000-02' AND cadastro_conferido = 0;
-- Resultado encontrado: pendente de execucao no MySQL.

-- U3 - Conferir o cadastro da familia Fernandes pelo mesmo criterio.
SELECT idResponsavel, nome, cadastro_conferido
FROM Responsavel
WHERE cpf = '000.000.000-03' AND cadastro_conferido = 0;
-- Resultado encontrado: pendente de execucao no MySQL.

-- U4 - Na auditoria simulada, o comprovante da familia Duarte de fevereiro de 2025 indica PIX. Procuro uma cobranca paga, pela data e pelo CPF, sem forma registrada.
SELECT c.idCobranca, r.nome, c.data_emissao, c.valor,
       c.status_pagamento, c.forma_pagamento
FROM Cobranca c
INNER JOIN Responsavel r ON r.idResponsavel = c.Responsavel_idResponsavel
WHERE r.cpf = '000.000.000-01' AND c.data_emissao = '2025-02-10'
  AND c.status_pagamento = 'Pago' AND c.forma_pagamento = 'Nao informado';
-- Resultado encontrado: pendente de execucao no MySQL.

-- U5 - O comprovante simulado da familia Nogueira indica dinheiro. Verifico a cobranca especifica antes de alterar.
SELECT c.idCobranca, r.nome, c.data_emissao, c.valor,
       c.status_pagamento, c.forma_pagamento
FROM Cobranca c
INNER JOIN Responsavel r ON r.idResponsavel = c.Responsavel_idResponsavel
WHERE r.cpf = '000.000.000-02' AND c.data_emissao = '2025-03-12'
  AND c.status_pagamento = 'Pago' AND c.forma_pagamento = 'Nao informado';
-- Resultado encontrado: pendente de execucao no MySQL.

-- U6 - O comprovante simulado da familia Fernandes indica cartao. O filtro evita alterar outras cobrancas.
SELECT c.idCobranca, r.nome, c.data_emissao, c.valor,
       c.status_pagamento, c.forma_pagamento
FROM Cobranca c
INNER JOIN Responsavel r ON r.idResponsavel = c.Responsavel_idResponsavel
WHERE r.cpf = '000.000.000-03' AND c.data_emissao = '2025-04-08'
  AND c.status_pagamento = 'Pago' AND c.forma_pagamento = 'Nao informado';
-- Resultado encontrado: pendente de execucao no MySQL.

-- U7 - A vistoria simulada indicou manutencao na gaveta 02. O NOT EXISTS verifica se nao existe sepultamento sem exumacao, para nao bloquear um jazigo ocupado.
SELECT j.id_jazigo, j.codigo_localizacao, j.status_ocupacao
FROM Jazigo j
WHERE j.codigo_localizacao = 'Setor A, Quadra 1, Nº 02'
  AND j.status_ocupacao = 'Disponivel'
  AND NOT EXISTS (
      SELECT 1 FROM Sepultamento s
      LEFT JOIN Exumacao e ON e.Sepultamento_id_sepultamento = s.id_sepultamento
      WHERE s.Jazigo_id_jazigo = j.id_jazigo AND e.idExumacao IS NULL
  );
-- Resultado encontrado: pendente de execucao no MySQL.

-- U8 - A gaveta 03 tambem precisa de manutencao. Uso o codigo unico e verifico novamente se esta desocupada.
SELECT j.id_jazigo, j.codigo_localizacao, j.status_ocupacao
FROM Jazigo j
WHERE j.codigo_localizacao = 'Setor A, Quadra 1, Nº 03'
  AND j.status_ocupacao = 'Disponivel'
  AND NOT EXISTS (
      SELECT 1 FROM Sepultamento s
      LEFT JOIN Exumacao e ON e.Sepultamento_id_sepultamento = s.id_sepultamento
      WHERE s.Jazigo_id_jazigo = j.id_jazigo AND e.idExumacao IS NULL
  );
-- Resultado encontrado: pendente de execucao no MySQL.

-- INVESTIGAÇÃO PARA EXPURGO (DELETES)
-- Ordem prevista: email e jazigo de teste antes do responsavel.
-- Confirmar as dependencias nas consultas antes de excluir.

-- D1 - Localizar o responsavel de teste e contar as dependencias diretas. Subconsultas separadas evitam multiplicar linhas. O cadastro so pode sair depois de seus filhos; se houver cobrancas, interromper o expurgo.
SELECT r.idResponsavel, r.nome, r.cpf,
       (SELECT COUNT(*) FROM ResponsavelEmail e WHERE e.idResponsavel = r.idResponsavel) AS emails,
       (SELECT COUNT(*) FROM Jazigo j WHERE j.Responsavel_idResponsavel = r.idResponsavel) AS jazigos,
       (SELECT COUNT(*) FROM Cobranca c WHERE c.Responsavel_idResponsavel = r.idResponsavel) AS cobrancas
FROM Responsavel r
WHERE r.cpf = '000.000.000-99' AND r.nome = 'Cadastro Teste Auditoria';
-- Resultado encontrado: pendente de execucao no MySQL.

-- D2 - Localizar a chave composta do email de teste. A tabela ResponsavelEmail nao possui tabelas filhas no DDL.
SELECT e.idResponsavel, e.email, e.tipo, e.data_cadastro
FROM ResponsavelEmail e
INNER JOIN Responsavel r ON r.idResponsavel = e.idResponsavel
WHERE r.cpf = '000.000.000-99' AND e.email = 'teste.auditoria@example.com';
-- Resultado encontrado: pendente de execucao no MySQL.

-- D3 - Localizar o jazigo de teste e contar sepultamentos dependentes. Se houver algum, nao apagar; ele pode ter exumacoes vinculadas.
SELECT j.id_jazigo, j.codigo_localizacao, j.Responsavel_idResponsavel,
       (SELECT COUNT(*) FROM Sepultamento s WHERE s.Jazigo_id_jazigo = j.id_jazigo) AS sepultamentos
FROM Jazigo j
INNER JOIN Responsavel r ON r.idResponsavel = j.Responsavel_idResponsavel
WHERE j.codigo_localizacao = 'TESTE-AUDITORIA' AND r.cpf = '000.000.000-99';
-- Resultado encontrado: pendente de execucao no MySQL.
