# Sistema de Gestão de Cemitério

Repositório criado para a disciplina de Banco de Dados. O projeto consiste no modelagem e implementação do banco de dados para um sistema de administração de cemitério.

## Mini-Mundo

O sistema tem como objetivo controlar o espaço físico do cemitério, os registros de sepultamentos e o cadastro dos responsáveis por cada jazigo.

O cemitério é organizado em setores e quadras, onde ficam localizados os jazigos. Cada jazigo possui um código de identificação, o tipo de estrutura (gaveta, ossuário, jazigo da família) e uma capacidade máxima de pessoas.

Para utilizar um jazigo, é necessário cadastrar um responsável (titular), com nome, CPF e dados de contato. Esse responsável fica vinculado ao jazigo e responde pelo pagamento das taxas de manutenção e dos serviços. Ele pode cadastrar mais de um e-mail, indicando o tipo e a data de cadastro.

Quando ocorre um óbito, os dados do falecido (nome, CPF, data do óbito e número da certidão) são cadastrados para registrar o sepultamento em um jazigo com espaço disponível. O sistema também mantém o histórico de exumações e controla o vencimento das cobranças dos responsáveis.

A administração mantém um cadastro dos tipos de serviço (manutenção, limpeza, sepultamento, exumação e transferência). Uma cobrança pode incluir vários serviços, com suas quantidades e preços. O mesmo serviço pode aparecer em várias cobranças.

## Regras de Negócio

* Um responsável pode ter uma ou mais concessões de jazigos.
* Um jazigo só pode receber um novo sepultamento se não tiver atingido a capacidade máxima de gavetas ocupadas.
* O registro de sepultamento exige obrigatoriamente a inclusão do número da certidão de óbito.
* A exumação só pode ser agendada após o término do prazo legal mínimo contado a partir da data do sepultamento.

* Cada sepultamento está vinculado a um falecido e pode gerar no máximo uma exumação.
* Uma cobrança tem um responsável e pode ter vários serviços. A tabela ItemCobranca guarda a quantidade e o preço praticado.
* A ocupação e a liberação de vagas precisam acompanhar os sepultamentos e as exumações. O prazo legal e a conferência de vagas ainda dependem da lógica do sistema.

## Atividade de relacionamentos em SQL (etapa anterior)

Fiz uma versao do banco com as tabelas e chaves organizadas para a atividade de relacionamentos 1:N e N:N.

Arquivos usados nesta atividade:

- [atividade_relacionamentos.sql](atividades-anteriores/atividade_relacionamentos.sql): cria o banco todo, com as 9 tabelas e suas chaves.
- [MER.md](modelagem/MER.md): diagrama atualizado e explicacao das relacoes.
- [testar_relacionamentos.sql](atividades-anteriores/testar_relacionamentos.sql): alguns INSERTs e SELECTs para conferir as ligacoes.

## Implementação SQL - DDL e DML

Separei o script de criação do banco do script que insere os dados. Mantive as tabelas anteriores e acrescentei os campos que faltavam.

- [Modelo conceitual (MER)](modelagem/MER.md)
- [Modelo relacional](modelagem/modelo-relacional.md)
- [script-ddl.sql](modelagem/script-ddl.sql) - criação das nove tabelas, chaves e restrições.
- [script-dml.sql](modelagem/script-dml.sql) - cinco cenários que contam a história das operações do cemitério.
- [script-dql.sql](modelagem/script-dql.sql) - consultas para conferir os registros e os relacionamentos.

## Como executar no MySQL Workbench

Use o MySQL 8.0.16 ou superior, com uma conexão de teste e permissão para criar bancos.

1. Se a base anterior já estiver povoada, execute apenas os ALTER TABLE no fim do `script-ddl.sql` e o cenário 6 do `script-dml.sql`. Para montar uma base descartável do zero, execute o DDL até antes da ETAPA 1, o DML até antes do cenário 6, depois os ALTER TABLE e o cenário 6.
2. Selecione o schema `cemiterio_atividade` e execute as investigações U1–U8 e D1–D3 do `script-dql.sql`. Compare os IDs, os valores anteriores e as dependências com os comentários. Se estiverem diferentes, não execute o saneamento sem ajustar as chaves.
3. Execute o cenário 7 do DML (oito UPDATEs). Repita D1–D3 antes de executar o cenário 8 (três DELETEs, filhos antes do pai).
4. Execute os três relatórios gerenciais no fim do DQL e `modelagem/validar_integridade.sql` para conferir a integridade. Não rode o DML todo de uma vez, pois a investigação deve ocorrer antes das mudanças.

**Atenção:** o DDL recria o banco `cemiterio_atividade` e apaga os dados anteriores desse banco. Use somente em ambiente de teste. Para repetir o povoamento, execute novamente o DDL antes do DML.

Os scripts SQL das atividades anteriores foram separados na pasta [atividades-anteriores](atividades-anteriores/), para preservar o histórico. Os diagramas e os scripts da etapa atual permanecem na pasta `modelagem`. Não é necessário executar todos eles junto com o DDL e DML atuais. Os [resultados da atividade](resultados/README.md) mostram os valores esperados. A validação confere inconsistências nos dados; ela não substitui as regras de negócio que ainda precisam ser implementadas no sistema, como o prazo legal de exumação.

## Testes automáticos

O GitHub Actions executa os scripts atuais em um MySQL 8.4 isolado, confere as quantidades esperadas de registros e verifica se as consultas de integridade retornam zero problemas. Não usa o banco local nem dados reais.

## Evolução e auditoria do banco

A nova etapa acrescenta ALTER TABLE ao fim do DDL e investigações ao DQL (antes chamado consultas.sql). Os registros inválidos são fictícios, criados somente para simular a auditoria. A execução completa do DDL é exclusiva do ambiente de teste; para evoluir a base existente, rode apenas os novos ALTER TABLE. Execute o cenário 6 do DML uma vez e depois as investigações do DQL antes de qualquer saneamento. Os resultados anteriores às alterações estão documentados no próprio script, com o [log do teste no MySQL 8.4](https://github.com/vicccviccc/drawBD/actions/runs/47118366186). Os três registros inválidos são removidos no cenário 8, depois de verificar as FKs. Os relatórios usam a base já saneada.

Os resultados dos relatórios estão abaixo de cada SELECT no DQL e foram copiados do [teste de saneamento e relatórios](https://github.com/vicccviccc/drawBD/actions/runs/47118855579). O teste conferiu 3 cadastros revisados, 3 formas de pagamento informadas, 2 jazigos em manutenção e a ausência dos 3 registros inválidos. A receita recebida não inclui cobranças pendentes. As vagas físicas dos jazigos em manutenção não devem ser oferecidas para novos sepultamentos.
