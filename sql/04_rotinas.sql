-- =====================================================================
-- 04_rotinas.sql  |  2 funções + 5 procedures (3 com transação)
-- Execute pelo cliente mysql (usa DELIMITER).
-- =====================================================================
USE oficina;
DROP FUNCTION IF EXISTS fn_total_os;
DROP FUNCTION IF EXISTS fn_classificar_cliente;
DROP PROCEDURE IF EXISTS sp_abrir_os;
DROP PROCEDURE IF EXISTS sp_adicionar_peca;
DROP PROCEDURE IF EXISTS sp_cancelar_os;
DROP PROCEDURE IF EXISTS sp_concluir_os;
DROP PROCEDURE IF EXISTS sp_registrar_pagamento;

DELIMITER $$

-- FUNÇÃO 1: total da OS = serviços + peças
CREATE FUNCTION fn_total_os(p_ordem INT UNSIGNED) RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
  DECLARE v_srv DECIMAL(10,2);
  DECLARE v_pec DECIMAL(10,2);
  SELECT COALESCE(SUM(quantidade * preco_cobrado), 0)  INTO v_srv FROM os_servico WHERE ordem_id = p_ordem;
  SELECT COALESCE(SUM(quantidade * preco_unitario), 0) INTO v_pec FROM os_peca    WHERE ordem_id = p_ordem;
  RETURN v_srv + v_pec;
END$$

-- FUNÇÃO 2: classifica o cliente pelo total já pago
CREATE FUNCTION fn_classificar_cliente(p_cliente INT UNSIGNED) RETURNS VARCHAR(10)
READS SQL DATA
BEGIN
  DECLARE v_total DECIMAL(12,2);
  SELECT COALESCE(SUM(p.valor), 0) INTO v_total
  FROM pagamento p
  JOIN ordem_servico o ON o.id = p.ordem_id
  JOIN veiculo v       ON v.id = o.veiculo_id
  WHERE v.cliente_id = p_cliente;
  RETURN CASE WHEN v_total >= 5000 THEN 'OURO' WHEN v_total >= 2000 THEN 'PRATA' ELSE 'BRONZE' END;
END$$

-- PROCEDURE 1: abre OS (valida mecânico ativo)
CREATE PROCEDURE sp_abrir_os(IN p_veiculo INT UNSIGNED, IN p_mecanico INT UNSIGNED, OUT p_ordem INT UNSIGNED)
BEGIN
  IF NOT EXISTS (SELECT 1 FROM mecanico WHERE id = p_mecanico AND ativo = TRUE) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Mecânico inexistente ou inativo.';
  END IF;
  INSERT INTO ordem_servico (veiculo_id, mecanico_id) VALUES (p_veiculo, p_mecanico);
  SET p_ordem = LAST_INSERT_ID();
END$$

-- PROCEDURE 2 (TRANSAÇÃO): adiciona peça à OS.
-- Altera os_peca, ordem_servico e (via triggers) peca e log_estoque.
CREATE PROCEDURE sp_adicionar_peca(IN p_ordem INT UNSIGNED, IN p_peca INT UNSIGNED, IN p_qtd INT UNSIGNED)
BEGIN
  DECLARE v_status VARCHAR(20);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

  START TRANSACTION;
  SELECT status INTO v_status FROM ordem_servico WHERE id = p_ordem FOR UPDATE;
  IF v_status IS NULL OR v_status IN ('CONCLUIDA','CANCELADA') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'OS inexistente, concluída ou cancelada.';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM peca WHERE id = p_peca) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Peça inexistente.';
  END IF;

  INSERT INTO os_peca (ordem_id, peca_id, quantidade, preco_unitario)
  SELECT p_ordem, id, p_qtd, preco_unitario FROM peca WHERE id = p_peca;

  UPDATE ordem_servico SET valor_total = fn_total_os(p_ordem) WHERE id = p_ordem;
  COMMIT;
END$$

-- PROCEDURE 3 (TRANSAÇÃO): cancela OS e devolve as peças ao estoque.
CREATE PROCEDURE sp_cancelar_os(IN p_ordem INT UNSIGNED)
BEGIN
  DECLARE v_status VARCHAR(20);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

  START TRANSACTION;
  SELECT status INTO v_status FROM ordem_servico WHERE id = p_ordem FOR UPDATE;
  IF v_status IS NULL OR v_status NOT IN ('ABERTA','EM_ANDAMENTO') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Só é possível cancelar OS aberta ou em andamento.';
  END IF;

  UPDATE peca p JOIN os_peca op ON op.peca_id = p.id
     SET p.estoque = p.estoque + op.quantidade
   WHERE op.ordem_id = p_ordem;

  INSERT INTO log_estoque (peca_id, ordem_id, tipo, quantidade)
  SELECT peca_id, ordem_id, 'ENTRADA', quantidade FROM os_peca WHERE ordem_id = p_ordem;

  UPDATE ordem_servico SET status = 'CANCELADA' WHERE id = p_ordem;
  COMMIT;
END$$

-- PROCEDURE 4: conclui OS (recalcula o total e fecha)
CREATE PROCEDURE sp_concluir_os(IN p_ordem INT UNSIGNED)
BEGIN
  DECLARE v_status VARCHAR(20);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

  START TRANSACTION;
  SELECT status INTO v_status FROM ordem_servico WHERE id = p_ordem FOR UPDATE;
  IF v_status IS NULL OR v_status IN ('CONCLUIDA','CANCELADA') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'OS inexistente, já concluída ou cancelada.';
  END IF;
  UPDATE ordem_servico SET valor_total = fn_total_os(p_ordem), status = 'CONCLUIDA' WHERE id = p_ordem;
  COMMIT;
END$$

-- PROCEDURE 5 (TRANSAÇÃO): registra pagamento sem ultrapassar o saldo da OS
CREATE PROCEDURE sp_registrar_pagamento(IN p_ordem INT UNSIGNED, IN p_valor DECIMAL(10,2), IN p_forma VARCHAR(20))
BEGIN
  DECLARE v_status VARCHAR(20);
  DECLARE v_total  DECIMAL(10,2);
  DECLARE v_pago   DECIMAL(10,2);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

  START TRANSACTION;
  SELECT status, valor_total INTO v_status, v_total FROM ordem_servico WHERE id = p_ordem FOR UPDATE;
  IF v_status IS NULL OR v_status <> 'CONCLUIDA' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pagamento só é aceito para OS concluída.';
  END IF;
  SELECT COALESCE(SUM(valor), 0) INTO v_pago FROM pagamento WHERE ordem_id = p_ordem;
  IF v_pago + p_valor > v_total THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pagamento ultrapassa o saldo devedor da OS.';
  END IF;
  INSERT INTO pagamento (ordem_id, valor, forma) VALUES (p_ordem, p_valor, p_forma);
  COMMIT;
END$$

DELIMITER ;
