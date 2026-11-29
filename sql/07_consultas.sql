-- =====================================================================
-- 07_consultas.sql  |  12 consultas de negócio
-- =====================================================================
USE oficina;

-- Q1. JOIN de 5 tabelas: últimas 20 OS com cliente, veículo e mecânico.
SELECT o.id, o.data_abertura, c.nome AS cliente, v.placa, CONCAT(m.marca,' ',m.nome) AS veiculo,
       me.nome AS mecanico, o.status, o.valor_total
FROM ordem_servico o
JOIN veiculo v ON v.id = o.veiculo_id
JOIN cliente c ON c.id = v.cliente_id
JOIN modelo m ON m.id = v.modelo_id
JOIN mecanico me ON me.id = o.mecanico_id
ORDER BY o.data_abertura DESC LIMIT 20;

-- Q2. GROUP BY + HAVING: mecânicos com mais de 700 OS concluídas (produtividade).
SELECT me.nome, COUNT(*) AS os_concluidas, SUM(o.valor_total) AS faturado
FROM ordem_servico o JOIN mecanico me ON me.id = o.mecanico_id
WHERE o.status = 'CONCLUIDA'
GROUP BY me.id, me.nome
HAVING COUNT(*) > 700
ORDER BY os_concluidas DESC;

-- Q3. Faturamento por mês de 2024 (série para gráfico).
SELECT DATE_FORMAT(data_pagamento,'%Y-%m') AS mes, SUM(valor) AS total
FROM pagamento
WHERE data_pagamento >= '2024-01-01' AND data_pagamento < '2025-01-01'
GROUP BY mes ORDER BY mes;

-- Q4. Top 10 peças mais consumidas e receita gerada.
SELECT p.sku, p.nome, SUM(op.quantidade) AS qtd_usada, SUM(op.quantidade * op.preco_unitario) AS receita
FROM os_peca op JOIN peca p ON p.id = op.peca_id
GROUP BY p.id, p.sku, p.nome
ORDER BY qtd_usada DESC LIMIT 10;

-- Q5. Subconsulta: clientes cujo gasto total supera a média dos clientes.
SELECT c.nome, SUM(pg.valor) AS total_gasto
FROM cliente c
JOIN veiculo v ON v.cliente_id = c.id
JOIN ordem_servico o ON o.veiculo_id = v.id
JOIN pagamento pg ON pg.ordem_id = o.id
GROUP BY c.id, c.nome
HAVING SUM(pg.valor) > (
  SELECT AVG(t.total) FROM (
    SELECT SUM(pg2.valor) AS total
    FROM pagamento pg2 JOIN ordem_servico o2 ON o2.id = pg2.ordem_id
    JOIN veiculo v2 ON v2.id = o2.veiculo_id GROUP BY v2.cliente_id) t)
ORDER BY total_gasto DESC;

-- Q6. CTE: ticket médio por modelo comparado ao ticket médio geral.
WITH por_modelo AS (
  SELECT m.id, CONCAT(m.marca,' ',m.nome) AS modelo, AVG(o.valor_total) AS ticket
  FROM ordem_servico o JOIN veiculo v ON v.id = o.veiculo_id JOIN modelo m ON m.id = v.modelo_id
  WHERE o.status = 'CONCLUIDA' GROUP BY m.id, m.marca, m.nome
), geral AS (SELECT AVG(valor_total) AS ticket_geral FROM ordem_servico WHERE status = 'CONCLUIDA')
SELECT pm.modelo, ROUND(pm.ticket,2) AS ticket_modelo, ROUND(g.ticket_geral,2) AS ticket_geral,
       ROUND(pm.ticket - g.ticket_geral,2) AS diferenca
FROM por_modelo pm CROSS JOIN geral g ORDER BY diferenca DESC;

-- Q7. Função de janela: ranking de mecânicos por faturamento dentro da especialidade.
SELECT e.nome AS especialidade, me.nome AS mecanico, SUM(o.valor_total) AS faturado,
       RANK() OVER (PARTITION BY e.id ORDER BY SUM(o.valor_total) DESC) AS posicao
FROM ordem_servico o
JOIN mecanico me ON me.id = o.mecanico_id
JOIN especialidade e ON e.id = me.especialidade_id
WHERE o.status = 'CONCLUIDA'
GROUP BY e.id, e.nome, me.id, me.nome;

-- Q8. Janela: faturamento acumulado mês a mês (usa a view vw_faturamento_mensal).
SELECT mes, total_recebido, SUM(total_recebido) OVER (ORDER BY mes) AS acumulado
FROM vw_faturamento_mensal ORDER BY mes;

-- Q9. LEFT JOIN: veículos sem nenhuma OS em 2025 (campanha de retorno).
SELECT v.placa, c.nome, c.telefone
FROM veiculo v
JOIN cliente c ON c.id = v.cliente_id
LEFT JOIN ordem_servico o ON o.veiculo_id = v.id AND o.data_abertura >= '2025-01-01'
WHERE o.id IS NULL;

-- Q10. Usa FUNÇÃO na consulta: classificação de fidelidade dos 20 primeiros clientes.
SELECT c.id, c.nome, fn_classificar_cliente(c.id) AS categoria
FROM cliente c ORDER BY c.id LIMIT 20;

-- Q11. Usa FUNÇÃO: confere se o valor_total gravado bate com o recalculado (auditoria).
SELECT o.id, o.valor_total, fn_total_os(o.id) AS recalculado
FROM ordem_servico o
WHERE o.id <= 500 AND o.valor_total <> fn_total_os(o.id);

-- Q12. EXISTS + view: peças em estoque baixo que nunca foram usadas em OS.
SELECT e.* FROM vw_pecas_estoque_baixo e
WHERE NOT EXISTS (SELECT 1 FROM os_peca op WHERE op.peca_id = e.id);
