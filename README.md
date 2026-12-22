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
---
config:
  theme: base
  themeVariables:
    lineColor: '#71867B'
    edgeLabelBackground: '#F4F3EE'
    fontFamily: 'Arial, sans-serif'
    fontSize: '15px'
  flowchart:
    curve: linear
    nodeSpacing: 32
    rankSpacing: 38
---
flowchart TB
    R["Responsável"]:::cadastro
    EM["E-mail do responsável"]:::cadastro
    J["Jazigo"]:::operacao
    F["Falecido"]:::operacao
    S["Sepultamento"]:::operacao
    E["Exumação"]:::operacao
    C["Cobrança"]:::financeiro
    I["Item da cobrança"]:::financeiro
    TS["Tipo de serviço"]:::financeiro
    R ---|1| TEM{"tem"}:::relacao ---|"0..N"| EM
    R ---|1| POSSUI{"possui"}:::relacao ---|"0..N"| J
    R ---|1| COBRA{"recebe"}:::relacao ---|"0..N"| C
    J ---|1| OCUPA{"recebe"}:::relacao ---|"0..N"| S
    F ---|1| REG{"possui"}:::relacao ---|"0..1"| S
    S ---|1| EX{"pode gerar"}:::relacao ---|"0..1"| E
    C ---|1| CONTEM{"contém"}:::relacao ---|"0..N"| I
    TS ---|1| CLASSIFICA{"identifica"}:::relacao ---|"0..N"| I
    classDef cadastro fill:#E0EDE7,stroke:#2D6052,color:#20483D,stroke-width:2px
    classDef operacao fill:#E4ECF0,stroke:#385C71,color:#29495C,stroke-width:2px
    classDef financeiro fill:#F1E7DB,stroke:#986840,color:#694322,stroke-width:2px
    classDef relacao fill:#F4F3EE,stroke:#71867B,color:#243A36,stroke-width:1.5px
```

As cores identificam as áreas de cadastro (verde), operações (azul) e financeiro (marrom). A cardinalidade 0..N indica zero ou vários registros; 0..1 indica zero ou um.

A tabela ItemCobranca representa a relação N:N entre cobranças e serviços. Os demais relacionamentos são 1:N ou 1:0..1, conforme indicado no diagrama.

## Diagrama relacional

O modelo abaixo apresenta as nove tabelas com seus campos, chaves e as alterações realizadas após a auditoria. PK identifica a chave primária, FK indica uma referência a outra tabela e UK indica um atributo único.

```mermaid
---
config:
  theme: base
  themeVariables:
    primaryColor: '#E0EDE7'
    primaryTextColor: '#243A36'
    primaryBorderColor: '#2D6052'
    lineColor: '#627C71'
    tertiaryColor: '#F4F3EE'
    fontFamily: 'Arial, sans-serif'
    fontSize: '14px'
---
erDiagram
    direction TB
    Responsavel ||--o{ ResponsavelEmail : tem
    Responsavel ||--o{ Jazigo : possui
    Responsavel ||--o{ Cobranca : recebe
    Jazigo ||--o{ Sepultamento : recebe
    Falecido ||--o| Sepultamento : possui
    Sepultamento ||--o| Exumacao : gera
    Cobranca ||--o{ ItemCobranca : contem
    TipoServico ||--o{ ItemCobranca : identifica

    Responsavel {
        INT idResponsavel PK
        VARCHAR(150) nome
        VARCHAR(14) cpf UK
        VARCHAR(20) telefone
        VARCHAR(350) endereco
        TINYINT cadastro_conferido
    }
    ResponsavelEmail {
        INT idResponsavel PK,FK
        VARCHAR(100) email PK
        VARCHAR(20) tipo
        DATE data_cadastro
    }
    Jazigo {
        INT id_jazigo PK
        VARCHAR(100) codigo_localizacao UK
        VARCHAR(100) tipo_estrutura
        INT capacidade_maxima
        VARCHAR(30) status_ocupacao
        INT Responsavel_idResponsavel FK
    }
    Falecido {
        INT idFalecido PK
        VARCHAR(150) nome
        VARCHAR(14) cpf
        DATE data_nascimento
        DATE data_falecimento
        VARCHAR(50) num_certidao_obito UK
    }
    Sepultamento {
        INT id_sepultamento PK
        DATE data_sepultamento
        TIME horario
        VARCHAR(255) observacoes
        INT Jazigo_id_jazigo FK
        INT Falecido_idFalecido FK,UK
    }
    Exumacao {
        INT idExumacao PK
        DATE data_exumacao
        VARCHAR(255) motivo
        VARCHAR(50) autorizacao_legal UK
        INT Sepultamento_id_sepultamento FK,UK
    }
    Cobranca {
        INT idCobranca PK
        DECIMAL(10,2) valor
        DATE data_emissao
        DATE data_vencimento
        DATE data_pagamento
        VARCHAR(30) status_pagamento
        INT Responsavel_idResponsavel FK
        VARCHAR(20) forma_pagamento
    }
    TipoServico {
        INT idServico PK
        VARCHAR(35) codigo UK
        VARCHAR(120) descricao
        DECIMAL(10,2) valor_referencia
    }
    ItemCobranca {
        INT idCobranca PK,FK
        INT idServico PK,FK
        INT quantidade
        DECIMAL(10,2) precoPraticado
    }
    classDef cadastro fill:#E0EDE7,stroke:#2D6052,color:#20483D,stroke-width:2px
    classDef operacao fill:#E4ECF0,stroke:#385C71,color:#29495C,stroke-width:2px
    classDef financeiro fill:#F1E7DB,stroke:#986840,color:#694322,stroke-width:2px
    class Responsavel,ResponsavelEmail cadastro
    class Jazigo,Falecido,Sepultamento,Exumacao operacao
    class Cobranca,TipoServico,ItemCobranca financeiro
```

## Scripts SQL

- [script-ddl.sql](script-ddl.sql) – criação das tabelas, chaves, restrições e evolução da estrutura.
- [script-dml.sql](script-dml.sql) – povoamento fictício, atualização cadastral e expurgo dos registros inválidos.
- [script-dql.sql](script-dql.sql) – consultas de investigação antes das alterações e relatórios gerenciais após a auditoria.

Os comentários dos scripts descrevem o contexto das operações e as decisões do minimundo. As investigações do DQL devem ser feitas antes dos cenários de atualização e exclusão no DML. O DROP inicial do DDL é destinado apenas à recriação de uma base de teste.
