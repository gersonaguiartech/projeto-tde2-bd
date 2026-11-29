-- =====================================================================
-- 09_demo_restricoes_transacoes.sql  |  Evidências para o professor.
-- Rode CADA comando separadamente e guarde o print/saída com o erro.
-- =====================================================================
USE oficina;

-- ---- Tentativas inválidas: o banco deve RECUSAR ----------------------
-- 1) UNIQUE: CPF duplicado -> erro 1062
INSERT INTO cliente (nome, cpf, telefone) VALUES ('Teste', '00000000001', '98999990000');
-- 2) CHECK: estoque negativo -> erro 3819
UPDATE peca SET estoque = -1 WHERE id = 1;
-- 3) FOREIGN KEY: veículo de cliente inexistente -> erro 1452
INSERT INTO veiculo (cliente_id, modelo_id, placa, ano) VALUES (99999, 1, 'ZZZ9999', 2020);
-- 4) CHECK: salário negativo -> erro 3819
UPDATE mecanico SET salario = -100 WHERE id = 1;
-- 5) ENUM: status inválido -> erro 1265 (modo estrito)
UPDATE ordem_servico SET status = 'INEXISTENTE' WHERE id = 1;
-- 6) ON DELETE RESTRICT: excluir cliente que tem veículos -> erro 1451
DELETE FROM cliente WHERE id = 1;
-- 7) TRIGGER: peça sem estoque suficiente -> erro 1644
INSERT INTO os_peca (ordem_id, peca_id, quantidade, preco_unitario) VALUES (11999, 8, 9999, 10);

-- ---- Transação manual (COMMIT / ROLLBACK) ----------------------------
START TRANSACTION;
  UPDATE peca SET estoque = estoque - 1 WHERE id = 1;
  INSERT INTO log_estoque (peca_id, tipo, quantidade) VALUES (1, 'SAIDA', 1);
ROLLBACK;                                -- desfaz as duas alterações
SELECT estoque FROM peca WHERE id = 1;   -- continua igual

-- ---- Transações via procedures ---------------------------------------
-- OS nova -> adiciona peça (estoque baixa por trigger) -> cancela -> estoque volta
CALL sp_abrir_os(1, 1, @os);
SELECT @os;
SELECT estoque FROM peca WHERE id = 1;
CALL sp_adicionar_peca(@os, 1, 2);
SELECT estoque FROM peca WHERE id = 1;           -- 2 a menos
SELECT * FROM log_estoque WHERE ordem_id = @os;
CALL sp_cancelar_os(@os);
SELECT estoque FROM peca WHERE id = 1;           -- voltou
