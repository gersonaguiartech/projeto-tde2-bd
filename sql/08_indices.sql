-- =====================================================================
-- 08_indices.sql  |  Rode DEPOIS de registrar os EXPLAIN "antes" (docs/otimizacao.md)
-- Obs.: o InnoDB já cria índice automático para PK, UNIQUE e cada FK.
-- =====================================================================
USE oficina;

-- ordem_servico: filtro por status + período (WHERE status=... AND data_abertura BETWEEN ...).
-- Composto: igualdade primeiro (status), faixa depois (data_abertura).
CREATE INDEX idx_os_status_data ON ordem_servico (status, data_abertura);

-- ordem_servico: relatórios por mecânico; índice de cobertura (mecanico, status, data, valor_total).
CREATE INDEX idx_os_mecanico_cobertura ON ordem_servico (mecanico_id, status, data_abertura, valor_total);

-- cliente: busca por prefixo do nome (LIKE 'Cliente 15%') no CRUD.
CREATE INDEX idx_cliente_nome ON cliente (nome);

-- pagamento: faturamento por período/forma (faixa em data_pagamento; valor p/ cobertura).
CREATE INDEX idx_pag_data_forma ON pagamento (data_pagamento, forma, valor);

-- peca: busca por nome no CRUD.
CREATE INDEX idx_peca_nome ON peca (nome);

-- veiculo: consultas por modelo e ano.
CREATE INDEX idx_veiculo_modelo_ano ON veiculo (modelo_id, ano);

-- log_estoque: histórico de uma peça em ordem cronológica.
CREATE INDEX idx_log_peca_data ON log_estoque (peca_id, data_mov);
