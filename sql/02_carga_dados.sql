-- =====================================================================
-- 02_carga_dados.sql  |  Dados fictícios (CPFs/telefones inventados)
-- Gera > 10.000 linhas em ordem_servico via CTE recursiva.
-- Execute ANTES de 05_triggers.sql (a carga não deve disparar triggers).
-- =====================================================================
USE oficina;
SET SESSION cte_max_recursion_depth = 20000;

INSERT INTO modelo (marca, nome) VALUES
 ('Fiat','Uno'),('Fiat','Argo'),('Volkswagen','Gol'),('Volkswagen','Polo'),
 ('Chevrolet','Onix'),('Chevrolet','S10'),('Toyota','Corolla'),('Honda','Civic');

INSERT INTO especialidade (nome) VALUES
 ('Motor'),('Suspensão e Freios'),('Elétrica'),('Câmbio'),('Funilaria e Pintura');

INSERT INTO servico (descricao, preco_base, horas_estimadas) VALUES
 ('Troca de óleo e filtro', 120.00, 0.5),('Alinhamento e balanceamento', 150.00, 1.0),
 ('Troca de pastilhas de freio', 220.00, 1.5),('Revisão completa', 480.00, 4.0),
 ('Troca de correia dentada', 350.00, 3.0),('Diagnóstico eletrônico', 90.00, 0.5),
 ('Troca de embreagem', 650.00, 5.0),('Troca de amortecedores', 400.00, 3.0),
 ('Reparo no sistema elétrico', 280.00, 2.5),('Higienização do ar-condicionado', 130.00, 1.0);

INSERT INTO cliente (nome, cpf, telefone, email)
WITH RECURSIVE n AS (SELECT 1 AS i UNION ALL SELECT i+1 FROM n WHERE i < 300)
SELECT CONCAT('Cliente ', LPAD(i,3,'0')), LPAD(i,11,'0'),
       CONCAT('9898', LPAD(i,5,'0')), CONCAT('cliente', i, '@exemplo.com')
FROM n;

INSERT INTO mecanico (especialidade_id, nome, cpf, salario)
WITH RECURSIVE n AS (SELECT 1 AS i UNION ALL SELECT i+1 FROM n WHERE i < 12)
SELECT 1 + (i % 5), CONCAT('Mecânico ', LPAD(i,2,'0')), LPAD(900000 + i, 11, '0'), 2500 + i * 150
FROM n;

INSERT INTO peca (sku, nome, preco_unitario, estoque, estoque_minimo)
WITH RECURSIVE n AS (SELECT 1 AS i UNION ALL SELECT i+1 FROM n WHERE i < 40)
SELECT CONCAT('SKU', LPAD(i,4,'0')), CONCAT('Peça ', LPAD(i,2,'0')), ROUND(10 + i * 3.5, 2), 500, 5
FROM n;
UPDATE peca SET estoque = 3 WHERE id % 8 = 0;   -- algumas peças com estoque baixo (para a view)

INSERT INTO veiculo (cliente_id, modelo_id, placa, ano, cor)
WITH RECURSIVE n AS (SELECT 1 AS i UNION ALL SELECT i+1 FROM n WHERE i < 400)
SELECT 1 + ((i-1) % 300), 1 + (i % 8), CONCAT('ABC', LPAD(i,4,'0')), 2005 + (i % 20),
       ELT(1 + (i % 5), 'Preto','Branco','Prata','Vermelho','Azul')
FROM n;

-- 12.000 ordens de serviço
INSERT INTO ordem_servico (veiculo_id, mecanico_id, data_abertura, data_conclusao, status)
WITH RECURSIVE n AS (SELECT 1 AS i UNION ALL SELECT i+1 FROM n WHERE i < 12000)
SELECT 1 + ((i * 7) % 400), 1 + (i % 12),
       TIMESTAMP(DATE_ADD('2024-01-01', INTERVAL (i % 700) DAY), '09:00:00'),
       CASE WHEN i % 10 < 8 THEN TIMESTAMP(DATE_ADD('2024-01-01', INTERVAL (i % 700) DAY), '17:00:00') END,
       CASE WHEN i % 10 < 8 THEN 'CONCLUIDA' WHEN i % 10 = 8 THEN 'EM_ANDAMENTO' ELSE 'ABERTA' END
FROM n;

-- Itens: 1 serviço em toda OS, 2º serviço em 1/3 delas
INSERT INTO os_servico (ordem_id, servico_id, quantidade, preco_cobrado)
SELECT o.id, s.id, 1, s.preco_base FROM ordem_servico o JOIN servico s ON s.id = 1 + (o.id % 10);
INSERT INTO os_servico (ordem_id, servico_id, quantidade, preco_cobrado)
SELECT o.id, s.id, 1, s.preco_base FROM ordem_servico o JOIN servico s ON s.id = 1 + ((o.id + 4) % 10)
WHERE o.id % 3 = 0;

-- Peças: em metade das OS, 2ª peça em 1/5 delas
INSERT INTO os_peca (ordem_id, peca_id, quantidade, preco_unitario)
SELECT o.id, p.id, 1 + (o.id % 3), p.preco_unitario FROM ordem_servico o JOIN peca p ON p.id = 1 + (o.id % 40)
WHERE o.id % 2 = 0;
INSERT INTO os_peca (ordem_id, peca_id, quantidade, preco_unitario)
SELECT o.id, p.id, 1, p.preco_unitario FROM ordem_servico o JOIN peca p ON p.id = 1 + ((o.id + 13) % 40)
WHERE o.id % 5 = 0;

-- Valor total = serviços + peças
UPDATE ordem_servico o
SET o.valor_total =
    (SELECT COALESCE(SUM(quantidade * preco_cobrado),0)  FROM os_servico WHERE ordem_id = o.id)
  + (SELECT COALESCE(SUM(quantidade * preco_unitario),0) FROM os_peca    WHERE ordem_id = o.id)
WHERE o.id > 0;

-- Pagamento integral das OS concluídas
INSERT INTO pagamento (ordem_id, valor, forma, data_pagamento)
SELECT id, valor_total, ELT(1 + (id % 4),'DINHEIRO','PIX','CARTAO_CREDITO','CARTAO_DEBITO'), data_conclusao
FROM ordem_servico WHERE status = 'CONCLUIDA' AND valor_total > 0;
