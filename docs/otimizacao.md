# Otimização com EXPLAIN — antes e depois

> **Preencher com os resultados reais** da sua máquina. Procedimento:
> 1. Rode `01`–`07` (sem `08`). 2. Execute `EXPLAIN ANALYZE <consulta>;` e anote.
> 3. Rode o `CREATE INDEX` correspondente de `sql/08_indices.sql`. 4. Repita o `EXPLAIN ANALYZE`.

## Consulta A — OS em andamento num período (tabela `ordem_servico`)
```sql
EXPLAIN ANALYZE
SELECT id, veiculo_id, valor_total FROM ordem_servico
WHERE status = 'EM_ANDAMENTO' AND data_abertura BETWEEN '2024-06-01' AND '2024-12-31';
```
Índice: `idx_os_status_data (status, data_abertura)` — composto: igualdade em `status` primeiro, faixa em `data_abertura` depois.

| | Tipo de acesso | Linhas examinadas | Tempo |
|---|---|---|---|
| Antes | | | |
| Depois | | | |

## Consulta B — Busca de cliente por prefixo do nome (`cliente`)
```sql
EXPLAIN ANALYZE SELECT * FROM cliente WHERE nome LIKE 'Cliente 15%';
```
Índice: `idx_cliente_nome (nome)` — simples; LIKE com prefixo fixo permite range scan.

| | Tipo de acesso | Linhas examinadas | Tempo |
|---|---|---|---|
| Antes | | | |
| Depois | | | |

## Consulta C — Faturamento por forma de pagamento num período (`pagamento`)
```sql
EXPLAIN ANALYZE
SELECT forma, SUM(valor) FROM pagamento
WHERE data_pagamento >= '2025-01-01' AND data_pagamento < '2025-07-01' GROUP BY forma;
```
Índice: `idx_pag_data_forma (data_pagamento, forma, valor)` — de **cobertura**: a consulta é respondida só pelo índice (`Using index`).

| | Tipo de acesso | Linhas examinadas | Tempo |
|---|---|---|---|
| Antes | | | |
| Depois | | | |

## Justificativa dos demais índices (≥ 5 tabelas)
| Tabela | Índice | Por que esses campos |
|---|---|---|
| ordem_servico | `idx_os_status_data`, `idx_os_mecanico_cobertura` | filtros por status/período; relatório por mecânico sem ler a tabela (cobertura) |
| cliente | `idx_cliente_nome` | busca por nome no CRUD |
| pagamento | `idx_pag_data_forma` | relatórios financeiros por período |
| peca | `idx_peca_nome` | busca por nome no CRUD |
| veiculo | `idx_veiculo_modelo_ano` | análises por modelo e ano |
| log_estoque | `idx_log_peca_data` | histórico de uma peça em ordem cronológica |
