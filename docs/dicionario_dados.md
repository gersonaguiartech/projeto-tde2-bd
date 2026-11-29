# Dicionário de Dados — Oficina Mecânica

Todas as tabelas: engine InnoDB, charset utf8mb4, PK `id` (INT UNSIGNED AUTO_INCREMENT), exceto tabelas associativas (PK composta).
**3FN:** cada tabela descreve uma única entidade e todos os atributos não-chave dependem só da chave.

| Tabela | Descrição / justificativa 3FN | Colunas principais (tipo) | Restrições e regras de negócio | ON DELETE (justificativa) |
|---|---|---|---|---|
| `cliente` | Pessoa dona de veículos; dados pessoais dependem só do cliente. | nome VARCHAR(100), cpf CHAR(11), telefone VARCHAR(15), email VARCHAR(100), data_cadastro DATE | cpf e email UNIQUE; nome/cpf/telefone NOT NULL; data_cadastro DEFAULT hoje | — |
| `modelo` | Marca/modelo separados do veículo para não repetir texto (evita dependência transitiva). | marca, nome VARCHAR(50) | UNIQUE (marca, nome) | — |
| `veiculo` | Carro de um cliente; ano/cor/placa dependem só do veículo. | cliente_id, modelo_id, placa CHAR(7), ano SMALLINT, cor | placa UNIQUE; CHECK ano 1950–2100 | `cliente`: RESTRICT (não perder histórico); `modelo`: RESTRICT |
| `especialidade` | Área técnica; evita repetir texto em `mecanico`. | nome VARCHAR(50) | nome UNIQUE | — |
| `mecanico` | Funcionário que executa OS. | especialidade_id, nome, cpf, salario DECIMAL(10,2), ativo BOOL, data_admissao | cpf UNIQUE; CHECK salario > 0 | `especialidade`: RESTRICT |
| `servico` | Catálogo de mão de obra com preço base. | descricao, preco_base DECIMAL(10,2), horas_estimadas DECIMAL(4,1) | descricao UNIQUE; CHECK preço > 0, horas > 0 | — |
| `peca` | Item de estoque. | sku, nome, preco_unitario DECIMAL(10,2), estoque INT, estoque_minimo INT | sku UNIQUE; CHECK preço > 0, estoque >= 0 | — |
| `ordem_servico` | Atendimento a um veículo por um mecânico. | veiculo_id, mecanico_id, data_abertura DATETIME, data_conclusao, status ENUM, valor_total DECIMAL(10,2) | CHECK conclusão >= abertura; CHECK valor >= 0; trigger bloqueia reabertura | `veiculo`/`mecanico`: RESTRICT |
| `os_servico` | **N:N** OS × serviço; guarda quantidade e preço cobrado (preço pode mudar no catálogo sem alterar o histórico). | PK (ordem_id, servico_id), quantidade, preco_cobrado | CHECK quantidade > 0 | `ordem_servico`: CASCADE (item não existe sem a OS); `servico`: RESTRICT |
| `os_peca` | **N:N** OS × peça; guarda quantidade e preço unitário no momento. | PK (ordem_id, peca_id), quantidade, preco_unitario | CHECK quantidade > 0; trigger valida/baixa estoque | `ordem_servico`: CASCADE; `peca`: RESTRICT |
| `pagamento` | Pagamentos (parciais ou totais) de uma OS. | ordem_id, valor, forma ENUM, data_pagamento | CHECK valor > 0; procedure impede exceder saldo | `ordem_servico`: RESTRICT (registro financeiro) |
| `log_estoque` | Auditoria de entradas/saídas de peças. | peca_id, ordem_id, tipo ENUM, quantidade, data_mov | alimentada por trigger e `sp_cancelar_os` | `peca`: RESTRICT |

## Desnormalização intencional
`ordem_servico.valor_total` é derivável (soma de `os_servico` + `os_peca`). Foi mantido para evitar recalcular a soma em relatórios sobre 12 mil OS. Consistência garantida por `fn_total_os` (chamada em `sp_adicionar_peca` e `sp_concluir_os`); a consulta Q11 audita divergências.

## Rotinas, triggers e views
- Funções: `fn_total_os`, `fn_classificar_cliente` (usadas nas consultas Q10/Q11 e no backend).
- Procedures: `sp_abrir_os`, `sp_adicionar_peca`*, `sp_cancelar_os`*, `sp_concluir_os`*, `sp_registrar_pagamento`* (*com transação).
- Triggers: `trg_ospeca_bi`, `trg_ospeca_ai`, `trg_os_bu`.
- Views: `vw_os_detalhada`, `vw_faturamento_mensal`, `vw_pecas_estoque_baixo`.
