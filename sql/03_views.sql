-- =====================================================================
-- 03_views.sql
-- =====================================================================
USE oficina;

-- Visão detalhada da OS (junta 5 tabelas; o backend lê daqui)
CREATE OR REPLACE VIEW vw_os_detalhada AS
SELECT o.id AS ordem_id, o.data_abertura, o.data_conclusao, o.status, o.valor_total,
       c.id AS cliente_id, c.nome AS cliente, v.placa,
       CONCAT(m.marca, ' ', m.nome) AS veiculo, me.nome AS mecanico
FROM ordem_servico o
JOIN veiculo v   ON v.id = o.veiculo_id
JOIN cliente c   ON c.id = v.cliente_id
JOIN modelo m    ON m.id = v.modelo_id
JOIN mecanico me ON me.id = o.mecanico_id;

-- Faturamento mensal (agregação para relatório gerencial)
CREATE OR REPLACE VIEW vw_faturamento_mensal AS
SELECT DATE_FORMAT(data_pagamento, '%Y-%m') AS mes,
       COUNT(*) AS qtd_pagamentos, SUM(valor) AS total_recebido, ROUND(AVG(valor),2) AS ticket_medio
FROM pagamento
GROUP BY DATE_FORMAT(data_pagamento, '%Y-%m');

-- Peças com estoque abaixo do mínimo (reposição)
CREATE OR REPLACE VIEW vw_pecas_estoque_baixo AS
SELECT id, sku, nome, estoque, estoque_minimo, (estoque_minimo - estoque) AS faltam
FROM peca WHERE estoque < estoque_minimo;
