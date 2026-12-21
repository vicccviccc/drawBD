-- Consultas do sistema de gestão de cemitério (DQL).
-- O objetivo é transformar os registros em informações úteis para a
-- administração, além de localizar os dados antes de corrigir ou excluir.
-- As consultas iniciais verificam a base; as investigações U1 a U8 e
-- D1 a D3 são realizadas antes do saneamento no DML, e os relatórios
-- gerenciais analisam os dados após as correções.
-- Usar o banco cemiterio_atividade.

-- 1. A administração precisa saber se as tabelas foram criadas e
-- receberam registros. A primeira consulta verifica a estrutura pelo
-- information_schema; COUNT conta as linhas, e UNION ALL reúne as
-- contagens em uma única tabela, sem misturar os dados dos cadastros.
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

-- 2. Quais jazigos estão sob responsabilidade de cada titular?
-- O JOIN (que aqui funciona como INNER JOIN) reúne o nome e a localização
-- pela FK armazenada em Jazigo. Dessa forma, a secretaria pode encontrar
-- todos os espaços da mesma família sem repetir seu cadastro.
-- Helena, por exemplo, aparece duas vezes, demonstrando o vínculo 1:N.
SELECT r.nome, j.codigo_localizacao, j.tipo_estrutura
FROM Responsavel r
JOIN Jazigo j ON j.Responsavel_idResponsavel = r.idResponsavel
ORDER BY r.idResponsavel, j.id_jazigo;

-- 3. Quais serviços compõem cada cobrança?
-- ItemCobranca faz a ligação N:N entre Cobranca e TipoServico. Os JOINs
-- trazem o titular, a descrição do serviço e os dados do item, permitindo
-- detalhar o atendimento sem armazenar todos os serviços numa só coluna.
-- O subtotal usa a quantidade vezes o preço cobrado naquele momento.
SELECT c.idCobranca, r.nome, s.descricao, i.quantidade,
       i.precoPraticado, i.quantidade * i.precoPraticado AS subtotal
FROM ItemCobranca i
JOIN Cobranca c ON c.idCobranca = i.idCobranca
JOIN Responsavel r ON r.idResponsavel = c.Responsavel_idResponsavel
JOIN TipoServico s ON s.idServico = i.idServico
ORDER BY c.idCobranca, i.idServico;

-- 4. O valor total de cada cobrança corresponde aos seus serviços?
-- Uso LEFT JOIN para manter até cobranças sem itens, que também precisam
-- ser verificadas. GROUP BY reúne os itens por ID da cobrança, e SUM
-- calcula seu total. COALESCE trata a ausência de itens como zero.
-- A diferença deve ser zero; outro valor indica uma divergência a revisar.
SELECT c.idCobranca, c.valor,
       COALESCE(SUM(i.quantidade * i.precoPraticado), 0) AS soma_itens,
       c.valor - COALESCE(SUM(i.quantidade * i.precoPraticado), 0) AS diferenca
FROM Cobranca c
LEFT JOIN ItemCobranca i ON i.idCobranca = c.idCobranca
GROUP BY c.idCobranca, c.valor
ORDER BY c.idCobranca;

-- 5. Quanto está pago e quanto ainda precisa ser recebido?
-- GROUP BY separa as cobranças por situação. COUNT indica a quantidade
-- e SUM soma os valores, ajudando a tesouraria a distinguir receita
-- recebida de valores ainda pendentes.
SELECT status_pagamento, COUNT(*) AS quantidade, SUM(valor) AS total
FROM Cobranca
GROUP BY status_pagamento
ORDER BY status_pagamento;

-- 6. Quais sepultamentos já passaram por exumação?
-- O JOIN com Falecido identifica a pessoa. O LEFT JOIN com Exumacao é
-- necessário porque nem todo sepultamento tem uma exumação registrada;
-- um INNER JOIN esconderia os sepultamentos ainda ativos. A coluna
-- de data fica NULL quando não há uma exumação vinculada.
SELECT f.nome, s.data_sepultamento, e.data_exumacao, e.autorizacao_legal
FROM Sepultamento s
JOIN Falecido f ON f.idFalecido = s.Falecido_idFalecido
LEFT JOIN Exumacao e ON e.Sepultamento_id_sepultamento = s.id_sepultamento
ORDER BY s.data_sepultamento;

-- 7. Quantas vagas físicas cada jazigo possui?
-- Uso dois LEFT JOINs para manter inclusive os jazigos sem sepultamento.
-- O CASE dentro do COUNT conta somente sepultamentos sem exumação
-- vinculada. Subtraindo essa ocupação da capacidade máxima, a gestão
-- identifica vagas físicas. Se o jazigo estiver em manutenção, a vaga
-- continua existindo, mas não deve ser oferecida para uso.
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
-- Na auditoria fictícia de março de 2027, a administração revisou os
-- cadastros, os comprovantes de pagamento e a situação dos jazigos.
-- As consultas abaixo localizam os oito registros por dados conhecidos,
-- mostram seus IDs e o estado anterior à correção. Os resultados foram
-- registrados em uma execução da base de teste no MySQL 8.4.

-- U1 - A família Duarte confirmou os dados cadastrais na auditoria.
-- Busco pelo CPF, que é único, e pelo indicador igual a zero para
-- identificar somente o cadastro que ainda precisa ser marcado.
SELECT idResponsavel, nome, cadastro_conferido
FROM Responsavel
WHERE cpf = '000.000.000-01' AND cadastro_conferido = 0;
-- Resultado encontrado (MySQL 8.4):
-- idResponsavel | nome | cadastro_conferido
-- 1 | Helena Duarte | 0

-- U2 - Conferir o cadastro da familia Nogueira pelo CPF, sem presumir a chave primaria.
SELECT idResponsavel, nome, cadastro_conferido
FROM Responsavel
WHERE cpf = '000.000.000-02' AND cadastro_conferido = 0;
-- Resultado encontrado (MySQL 8.4):
-- idResponsavel | nome | cadastro_conferido
-- 2 | Marcos Nogueira | 0

-- U3 - Conferir o cadastro da familia Fernandes pelo mesmo criterio.
SELECT idResponsavel, nome, cadastro_conferido
FROM Responsavel
WHERE cpf = '000.000.000-03' AND cadastro_conferido = 0;
-- Resultado encontrado (MySQL 8.4):
-- idResponsavel | nome | cadastro_conferido
-- 3 | Lúcia Fernandes | 0

-- U4 - Na auditoria, o comprovante de fevereiro de 2025 da família
-- Duarte indica PIX. Como o CPF está em Responsavel e a forma de
-- pagamento em Cobranca, uso INNER JOIN entre as duas tabelas para
-- localizar a cobrança vinculada ao titular. A data, a situação Pago
-- e a forma não informada evitam selecionar outros atendimentos.
SELECT c.idCobranca, r.nome, c.data_emissao, c.valor,
       c.status_pagamento, c.forma_pagamento
FROM Cobranca c
INNER JOIN Responsavel r ON r.idResponsavel = c.Responsavel_idResponsavel
WHERE r.cpf = '000.000.000-01' AND c.data_emissao = '2025-02-10'
  AND c.status_pagamento = 'Pago' AND c.forma_pagamento = 'Nao informado';
-- Resultado encontrado (MySQL 8.4):
-- idCobranca | nome | data_emissao | valor | status_pagamento | forma_pagamento
-- 1 | Helena Duarte | 2025-02-10 | 380.00 | Pago | Nao informado

-- U5 - O comprovante simulado da família Nogueira indica dinheiro.
-- O mesmo INNER JOIN permite localizar a cobrança pelo CPF do titular
-- e data de emissão, em vez de supor seu ID.
SELECT c.idCobranca, r.nome, c.data_emissao, c.valor,
       c.status_pagamento, c.forma_pagamento
FROM Cobranca c
INNER JOIN Responsavel r ON r.idResponsavel = c.Responsavel_idResponsavel
WHERE r.cpf = '000.000.000-02' AND c.data_emissao = '2025-03-12'
  AND c.status_pagamento = 'Pago' AND c.forma_pagamento = 'Nao informado';
-- Resultado encontrado (MySQL 8.4):
-- idCobranca | nome | data_emissao | valor | status_pagamento | forma_pagamento
-- 2 | Marcos Nogueira | 2025-03-12 | 400.00 | Pago | Nao informado

-- U6 - O comprovante simulado da família Fernandes indica cartão.
-- Repito o cruzamento das tabelas e filtro a cobrança já paga, mas cuja
-- forma ainda não foi preenchida. Assim o registro mantém os demais dados.
SELECT c.idCobranca, r.nome, c.data_emissao, c.valor,
       c.status_pagamento, c.forma_pagamento
FROM Cobranca c
INNER JOIN Responsavel r ON r.idResponsavel = c.Responsavel_idResponsavel
WHERE r.cpf = '000.000.000-03' AND c.data_emissao = '2025-04-08'
  AND c.status_pagamento = 'Pago' AND c.forma_pagamento = 'Nao informado';
-- Resultado encontrado (MySQL 8.4):
-- idCobranca | nome | data_emissao | valor | status_pagamento | forma_pagamento
-- 3 | Lúcia Fernandes | 2025-04-08 | 300.00 | Pago | Nao informado

-- U7 - A vistoria simulada indicou reparos na gaveta 02.
-- O código da localização permite encontrá-la sem adivinhar seu ID.
-- A subconsulta usa LEFT JOIN para procurar sepultamentos que não
-- possuem exumação: nesses casos, idExumacao é NULL. NOT EXISTS exige
-- que nenhum sepultamento ativo seja encontrado naquela gaveta.
-- Isso permite marcar o espaço para manutenção sem afetar um jazigo em uso.
SELECT j.id_jazigo, j.codigo_localizacao, j.status_ocupacao
FROM Jazigo j
WHERE j.codigo_localizacao = 'Setor A, Quadra 1, Nº 02'
  AND j.status_ocupacao = 'Disponivel'
  AND NOT EXISTS (
      SELECT 1 FROM Sepultamento s
      LEFT JOIN Exumacao e ON e.Sepultamento_id_sepultamento = s.id_sepultamento
      WHERE s.Jazigo_id_jazigo = j.id_jazigo AND e.idExumacao IS NULL
  );
-- Resultado encontrado (MySQL 8.4):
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
-- Resultado encontrado (MySQL 8.4):
-- id_jazigo | codigo_localizacao | status_ocupacao
-- 3 | Setor A, Quadra 1, Nº 03 | Disponivel

-- INVESTIGAÇÃO PARA EXPURGO (DELETES)
-- Ordem prevista: email e jazigo de teste antes do responsavel.
-- Confirmar as dependencias nas consultas antes de excluir.

-- D1 - Foi encontrado um responsável de teste criado junto com dados
-- fictícios, mas que não corresponde a uma família atendida pelo cemitério.
-- Localizo o titular pelo CPF e nome, e conto os e-mails, jazigos e
-- cobranças ligados a ele para saber o que seria afetado pela exclusão.
-- Uso subconsultas separadas para não multiplicar as linhas ao cruzar
-- várias relações 1:N. Se houver cobranças, é necessário parar e revisar
-- o caso; os filhos precisam ser removidos antes do responsável.
SELECT r.idResponsavel, r.nome, r.cpf,
       (SELECT COUNT(*) FROM ResponsavelEmail e WHERE e.idResponsavel = r.idResponsavel) AS emails,
       (SELECT COUNT(*) FROM Jazigo j WHERE j.Responsavel_idResponsavel = r.idResponsavel) AS jazigos,
       (SELECT COUNT(*) FROM Cobranca c WHERE c.Responsavel_idResponsavel = r.idResponsavel) AS cobrancas
FROM Responsavel r
WHERE r.cpf = '000.000.000-99' AND r.nome = 'Cadastro Teste Auditoria';
-- Resultado encontrado (MySQL 8.4):
-- idResponsavel | nome | cpf | emails | jazigos | cobrancas
-- 7 | Cadastro Teste Auditoria | 000.000.000-99 | 1 | 1 | 0
-- Análise: existe um e-mail, um jazigo e nenhuma cobrança. Remover os
-- dois registros filhos antes de excluir o responsável.

-- D2 - O e-mail de teste está ligado ao titular pelo ID. Uso INNER JOIN
-- para confirmar o CPF do responsável e recuperar a chave composta
-- (idResponsavel, email). Não há tabelas filhas de ResponsavelEmail.
-- Assim, posso remover o e-mail de teste sem afetar outros contatos.
SELECT e.idResponsavel, e.email, e.tipo, e.data_cadastro
FROM ResponsavelEmail e
INNER JOIN Responsavel r ON r.idResponsavel = e.idResponsavel
WHERE r.cpf = '000.000.000-99' AND e.email = 'teste.auditoria@example.com';
-- Resultado encontrado (MySQL 8.4):
-- idResponsavel | email | tipo | data_cadastro
-- 7 | teste.auditoria@example.com | Pessoal | 2027-03-01
-- Análise: e-mail localizado e sem dependências próprias.

-- D3 - O espaço de teste também precisa sair da base. O INNER JOIN
-- confirma se ele pertence ao titular fictício, e COUNT verifica se
-- há sepultamentos vinculados. Um sepultamento poderia ter uma exumação
-- associada; por isso, se houver algum, não se deve apagar o jazigo.
SELECT j.id_jazigo, j.codigo_localizacao, j.Responsavel_idResponsavel,
       (SELECT COUNT(*) FROM Sepultamento s WHERE s.Jazigo_id_jazigo = j.id_jazigo) AS sepultamentos
FROM Jazigo j
INNER JOIN Responsavel r ON r.idResponsavel = j.Responsavel_idResponsavel
WHERE j.codigo_localizacao = 'TESTE-AUDITORIA' AND r.cpf = '000.000.000-99';
-- Resultado encontrado (MySQL 8.4):
-- id_jazigo | codigo_localizacao | Responsavel_idResponsavel | sepultamentos
-- 8 | TESTE-AUDITORIA | 7 | 0
-- Análise: não há sepultamentos vinculados ao jazigo de teste.
-- A ordem de exclusão fica D2 (e-mail), D3 (jazigo) e D1 (responsável).

-- RELATÓRIOS GERENCIAIS
-- Após os cenários 7 e 8 do DML, a gestão precisa analisar o histórico
-- financeiro e a utilização dos espaços. As consultas abaixo servem
-- como apoio à tomada de decisão. Os dados e resultados são fictícios.

-- 3.1 - Relatório de cruzamento completo (INNER JOIN + ORDER BY)
-- Pergunta: Quais serviços foram cobrados de cada responsável?
-- Os atendimentos podem envolver vários serviços, mas o nome do titular
-- está em Responsavel, a situação do pagamento está em Cobranca e o
-- nome do serviço está em TipoServico. ItemCobranca liga os dois lados.
-- O INNER JOIN reúne apenas os registros que têm correspondência nessas
-- quatro tabelas, pois o objetivo é detalhar itens de cobranças existentes.
-- Cada linha representa um item, não uma cobrança inteira. O subtotal
-- multiplica a quantidade pelo preço praticado, preservando o valor
-- original mesmo se o catálogo de serviços sofrer reajustes.
-- O ORDER BY prioriza os atendimentos mais recentes e, na mesma data,
-- os itens de maior valor. Assim, a administração consegue conferir
-- o detalhamento das cobranças e acompanhar os serviços contratados.
SELECT c.idCobranca, c.data_emissao, r.nome AS responsavel,
       s.descricao AS servico, i.quantidade, i.precoPraticado,
       i.quantidade * i.precoPraticado AS subtotal,
       c.status_pagamento, c.forma_pagamento
FROM Cobranca c
INNER JOIN Responsavel r ON r.idResponsavel = c.Responsavel_idResponsavel
INNER JOIN ItemCobranca i ON i.idCobranca = c.idCobranca
INNER JOIN TipoServico s ON s.idServico = i.idServico
ORDER BY c.data_emissao DESC, subtotal DESC, c.idCobranca, s.idServico;
-- Resultado encontrado (MySQL 8.4):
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
-- Análise: os três itens da cobrança de André somam R$ 530,00 e estão
-- pendentes. Esse detalhamento ajuda a secretaria a identificar os
-- serviços que compõem o valor ainda a receber.

-- 3.2 - Relatório de ociosidade (LEFT JOIN + IS NULL)
-- Pergunta: Quais jazigos nunca receberam um sepultamento?
-- A administração precisa identificar os espaços concedidos que ainda
-- não tiveram utilização. A consulta parte de Jazigo e traz o titular
-- em Responsavel e as operações da tabela Sepultamento.
-- O LEFT JOIN mantém os jazigos mesmo sem movimentação correspondente;
-- com INNER JOIN eles desapareceriam justamente por não ter sepultamentos.
-- Quando s.id_sepultamento é NULL, não existe sepultamento naquele jazigo.
-- Isso não significa apenas que está vazio agora: um espaço com exumação
-- anterior tem histórico e não entra neste relatório.
-- O ORDER BY organiza por nome do responsável e localização, facilitando
-- a consulta da secretaria e o acompanhamento dos espaços sem uso.
SELECT j.id_jazigo, r.nome AS responsavel, j.codigo_localizacao,
       j.capacidade_maxima, j.status_ocupacao
FROM Jazigo j
LEFT JOIN Responsavel r ON r.idResponsavel = j.Responsavel_idResponsavel
LEFT JOIN Sepultamento s ON s.Jazigo_id_jazigo = j.id_jazigo
WHERE s.id_sepultamento IS NULL
ORDER BY r.nome, j.codigo_localizacao;
-- Resultado encontrado (MySQL 8.4):
-- id_jazigo | responsavel | codigo_localizacao | capacidade_maxima | status_ocupacao
-- 7 | Helena Duarte | Setor C, Quadra 3, Nº 07 | 3 | Disponivel
-- Análise: o jazigo 07 possui capacidade para três pessoas e nunca foi
-- utilizado. Ele está vinculado à família Duarte, portanto a gestão
-- pode acompanhar a utilização sem tratá-lo como espaço sem titular.

-- 3.3 - Relatório de indicadores (INNER JOIN + GROUP BY)
-- Pergunta: Quais serviços geraram mais receita efetivamente recebida?
-- A tesouraria precisa saber quais serviços contribuíram mais para o
-- caixa. O INNER JOIN relaciona TipoServico, ItemCobranca e Cobranca para
-- obter os serviços que de fato foram cobrados e sua situação financeira.
-- O WHERE considera somente cobranças pagas: valores pendentes ainda
-- não entraram no caixa. GROUP BY reúne os itens de um mesmo serviço.
-- COUNT DISTINCT conta quantas cobranças pagas contêm o serviço, sem
-- contar uma mesma cobrança duas vezes dentro daquele grupo.
-- SUM(quantidade) totaliza as unidades, e SUM(quantidade * precoPraticado)
-- calcula a receita dos itens daquele serviço, não o total da cobrança
-- inteira. Isso evita atribuir ao serviço valores de outros itens.
-- ORDER BY receita_recebida DESC mostra primeiro o maior indicador,
-- ajudando a gestão a avaliar a demanda e a contribuição de cada
-- serviço ao caixa para planejar recursos e manutenção.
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
-- Resultado encontrado (MySQL 8.4):
-- codigo | descricao | cobrancas_pagas | quantidade_servicos | receita_recebida
-- EXUMACAO | Serviço de exumação | 5 | 5 | 1500.00
-- SEPULTAMENTO | Serviço de sepultamento | 1 | 1 | 250.00
-- LIMPEZA | Limpeza do jazigo | 3 | 3 | 240.00
-- TRANSFERENCIA | Transferência para ossuário externo | 2 | 2 | 200.00
-- MANUTENCAO | Manutenção anual do jazigo | 1 | 1 | 120.00
-- Análise: na base fictícia, a exumação lidera a receita recebida com
-- R$ 1.500,00 em cinco cobranças pagas. O serviço de limpeza aparece
-- em três cobranças pagas e gerou R$ 240,00. Esses valores ajudam a
-- comparar o desempenho dos serviços, sem incluir pagamentos pendentes.
