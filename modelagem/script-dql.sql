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
-- As linhas abaixo foram copiadas da execucao real em MySQL 8.4:
-- https://github.com/vicccviccc/drawBD/actions/runs/47118366186
-- O teste foi feito duas vezes em uma copia isolada da base.
-- Na apresentacao, execute de novo e compare os IDs antes de alterar.

-- U1 - A familia Duarte confirmou os dados cadastrais na auditoria simulada. O filtro usa o CPF unico e a coluna nova ainda nao conferida.
SELECT idResponsavel, nome, cadastro_conferido
FROM Responsavel
WHERE cpf = '000.000.000-01' AND cadastro_conferido = 0;
-- Resultado encontrado: MySQL 8.4, GitHub Actions (03/12/2026).
-- idResponsavel | nome | cadastro_conferido
-- 1 | Helena Duarte | 0

-- U2 - Conferir o cadastro da familia Nogueira pelo CPF, sem presumir a chave primaria.
SELECT idResponsavel, nome, cadastro_conferido
FROM Responsavel
WHERE cpf = '000.000.000-02' AND cadastro_conferido = 0;
-- Resultado encontrado: MySQL 8.4, GitHub Actions (03/12/2026).
-- idResponsavel | nome | cadastro_conferido
-- 2 | Marcos Nogueira | 0

-- U3 - Conferir o cadastro da familia Fernandes pelo mesmo criterio.
SELECT idResponsavel, nome, cadastro_conferido
FROM Responsavel
WHERE cpf = '000.000.000-03' AND cadastro_conferido = 0;
-- Resultado encontrado: MySQL 8.4, GitHub Actions (03/12/2026).
-- idResponsavel | nome | cadastro_conferido
-- 3 | Lúcia Fernandes | 0

-- U4 - Na auditoria simulada, o comprovante da familia Duarte de fevereiro de 2025 indica PIX. Procuro uma cobranca paga, pela data e pelo CPF, sem forma registrada.
SELECT c.idCobranca, r.nome, c.data_emissao, c.valor,
       c.status_pagamento, c.forma_pagamento
FROM Cobranca c
INNER JOIN Responsavel r ON r.idResponsavel = c.Responsavel_idResponsavel
WHERE r.cpf = '000.000.000-01' AND c.data_emissao = '2025-02-10'
  AND c.status_pagamento = 'Pago' AND c.forma_pagamento = 'Nao informado';
-- Resultado encontrado: MySQL 8.4, GitHub Actions (03/12/2026).
-- idCobranca | nome | data_emissao | valor | status_pagamento | forma_pagamento
-- 1 | Helena Duarte | 2025-02-10 | 380.00 | Pago | Nao informado

-- U5 - O comprovante simulado da familia Nogueira indica dinheiro. Verifico a cobranca especifica antes de alterar.
SELECT c.idCobranca, r.nome, c.data_emissao, c.valor,
       c.status_pagamento, c.forma_pagamento
FROM Cobranca c
INNER JOIN Responsavel r ON r.idResponsavel = c.Responsavel_idResponsavel
WHERE r.cpf = '000.000.000-02' AND c.data_emissao = '2025-03-12'
  AND c.status_pagamento = 'Pago' AND c.forma_pagamento = 'Nao informado';
-- Resultado encontrado: MySQL 8.4, GitHub Actions (03/12/2026).
-- idCobranca | nome | data_emissao | valor | status_pagamento | forma_pagamento
-- 2 | Marcos Nogueira | 2025-03-12 | 400.00 | Pago | Nao informado

-- U6 - O comprovante simulado da familia Fernandes indica cartao. O filtro evita alterar outras cobrancas.
SELECT c.idCobranca, r.nome, c.data_emissao, c.valor,
       c.status_pagamento, c.forma_pagamento
FROM Cobranca c
INNER JOIN Responsavel r ON r.idResponsavel = c.Responsavel_idResponsavel
WHERE r.cpf = '000.000.000-03' AND c.data_emissao = '2025-04-08'
  AND c.status_pagamento = 'Pago' AND c.forma_pagamento = 'Nao informado';
-- Resultado encontrado: MySQL 8.4, GitHub Actions (03/12/2026).
-- idCobranca | nome | data_emissao | valor | status_pagamento | forma_pagamento
-- 3 | Lúcia Fernandes | 2025-04-08 | 300.00 | Pago | Nao informado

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
-- Resultado encontrado: MySQL 8.4, GitHub Actions (03/12/2026).
-- id_jazigo | codigo_localizacao | status_ocupacao
-- 2 | Setor A, Quadra 1, Nº 02 | Disponivel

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
-- Resultado encontrado: MySQL 8.4, GitHub Actions (03/12/2026).
-- id_jazigo | codigo_localizacao | status_ocupacao
-- 3 | Setor A, Quadra 1, Nº 03 | Disponivel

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
-- Resultado encontrado: MySQL 8.4, GitHub Actions (03/12/2026).
-- idResponsavel | nome | cpf | emails | jazigos | cobrancas
-- 7 | Cadastro Teste Auditoria | 000.000.000-99 | 1 | 1 | 0

-- D2 - Localizar a chave composta do email de teste. A tabela ResponsavelEmail nao possui tabelas filhas no DDL.
SELECT e.idResponsavel, e.email, e.tipo, e.data_cadastro
FROM ResponsavelEmail e
INNER JOIN Responsavel r ON r.idResponsavel = e.idResponsavel
WHERE r.cpf = '000.000.000-99' AND e.email = 'teste.auditoria@example.com';
-- Resultado encontrado: MySQL 8.4, GitHub Actions (03/12/2026).
-- idResponsavel | email | tipo | data_cadastro
-- 7 | teste.auditoria@example.com | Pessoal | 2027-03-01

-- D3 - Localizar o jazigo de teste e contar sepultamentos dependentes. Se houver algum, nao apagar; ele pode ter exumacoes vinculadas.
SELECT j.id_jazigo, j.codigo_localizacao, j.Responsavel_idResponsavel,
       (SELECT COUNT(*) FROM Sepultamento s WHERE s.Jazigo_id_jazigo = j.id_jazigo) AS sepultamentos
FROM Jazigo j
INNER JOIN Responsavel r ON r.idResponsavel = j.Responsavel_idResponsavel
WHERE j.codigo_localizacao = 'TESTE-AUDITORIA' AND r.cpf = '000.000.000-99';
-- Resultado encontrado: MySQL 8.4, GitHub Actions (03/12/2026).
-- id_jazigo | codigo_localizacao | Responsavel_idResponsavel | sepultamentos
-- 8 | TESTE-AUDITORIA | 7 | 0

-- RELATÓRIOS GERENCIAIS
-- Executar somente depois dos cenarios 7 e 8 do DML.
-- Os resultados sao da base ficticia saneada, nao de um cemiterio real.
-- Fonte da execucao: https://github.com/vicccviccc/drawBD/actions/runs/47118855579

-- 3.1 - Quais servicos foram cobrados de cada responsavel?
-- Uso INNER JOIN em quatro tabelas para reunir os dados de cada item.
-- Multiplico quantidade pelo preco praticado, sem usar o preco de referencia.
-- Ordeno pela data de emissao mais recente e pelo maior subtotal.
SELECT c.idCobranca, c.data_emissao, r.nome AS responsavel,
       s.descricao AS servico, i.quantidade, i.precoPraticado,
       i.quantidade * i.precoPraticado AS subtotal,
       c.status_pagamento, c.forma_pagamento
FROM Cobranca c
INNER JOIN Responsavel r ON r.idResponsavel = c.Responsavel_idResponsavel
INNER JOIN ItemCobranca i ON i.idCobranca = c.idCobranca
INNER JOIN TipoServico s ON s.idServico = i.idServico
ORDER BY c.data_emissao DESC, subtotal DESC, c.idCobranca, s.idServico;
-- Resultado encontrado: MySQL 8.4, GitHub Actions (03/12/2026).
-- idCobranca | data_emissao | responsavel | servico | quantidade | precoPraticado | subtotal | status_pagamento | forma_pagamento
-- 7 | 2026-11-13 | André Batista | Serviço de sepultamento | 1 | 250.00 | 250.00 | Pendente | Nao informado
-- 7 | 2026-11-13 | André Batista | Limpeza do jazigo | 2 | 80.00 | 160.00 | Pendente | Nao informado
-- 7 | 2026-11-13 | André Batista | Manutenção anual do jazigo | 1 | 120.00 | 120.00 | Pendente | Nao informado
-- 6 | 2026-11-04 | Helena Duarte | Serviço de sepultamento | 1 | 250.00 | 250.00 | Pago | Nao informado
-- 6 | 2026-11-04 | Helena Duarte | Manutenção anual do jazigo | 1 | 120.00 | 120.00 | Pago | Nao informado
-- 5 | 2025-06-17 | Renata Melo | Serviço de exumação | 1 | 300.00 | 300.00 | Pago | Nao informado
-- 5 | 2025-06-17 | Renata Melo | Transferência para ossuário externo | 1 | 100.00 | 100.00 | Pago | Nao informado
-- 5 | 2025-06-17 | Renata Melo | Limpeza do jazigo | 1 | 80.00 | 80.00 | Pago | Nao informado
-- 4 | 2025-05-13 | Paulo Ribeiro | Serviço de exumação | 1 | 300.00 | 300.00 | Pago | Nao informado
-- 4 | 2025-05-13 | Paulo Ribeiro | Limpeza do jazigo | 1 | 80.00 | 80.00 | Pago | Nao informado
-- 3 | 2025-04-08 | Lúcia Fernandes | Serviço de exumação | 1 | 300.00 | 300.00 | Pago | Cartao
-- 2 | 2025-03-12 | Marcos Nogueira | Serviço de exumação | 1 | 300.00 | 300.00 | Pago | Dinheiro
-- 2 | 2025-03-12 | Marcos Nogueira | Transferência para ossuário externo | 1 | 100.00 | 100.00 | Pago | Dinheiro
-- 1 | 2025-02-10 | Helena Duarte | Serviço de exumação | 1 | 300.00 | 300.00 | Pago | PIX
-- 1 | 2025-02-10 | Helena Duarte | Limpeza do jazigo | 1 | 80.00 | 80.00 | Pago | PIX

-- 3.2 - Quais jazigos nunca receberam um sepultamento?
-- LEFT JOIN conserva os jazigos mesmo sem registro de sepultamento.
-- O IS NULL localiza a ausencia de movimentacao, nao apenas vagas livres.
-- Um jazigo que teve exumacao possui historico e nao entra neste relatorio.
SELECT j.id_jazigo, r.nome AS responsavel, j.codigo_localizacao,
       j.capacidade_maxima, j.status_ocupacao
FROM Jazigo j
LEFT JOIN Responsavel r ON r.idResponsavel = j.Responsavel_idResponsavel
LEFT JOIN Sepultamento s ON s.Jazigo_id_jazigo = j.id_jazigo
WHERE s.id_sepultamento IS NULL
ORDER BY r.nome, j.codigo_localizacao;
-- Resultado encontrado: MySQL 8.4, GitHub Actions (03/12/2026).
-- id_jazigo | responsavel | codigo_localizacao | capacidade_maxima | status_ocupacao
-- 7 | Helena Duarte | Setor C, Quadra 3, Nº 07 | 3 | Disponivel

-- 3.3 - Quais servicos geraram mais receita recebida?
-- Considero somente cobrancas pagas. COUNT DISTINCT conta cobrancas
-- sem duplicar o indicador; SUM(quantidade) conta unidades de servico.
-- SUM do subtotal mostra a receita por tipo, do maior para o menor.
SELECT s.codigo, s.descricao,
       COUNT(DISTINCT c.idCobranca) AS cobrancas_pagas,
       SUM(i.quantidade) AS quantidade_servicos,
       SUM(i.quantidade * i.precoPraticado) AS receita_recebida
FROM TipoServico s
INNER JOIN ItemCobranca i ON i.idServico = s.idServico
INNER JOIN Cobranca c ON c.idCobranca = i.idCobranca
WHERE c.status_pagamento = 'Pago'
GROUP BY s.idServico, s.codigo, s.descricao
ORDER BY receita_recebida DESC, s.codigo;
-- Resultado encontrado: MySQL 8.4, GitHub Actions (03/12/2026).
-- codigo | descricao | cobrancas_pagas | quantidade_servicos | receita_recebida
-- EXUMACAO | Serviço de exumação | 5 | 5 | 1500.00
-- SEPULTAMENTO | Serviço de sepultamento | 1 | 1 | 250.00
-- LIMPEZA | Limpeza do jazigo | 3 | 3 | 240.00
-- TRANSFERENCIA | Transferência para ossuário externo | 2 | 2 | 200.00
-- MANUTENCAO | Manutenção anual do jazigo | 1 | 1 | 120.00
