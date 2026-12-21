-- Manipulação dos dados do sistema de gestão de cemitério (DML).
-- Os cenários simulam a rotina da administração desde os cadastros
-- iniciais até os atendimentos, cobranças e correções de uma auditoria.
-- Todos os nomes, CPFs, certidões e comprovantes são fictícios.
-- Os INSERTs seguem a ordem dos relacionamentos: primeiro o registro
-- pai e depois os filhos, para não violar as chaves estrangeiras.
-- Os cenários 7 e 8 só devem ser executados após as respectivas
-- investigações no script-dql.sql. START TRANSACTION reúne alterações
-- relacionadas, e COMMIT confirma o conjunto quando estiver correto.
USE cemiterio_atividade;
START TRANSACTION;

-- Cenário 1: Organização inicial (janeiro de 2017)
-- Antes de começar os registros, a administração cadastrou os serviços
-- disponíveis e seus preços de referência.
INSERT INTO TipoServico (idServico, codigo, descricao, valor_referencia)
VALUES
    (1, 'MANUTENCAO', 'Manutenção anual do jazigo', 120),
    (2, 'LIMPEZA', 'Limpeza do jazigo', 80),
    (3, 'SEPULTAMENTO', 'Serviço de sepultamento', 250),
    (4, 'EXUMACAO', 'Serviço de exumação', 300),
    (5, 'TRANSFERENCIA', 'Transferência para ossuário externo', 100);

-- Cenário 2: Cadastro das famílias e concessão dos jazigos (janeiro de 2017)
-- Seis responsáveis procuraram a administração. Helena Duarte ficou com
-- dois jazigos da família e cadastrou dois e-mails para receber avisos.
-- Assim, a base apresenta situações previstas no minimundo em que um titular
-- está associado a mais de um jazigo e mais de um meio de contato.
INSERT INTO Responsavel (idResponsavel, nome, cpf, telefone, endereco)
VALUES
    (1, 'Helena Duarte', '000.000.000-01', NULL, 'Rua das Acácias, 18'),
    (2, 'Marcos Nogueira', '000.000.000-02', NULL, 'Rua do Cajueiro, 42'),
    (3, 'Lúcia Fernandes', '000.000.000-03', NULL, 'Rua das Flores, 75'),
    (4, 'Paulo Ribeiro', '000.000.000-04', NULL, 'Travessa do Sol, 12'),
    (5, 'Renata Melo', '000.000.000-05', NULL, 'Rua da Lagoa, 33'),
    (6, 'André Batista', '000.000.000-06', NULL, 'Rua das Palmeiras, 90');

INSERT INTO ResponsavelEmail (idResponsavel, email, tipo, data_cadastro)
VALUES
    (1, 'helena.duarte@example.com', 'Pessoal', '2017-01-10'),
    (1, 'helena.trabalho@example.com', 'Trabalho', '2017-01-10'),
    (2, 'marcos.nogueira@example.com', 'Pessoal', '2017-01-11'),
    (3, 'lucia.fernandes@example.com', 'Pessoal', '2017-01-12'),
    (4, 'paulo.ribeiro@example.com', 'Pessoal', '2017-01-13'),
    (5, 'renata.melo@example.com', 'Pessoal', '2017-01-14'),
    (6, 'andre.batista@example.com', 'Pessoal', '2017-01-15');

-- Os sete jazigos começam disponíveis. O DEFAULT coloca esse status.
-- A FK Responsavel_idResponsavel indica qual titular responde por cada
-- espaço. O código permite localizar o jazigo sem consultar seu ID.
INSERT INTO Jazigo (id_jazigo, codigo_localizacao, tipo_estrutura, capacidade_maxima, Responsavel_idResponsavel)
VALUES
    (1, 'Setor A, Quadra 1, Nº 01', 'Jazigo familiar', 2, 1),
    (2, 'Setor A, Quadra 1, Nº 02', 'Gaveta', 1, 2),
    (3, 'Setor A, Quadra 1, Nº 03', 'Gaveta', 1, 3),
    (4, 'Setor B, Quadra 2, Nº 04', 'Jazigo familiar', 2, 4),
    (5, 'Setor B, Quadra 2, Nº 05', 'Gaveta', 1, 5),
    (6, 'Setor B, Quadra 2, Nº 06', 'Gaveta', 1, 6),
    (7, 'Setor C, Quadra 3, Nº 07', 'Jazigo familiar', 3, 1);

-- Cenário 3: Primeiros sepultamentos (2017 a 2018)
-- Cinco famílias apresentaram as certidões de óbito. Os falecidos foram
-- cadastrados primeiro e depois ligados aos jazigos de cada família.
-- A certidão é registrada em Falecido; Sepultamento usa as duas FKs
-- para conectar a pessoa ao local e guardar a data da operação.
INSERT INTO Falecido (idFalecido, nome, cpf, data_nascimento, data_falecimento, num_certidao_obito)
VALUES
    (1, 'Antônio Duarte', '000.000.000-11', '1940-05-09', '2017-02-03', 'FICT-OB-2017-001'),
    (2, 'Marta Nogueira', '000.000.000-12', '1952-08-21', '2017-04-10', 'FICT-OB-2017-002'),
    (3, 'José Fernandes', '000.000.000-13', '1945-11-14', '2017-09-13', 'FICT-OB-2017-003'),
    (4, 'Célia Ribeiro', '000.000.000-14', '1950-03-18', '2018-01-08', 'FICT-OB-2018-001'),
    (5, 'Francisco Melo', '000.000.000-15', '1938-12-02', '2018-05-19', 'FICT-OB-2018-002');

INSERT INTO Sepultamento (id_sepultamento, data_sepultamento, horario, observacoes, Jazigo_id_jazigo, Falecido_idFalecido)
VALUES
    (1, '2017-02-04', '09:00:00', 'Sepultamento no jazigo da família Duarte', 1, 1),
    (2, '2017-04-11', '15:00:00', 'Sepultamento na gaveta da família Nogueira', 2, 2),
    (3, '2017-09-14', '10:00:00', 'Sepultamento na gaveta da família Fernandes', 3, 3),
    (4, '2018-01-09', '14:00:00', 'Sepultamento no jazigo da família Ribeiro', 4, 4),
    (5, '2018-05-20', '08:00:00', 'Sepultamento na gaveta da família Melo', 5, 5);

-- As três gavetas de uma vaga ficaram cheias. Os jazigos familiares
-- ainda possuem espaço, então continuam disponíveis. Essa é uma
-- movimentação do povoamento inicial: os IDs das gavetas vêm dos
-- INSERTs do cenário 2 e dos sepultamentos registrados logo acima.
UPDATE Jazigo SET status_ocupacao = 'Ocupado' WHERE id_jazigo IN (2, 3, 5);

-- Cenário 4: Exumações e cobranças (fevereiro a junho de 2025)
-- Anos depois, cinco famílias solicitaram exumações. Neste exemplo,
-- todas já tinham a autorização e a liberação do prazo legal.
-- As retiradas liberaram as vagas, e os serviços foram cobrados.
-- Cada exumação aponta para o sepultamento anterior, mantendo o histórico.
-- A cobrança registra o total, enquanto ItemCobranca discrimina os
-- serviços contratados e os preços daquele atendimento. Isso permite
-- conferir o total e consultar quanto cada serviço gerou posteriormente.

-- 2025-02-10: atendimento da família Duarte.
INSERT INTO Exumacao (idExumacao, data_exumacao, motivo, autorizacao_legal, Sepultamento_id_sepultamento)
VALUES
    (1, '2025-02-10', 'Transferência autorizada pela família', 'FICT-AUT-2025-001', 1);
INSERT INTO Cobranca (idCobranca, valor, data_emissao, data_vencimento, data_pagamento, status_pagamento, Responsavel_idResponsavel)
VALUES
    (1, 380, '2025-02-10', '2025-03-10', '2025-02-20', 'Pago', 1);
INSERT INTO ItemCobranca (idCobranca, idServico, quantidade, precoPraticado)
VALUES
    (1, 4, 1, 300),
    (1, 2, 1, 80);

-- 2025-03-12: atendimento da família Nogueira.
INSERT INTO Exumacao (idExumacao, data_exumacao, motivo, autorizacao_legal, Sepultamento_id_sepultamento)
VALUES
    (2, '2025-03-12', 'Transferência para ossuário externo', 'FICT-AUT-2025-002', 2);
INSERT INTO Cobranca (idCobranca, valor, data_emissao, data_vencimento, data_pagamento, status_pagamento, Responsavel_idResponsavel)
VALUES
    (2, 400, '2025-03-12', '2025-04-12', '2025-03-22', 'Pago', 2);
INSERT INTO ItemCobranca (idCobranca, idServico, quantidade, precoPraticado)
VALUES
    (2, 4, 1, 300),
    (2, 5, 1, 100);

-- 2025-04-08: atendimento da família Fernandes.
INSERT INTO Exumacao (idExumacao, data_exumacao, motivo, autorizacao_legal, Sepultamento_id_sepultamento)
VALUES
    (3, '2025-04-08', 'Retirada autorizada a pedido da família', 'FICT-AUT-2025-003', 3);
INSERT INTO Cobranca (idCobranca, valor, data_emissao, data_vencimento, data_pagamento, status_pagamento, Responsavel_idResponsavel)
VALUES
    (3, 300, '2025-04-08', '2025-05-08', '2025-04-15', 'Pago', 3);
INSERT INTO ItemCobranca (idCobranca, idServico, quantidade, precoPraticado)
VALUES
    (3, 4, 1, 300);

-- 2025-05-13: atendimento da família Ribeiro.
INSERT INTO Exumacao (idExumacao, data_exumacao, motivo, autorizacao_legal, Sepultamento_id_sepultamento)
VALUES
    (4, '2025-05-13', 'Reorganização do jazigo familiar', 'FICT-AUT-2025-004', 4);
INSERT INTO Cobranca (idCobranca, valor, data_emissao, data_vencimento, data_pagamento, status_pagamento, Responsavel_idResponsavel)
VALUES
    (4, 380, '2025-05-13', '2025-06-13', '2025-05-22', 'Pago', 4);
INSERT INTO ItemCobranca (idCobranca, idServico, quantidade, precoPraticado)
VALUES
    (4, 4, 1, 300),
    (4, 2, 1, 80);

-- 2025-06-17: atendimento da família Melo.
INSERT INTO Exumacao (idExumacao, data_exumacao, motivo, autorizacao_legal, Sepultamento_id_sepultamento)
VALUES
    (5, '2025-06-17', 'Transferência para ossuário externo', 'FICT-AUT-2025-005', 5);
INSERT INTO Cobranca (idCobranca, valor, data_emissao, data_vencimento, data_pagamento, status_pagamento, Responsavel_idResponsavel)
VALUES
    (5, 480, '2025-06-17', '2025-07-17', '2025-06-25', 'Pago', 5);
INSERT INTO ItemCobranca (idCobranca, idServico, quantidade, precoPraticado)
VALUES
    (5, 4, 1, 300),
    (5, 5, 1, 100),
    (5, 2, 1, 80);

-- As exumações registradas nos atendimentos acima liberaram as três
-- gavetas que estavam ocupadas. A situação volta a ser Disponivel,
-- sem excluir os registros que comprovam as movimentações anteriores.
UPDATE Jazigo SET status_ocupacao = 'Disponivel' WHERE id_jazigo IN (2, 3, 5);

-- Cenário 5: Novos sepultamentos e manutenção (novembro de 2026)
-- Helena voltou para sepultar Isabel no jazigo familiar. André
-- usou a gaveta que ainda estava disponível para sepultar Rosa.
-- As cobranças reúnem os serviços de sepultamento e manutenção.
-- André pediu também duas limpezas, e sua cobrança ficou pendente.
-- Esse caso permite comparar cobranças pagas com valores a receber
-- e demonstra por que quantidade e preço são guardados por item.

-- Atendimento da família Duarte.
INSERT INTO Falecido (idFalecido, nome, cpf, data_nascimento, data_falecimento, num_certidao_obito)
VALUES
    (6, 'Isabel Duarte', '000.000.000-16', '1949-07-24', '2026-11-03', 'FICT-OB-2026-001');
INSERT INTO Sepultamento (id_sepultamento, data_sepultamento, horario, observacoes, Jazigo_id_jazigo, Falecido_idFalecido)
VALUES
    (6, '2026-11-04', '09:00:00', 'Novo sepultamento no jazigo da família Duarte', 1, 6);
INSERT INTO Cobranca (idCobranca, valor, data_emissao, data_vencimento, data_pagamento, status_pagamento, Responsavel_idResponsavel)
VALUES
    (6, 370, '2026-11-04', '2026-12-04', '2026-11-09', 'Pago', 1);
INSERT INTO ItemCobranca (idCobranca, idServico, quantidade, precoPraticado)
VALUES
    (6, 1, 1, 120),
    (6, 3, 1, 250);

-- Atendimento da família Batista.
INSERT INTO Falecido (idFalecido, nome, cpf, data_nascimento, data_falecimento, num_certidao_obito)
VALUES
    (7, 'Rosa Batista', '000.000.000-17', '1957-09-15', '2026-11-12', 'FICT-OB-2026-002');
INSERT INTO Sepultamento (id_sepultamento, data_sepultamento, horario, observacoes, Jazigo_id_jazigo, Falecido_idFalecido)
VALUES
    (7, '2026-11-13', '15:00:00', 'Sepultamento na gaveta da família Batista', 6, 7);
INSERT INTO Cobranca (idCobranca, valor, data_emissao, data_vencimento, data_pagamento, status_pagamento, Responsavel_idResponsavel)
VALUES
    (7, 530, '2026-11-13', '2026-12-13', NULL, 'Pendente', 6);
INSERT INTO ItemCobranca (idCobranca, idServico, quantidade, precoPraticado)
VALUES
    (7, 1, 1, 120),
    (7, 3, 1, 250),
    (7, 2, 2, 80);

-- A gaveta da família Batista ficou cheia após o sepultamento.
UPDATE Jazigo SET status_ocupacao = 'Ocupado' WHERE id_jazigo = 6;

-- Salvei os registros para poder consultar depois.
COMMIT;

-- Cenário 6 - Simulacao de registros de teste esquecidos no sistema
-- A base anterior estava consistente. Para simular uma auditoria sem
-- apagar dados validos, cadastrei um responsavel ficticio de teste,
-- um email e um jazigo de teste. Eles serao localizados na investigacao.
-- Nao atribui IDs manualmente: o AUTO_INCREMENT gera as chaves.
INSERT INTO Responsavel (nome, cpf, telefone, endereco)
VALUES ('Cadastro Teste Auditoria', '000.000.000-99', NULL, 'Endereco ficticio de teste');

-- Uso o CPF unico para localizar o cadastro pai ao criar os filhos.
INSERT INTO ResponsavelEmail (idResponsavel, email, tipo, data_cadastro)
SELECT idResponsavel, 'teste.auditoria@example.com', 'Pessoal', '2027-03-01'
FROM Responsavel WHERE cpf = '000.000.000-99';

INSERT INTO Jazigo (codigo_localizacao, tipo_estrutura, capacidade_maxima, Responsavel_idResponsavel)
SELECT 'TESTE-AUDITORIA', 'Gaveta', 1, idResponsavel
FROM Responsavel WHERE cpf = '000.000.000-99';

-- Cenário 7 - Auditoria e Atualização Cadastral/Operacional
-- Antes deste bloco, execute as investigacoes U1 a U8 do script-dql.sql.
-- Os IDs abaixo vieram das consultas registradas no DQL, e não foram
-- escolhidos por suposição. Cada WHERE usa a chave primária descoberta
-- e confere o estado anterior para limitar o impacto da operação.
-- A auditoria simulada revisou três responsáveis, três comprovantes e
-- dois jazigos. Os oito registros são distintos e os demais permanecem
-- como estavam, pois não havia confirmação de que precisavam de ajuste.
START TRANSACTION;

-- U1: Helena confirmou o cadastro, que ainda estava marcado com 0.
-- Altero somente o indicador para 1 para que a administração saiba
-- que não precisa solicitar novamente a mesma confirmação.
UPDATE Responsavel SET cadastro_conferido = 1
WHERE idResponsavel = 1 AND cpf = '000.000.000-01' AND cadastro_conferido = 0;

-- U2: Marcos confirmou os dados cadastrais.
UPDATE Responsavel SET cadastro_conferido = 1
WHERE idResponsavel = 2 AND cpf = '000.000.000-02' AND cadastro_conferido = 0;

-- U3: Lucia confirmou os dados cadastrais.
UPDATE Responsavel SET cadastro_conferido = 1
WHERE idResponsavel = 3 AND cpf = '000.000.000-03' AND cadastro_conferido = 0;

-- U4: o comprovante simulado da cobrança de Helena informa PIX.
-- Registro a forma para facilitar a conferência do caixa, sem alterar
-- o valor, a data de pagamento ou a situação já registrada.
UPDATE Cobranca SET forma_pagamento = 'PIX'
WHERE idCobranca = 1 AND data_emissao = '2025-02-10'
  AND status_pagamento = 'Pago' AND forma_pagamento = 'Nao informado';

-- U5: o comprovante simulado de Marcos informa dinheiro.
UPDATE Cobranca SET forma_pagamento = 'Dinheiro'
WHERE idCobranca = 2 AND data_emissao = '2025-03-12'
  AND status_pagamento = 'Pago' AND forma_pagamento = 'Nao informado';

-- U6: o comprovante simulado de Lucia informa cartao.
UPDATE Cobranca SET forma_pagamento = 'Cartao'
WHERE idCobranca = 3 AND data_emissao = '2025-04-08'
  AND status_pagamento = 'Pago' AND forma_pagamento = 'Nao informado';

-- U7: a gaveta 02 está vazia após a exumação e precisa de manutenção.
-- A administração não deve oferecer esse espaço para outro sepultamento.
-- Repito o NOT EXISTS da investigação: LEFT JOIN permite encontrar
-- sepultamentos que ainda não têm exumação. Se houver algum, o UPDATE
-- não ocorre, evitando colocar uma gaveta em uso em manutenção.
UPDATE Jazigo j SET status_ocupacao = 'Manutencao'
WHERE j.id_jazigo = 2 AND j.codigo_localizacao = 'Setor A, Quadra 1, Nº 02'
  AND j.status_ocupacao = 'Disponivel'
  AND NOT EXISTS (
      SELECT 1 FROM Sepultamento s
      LEFT JOIN Exumacao e ON e.Sepultamento_id_sepultamento = s.id_sepultamento
      WHERE s.Jazigo_id_jazigo = j.id_jazigo AND e.idExumacao IS NULL
  );

-- U8: a gaveta 03 também está vazia e precisa de manutenção.
-- Aplico a mesma condição à localização encontrada na segunda vistoria.
UPDATE Jazigo j SET status_ocupacao = 'Manutencao'
WHERE j.id_jazigo = 3 AND j.codigo_localizacao = 'Setor A, Quadra 1, Nº 03'
  AND j.status_ocupacao = 'Disponivel'
  AND NOT EXISTS (
      SELECT 1 FROM Sepultamento s
      LEFT JOIN Exumacao e ON e.Sepultamento_id_sepultamento = s.id_sepultamento
      WHERE s.Jazigo_id_jazigo = j.id_jazigo AND e.idExumacao IS NULL
  );
COMMIT;

-- Cenário 8 - Expurgo de Registros Inválidos
-- Antes deste bloco, executar D1, D2 e D3 do script-dql.sql.
-- A investigação encontrou um e-mail, um jazigo e nenhuma cobrança
-- para o responsável de teste. O jazigo não possui sepultamentos.
-- Caso o titular fosse excluído primeiro, o e-mail e o jazigo ficariam
-- apontando para um responsável inexistente, então o banco impediria
-- a operação. Removo os dois filhos antes do pai.
-- Não uso CASCADE nem desativo as FKs: cada exclusão é localizada e
-- limitada ao registro fictício, sem apagar os dados das famílias.
START TRANSACTION;

-- D2: o email tem PK composta, por isso uso as duas colunas no WHERE.
DELETE FROM ResponsavelEmail
WHERE idResponsavel = 7 AND email = 'teste.auditoria@example.com'
  AND EXISTS (SELECT 1 FROM Responsavel r WHERE r.idResponsavel = 7
              AND r.cpf = '000.000.000-99' AND r.nome = 'Cadastro Teste Auditoria');

-- D3: removo apenas o jazigo de teste, se continuar sem sepultamentos.
DELETE FROM Jazigo
WHERE id_jazigo = 8 AND codigo_localizacao = 'TESTE-AUDITORIA'
  AND Responsavel_idResponsavel = 7
  AND NOT EXISTS (SELECT 1 FROM Sepultamento s WHERE s.Jazigo_id_jazigo = 8)
  AND EXISTS (SELECT 1 FROM Responsavel r WHERE r.idResponsavel = 7
              AND r.cpf = '000.000.000-99' AND r.nome = 'Cadastro Teste Auditoria');

-- D1: o pai só pode ser removido depois de conferir que não restam filhos.
-- Os três NOT EXISTS confirmam que não há mais e-mails, jazigos ou
-- cobranças associados ao titular. Se algo ainda depender dele, o
-- DELETE não é realizado, evitando perda acidental de informações.
DELETE FROM Responsavel
WHERE idResponsavel = 7 AND cpf = '000.000.000-99'
  AND nome = 'Cadastro Teste Auditoria'
  AND NOT EXISTS (SELECT 1 FROM ResponsavelEmail e WHERE e.idResponsavel = 7)
  AND NOT EXISTS (SELECT 1 FROM Jazigo j WHERE j.Responsavel_idResponsavel = 7)
  AND NOT EXISTS (SELECT 1 FROM Cobranca c WHERE c.Responsavel_idResponsavel = 7);
COMMIT;
