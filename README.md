# Sistema de Gestão de Cemitério

Projeto desenvolvido na disciplina de Banco de Dados do curso de Tecnologia em Sistemas para Internet (IFRN – Campus Canguaretama).

## Contexto

O sistema foi pensado para auxiliar a administração de um cemitério no controle dos seus espaços, dos registros de sepultamento e exumação e das cobranças feitas às famílias. O cemitério é organizado em setores e quadras, onde cada jazigo possui uma localização única, capacidade máxima e situação de ocupação.

Cada jazigo está associado a um responsável, que pode ter mais de um espaço e cadastrar vários e-mails para receber avisos. Nos atendimentos, a administração precisa registrar os dados do falecido e sua certidão de óbito, identificar o local de sepultamento e manter o histórico caso ocorra uma exumação. Também é necessário registrar os serviços contratados e acompanhar o pagamento das cobranças.

- **Cadastro de responsáveis:** identificação do titular, dados de contato e conferência cadastral.
- **Gestão de jazigos:** localização, capacidade, situação de ocupação e manutenção.
- **Sepultamentos e exumações:** registro dos eventos, certidões e autorizações, mantendo o histórico.
- **Gestão financeira:** serviços contratados, valores, vencimentos, situação e forma de pagamento.
- **Auditoria e relatórios:** correção de dados, remoção de cadastros de teste e consultas para ajudar nas decisões da administração.

## Regras de negócio

- Um responsável pode possuir vários jazigos e receber várias cobranças; cada jazigo e cada cobrança estão vinculados a um único titular.
- Um jazigo pode receber vários sepultamentos ao longo do tempo, respeitando sua capacidade e situação de ocupação.
- Um sepultamento está associado a um falecido com certidão de óbito e pode gerar, no máximo, uma exumação autorizada.
- Uma cobrança pode incluir vários serviços, e cada serviço pode aparecer em várias cobranças. A tabela ItemCobranca guarda a quantidade e o preço praticado no atendimento.
- O controle da lotação, o prazo legal da exumação e a conferência dos valores das cobranças dependem da lógica das operações, além das restrições do banco.

## Diagrama entidade e relacionamento

```mermaid
erDiagram
    Responsavel ||--o{ Jazigo : possui
    Responsavel ||--o{ Cobranca : recebe
    Responsavel ||--o{ ResponsavelEmail : tem
    Jazigo ||--o{ Sepultamento : recebe
    Falecido ||--o| Sepultamento : possui
    Sepultamento ||--o| Exumacao : pode_gerar
    Cobranca ||--o{ ItemCobranca : tem
    TipoServico ||--o{ ItemCobranca : aparece_em
```

A tabela ItemCobranca representa a relação N:N entre cobranças e serviços. Os demais relacionamentos são 1:N ou 1:0..1, conforme indicado no diagrama.

## Diagrama relacional

O modelo abaixo apresenta as nove tabelas com seus campos, chaves e as alterações realizadas após a auditoria. PK identifica a chave primária, FK indica uma referência a outra tabela e UK indica um atributo único.

```mermaid
erDiagram
    Responsavel ||--o{ Jazigo : possui
    Responsavel ||--o{ Cobranca : recebe
    Responsavel ||--o{ ResponsavelEmail : tem
    Jazigo ||--o{ Sepultamento : recebe
    Falecido ||--o| Sepultamento : possui
    Sepultamento ||--o| Exumacao : pode_gerar
    Cobranca ||--o{ ItemCobranca : tem
    TipoServico ||--o{ ItemCobranca : aparece_em

    Responsavel {
        int idResponsavel PK
        varchar nome
        varchar cpf UK
        varchar telefone
        varchar endereco "350 caracteres"
        tinyint cadastro_conferido
    }
    Jazigo {
        int id_jazigo PK
        varchar codigo_localizacao UK
        varchar tipo_estrutura
        int capacidade_maxima
        varchar status_ocupacao
        int Responsavel_idResponsavel FK
    }
    Falecido {
        int idFalecido PK
        varchar nome
        varchar cpf
        date data_nascimento
        date data_falecimento
        varchar num_certidao_obito UK
    }
    Sepultamento {
        int id_sepultamento PK
        date data_sepultamento
        time horario
        varchar observacoes
        int Jazigo_id_jazigo FK
        int Falecido_idFalecido FK,UK
    }
    Exumacao {
        int idExumacao PK
        date data_exumacao
        varchar motivo
        varchar autorizacao_legal UK
        int Sepultamento_id_sepultamento FK,UK
    }
    Cobranca {
        int idCobranca PK
        decimal valor
        date data_emissao
        date data_vencimento
        date data_pagamento
        varchar status_pagamento
        varchar forma_pagamento
        int Responsavel_idResponsavel FK
    }
    ResponsavelEmail {
        int idResponsavel PK,FK
        varchar email PK
        varchar tipo
        date data_cadastro
    }
    TipoServico {
        int idServico PK
        varchar codigo UK
        varchar descricao
        decimal valor_referencia
    }
    ItemCobranca {
        int idCobranca PK,FK
        int idServico PK,FK
        int quantidade
        decimal precoPraticado
    }
```

## Scripts SQL

- [script-ddl.sql](script-ddl.sql) – criação das tabelas, chaves, restrições e evolução da estrutura.
- [script-dml.sql](script-dml.sql) – povoamento fictício, atualização cadastral e expurgo dos registros inválidos.
- [script-dql.sql](script-dql.sql) – consultas de investigação antes das alterações e relatórios gerenciais após a auditoria.

Os comentários dos scripts descrevem o contexto das operações e as decisões do minimundo. As investigações do DQL devem ser feitas antes dos cenários de atualização e exclusão no DML. O DROP inicial do DDL é destinado apenas à recriação de uma base de teste.
