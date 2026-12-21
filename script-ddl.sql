-- Estrutura do banco de dados do sistema de gestão de cemitério (DDL).
-- A administração precisa guardar os responsáveis, os jazigos, os registros
-- de sepultamento, as exumações e as cobranças de forma relacionada.
-- Começo pelas tabelas que não dependem de outras, para que as chaves
-- estrangeiras encontrem suas tabelas de referência quando forem criadas.
-- ATENÇÃO: o DROP recria somente cemiterio_atividade e apaga seus dados.
-- Ele serve para montar uma base fictícia do zero, nunca para atualizar
-- uma base já povoada. Nesse caso, aplicar somente os ALTER TABLE do final.
DROP DATABASE IF EXISTS cemiterio_atividade;
CREATE DATABASE cemiterio_atividade CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE cemiterio_atividade;

-- Um responsável é a pessoa que responde pelo jazigo e pelos serviços
-- contratados. CPF UNIQUE impede a duplicação do mesmo titular.
-- AUTO_INCREMENT gera a chave primária sem depender do nome, que pode
-- ser igual ao de outra pessoa. Um responsável pode ter vários jazigos.
CREATE TABLE Responsavel (
    idResponsavel INT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(150) NOT NULL,
    cpf VARCHAR(14) NOT NULL UNIQUE,
    telefone VARCHAR(20),
    endereco VARCHAR(255)
) ENGINE=InnoDB;

-- Cada jazigo tem um código único de localização, capacidade e titular.
-- A chave estrangeira fica em Jazigo porque um responsável pode possuir
-- vários jazigos (1:N), mas cada jazigo tem somente um responsável.
-- O CHECK impede capacidades inválidas e restringe as situações possíveis.
-- Manutenção significa que o espaço não deve receber novos sepultamentos,
-- mesmo se ainda houver capacidade física disponível.
CREATE TABLE Jazigo (
    id_jazigo INT AUTO_INCREMENT PRIMARY KEY,
    codigo_localizacao VARCHAR(100) NOT NULL UNIQUE,
    tipo_estrutura VARCHAR(100) NOT NULL,
    capacidade_maxima INT NOT NULL,
    status_ocupacao VARCHAR(30) NOT NULL DEFAULT 'Disponivel',
    Responsavel_idResponsavel INT NOT NULL,
    CONSTRAINT ck_jazigo_capacidade CHECK (capacidade_maxima > 0),
    CONSTRAINT ck_jazigo_status CHECK (status_ocupacao IN ('Disponivel', 'Ocupado', 'Manutencao')),
    CONSTRAINT fk_jazigo_responsavel FOREIGN KEY (Responsavel_idResponsavel)
        REFERENCES Responsavel(idResponsavel)
) ENGINE=InnoDB;

-- Para registrar um falecimento, a administração precisa identificar a
-- pessoa e a certidão de óbito. NOT NULL e UNIQUE tornam a certidão
-- obrigatória e evitam que ela seja cadastrada duas vezes.
-- O CHECK impede uma data de nascimento posterior ao falecimento.
CREATE TABLE Falecido (
    idFalecido INT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(150) NOT NULL,
    cpf VARCHAR(14),
    data_nascimento DATE,
    data_falecimento DATE NOT NULL,
    num_certidao_obito VARCHAR(50) NOT NULL UNIQUE,
    CONSTRAINT ck_falecido_datas CHECK (data_nascimento IS NULL OR data_nascimento <= data_falecimento)
) ENGINE=InnoDB;

-- O sepultamento registra quando e onde ocorreu a operação.
-- A FK do jazigo permite recuperar o local e o responsável; a FK do
-- falecido liga o evento à certidão. UNIQUE na segunda FK garante que
-- um falecido tenha no máximo um sepultamento neste minimundo.
-- Um jazigo pode receber vários sepultamentos ao longo dos anos.
CREATE TABLE Sepultamento (
    id_sepultamento INT AUTO_INCREMENT PRIMARY KEY,
    data_sepultamento DATE NOT NULL,
    horario TIME,
    observacoes VARCHAR(255),
    Jazigo_id_jazigo INT NOT NULL,
    Falecido_idFalecido INT NOT NULL UNIQUE,
    CONSTRAINT fk_sepultamento_jazigo FOREIGN KEY (Jazigo_id_jazigo)
        REFERENCES Jazigo(id_jazigo),
    CONSTRAINT fk_sepultamento_falecido FOREIGN KEY (Falecido_idFalecido)
        REFERENCES Falecido(idFalecido)
) ENGINE=InnoDB;

-- A exumação não substitui nem apaga o sepultamento original: cria um
-- novo registro ligado a ele, preservando o histórico da ocupação.
-- A autorização é obrigatória. UNIQUE na FK impede duas exumações
-- para o mesmo sepultamento; a relação é de um para zero ou um.
CREATE TABLE Exumacao (
    idExumacao INT AUTO_INCREMENT PRIMARY KEY,
    data_exumacao DATE NOT NULL,
    motivo VARCHAR(255),
    autorizacao_legal VARCHAR(50) NOT NULL UNIQUE,
    Sepultamento_id_sepultamento INT NOT NULL UNIQUE,
    CONSTRAINT fk_exumacao_sepultamento FOREIGN KEY (Sepultamento_id_sepultamento)
        REFERENCES Sepultamento(id_sepultamento)
) ENGINE=InnoDB;

-- A cobrança guarda o valor total e o estado financeiro de um atendimento.
-- O vínculo com Responsavel identifica quem deve pagar. DECIMAL evita
-- imprecisão de ponto flutuante em valores monetários.
-- As restrições conferem valores, datas e coerência entre pagamento e
-- status: uma cobrança paga precisa ter data de pagamento; uma pendente
-- ou atrasada ainda não pode ter essa data preenchida.
CREATE TABLE Cobranca (
    idCobranca INT AUTO_INCREMENT PRIMARY KEY,
    valor DECIMAL(10,2) NOT NULL,
    data_emissao DATE NOT NULL,
    data_vencimento DATE NOT NULL,
    data_pagamento DATE,
    status_pagamento VARCHAR(30) NOT NULL DEFAULT 'Pendente',
    Responsavel_idResponsavel INT NOT NULL,
    CONSTRAINT ck_cobranca_valor CHECK (valor >= 0),
    CONSTRAINT ck_cobranca_vencimento CHECK (data_vencimento >= data_emissao),
    CONSTRAINT ck_cobranca_pagamento CHECK (data_pagamento IS NULL OR data_pagamento >= data_emissao),
    CONSTRAINT ck_cobranca_status CHECK (
        (status_pagamento = 'Pago' AND data_pagamento IS NOT NULL)
        OR (status_pagamento IN ('Pendente', 'Atrasado') AND data_pagamento IS NULL)
    ),
    CONSTRAINT fk_cobranca_responsavel FOREIGN KEY (Responsavel_idResponsavel)
        REFERENCES Responsavel(idResponsavel)
) ENGINE=InnoDB;

-- Um titular pode informar mais de um e-mail para avisos administrativos.
-- Guardar os endereços em uma tabela separada evita repetir os dados do
-- responsável ou criar uma coluna para cada novo contato.
-- A PK composta (idResponsavel, email) impede e-mails repetidos para
-- o mesmo titular, e a FK garante que ele exista.
CREATE TABLE ResponsavelEmail (
    idResponsavel INT NOT NULL,
    email VARCHAR(100) NOT NULL,
    tipo VARCHAR(20) NOT NULL DEFAULT 'Pessoal',
    data_cadastro DATE NOT NULL,
    PRIMARY KEY (idResponsavel, email),
    CONSTRAINT ck_email_tipo CHECK (tipo IN ('Pessoal', 'Trabalho')),
    CONSTRAINT fk_email_responsavel FOREIGN KEY (idResponsavel)
        REFERENCES Responsavel(idResponsavel)
) ENGINE=InnoDB;

-- Catálogo dos serviços oferecidos pelo cemitério. O código único
-- facilita encontrar um serviço sem depender do seu ID.
-- O valor de referência serve para novas cobranças e pode mudar no futuro.
CREATE TABLE TipoServico (
    idServico INT AUTO_INCREMENT PRIMARY KEY,
    codigo VARCHAR(35) NOT NULL UNIQUE,
    descricao VARCHAR(120) NOT NULL,
    valor_referencia DECIMAL(10,2) NOT NULL,
    CONSTRAINT ck_servico_valor CHECK (valor_referencia >= 0)
) ENGINE=InnoDB;

-- Uma cobrança pode reunir limpeza, manutenção e outros serviços,
-- e o mesmo serviço pode aparecer em diversas cobranças (N:N).
-- ItemCobranca registra essa ligação por duas FKs e uma PK composta.
-- A quantidade e o preço praticado pertencem ao item, não ao catálogo:
-- assim, se o preço de referência mudar, o valor cobrado no passado
-- continua preservado. CHECK impede quantidades e preços inválidos.
CREATE TABLE ItemCobranca (
    idCobranca INT NOT NULL,
    idServico INT NOT NULL,
    quantidade INT NOT NULL,
    precoPraticado DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (idCobranca, idServico),
    CONSTRAINT ck_item_quantidade CHECK (quantidade > 0),
    CONSTRAINT ck_item_preco CHECK (precoPraticado >= 0),
    CONSTRAINT fk_item_cobranca FOREIGN KEY (idCobranca)
        REFERENCES Cobranca(idCobranca),
    CONSTRAINT fk_item_servico FOREIGN KEY (idServico)
        REFERENCES TipoServico(idServico)
) ENGINE=InnoDB;

-- As condições que envolvem várias tabelas, como conferir a ocupação
-- antes de um sepultamento, verificar o prazo de exumação e calcular
-- o total de uma cobrança, ainda dependem da lógica das operações.
-- As FKs garantem os vínculos, mas sozinhas não verificam essas regras.

-- ETAPA 1 - Evolucao da estrutura depois do lancamento
-- Em producao, executar somente os ALTER TABLE abaixo. O DROP do inicio
-- pertence a montagem da base de teste e apaga o historico se rodado novamente.

-- Após algum tempo de funcionamento, a administração percebeu que não
-- conseguia distinguir os cadastros confirmados pelas famílias dos que
-- ainda precisavam ser revisados. Por isso foi criada cadastro_conferido.
-- NOT NULL garante uma situação para todo titular; DEFAULT 0 evita
-- marcar cadastros antigos como conferidos sem uma verificação real.
-- O CHECK limita a escolha a 0 (não conferido) ou 1 (conferido).
ALTER TABLE Responsavel
    ADD COLUMN cadastro_conferido TINYINT NOT NULL DEFAULT 0,
    ADD CONSTRAINT ck_responsavel_conferido CHECK (cadastro_conferido IN (0, 1));

-- Durante a revisão também foi identificada a necessidade de registrar
-- complementos e pontos de referência em endereços mais extensos.
-- MODIFY COLUMN amplia o VARCHAR de 255 para 350 caracteres, mantendo
-- os dados existentes e permitindo endereços mais completos.
ALTER TABLE Responsavel MODIFY COLUMN endereco VARCHAR(350);

-- A tesouraria passou a precisar da forma de pagamento para conferir
-- os comprovantes e identificar como o dinheiro entrou no caixa.
-- Como a informação não existia antes, o DEFAULT 'Nao informado'
-- mantém as cobranças antigas sem inventar dados. NOT NULL e CHECK
-- garantem o preenchimento e restringem as opções conhecidas.
ALTER TABLE Cobranca
    ADD COLUMN forma_pagamento VARCHAR(20) NOT NULL DEFAULT 'Nao informado',
    ADD CONSTRAINT ck_cobranca_forma CHECK
        (forma_pagamento IN ('Nao informado', 'PIX', 'Dinheiro', 'Cartao'));
