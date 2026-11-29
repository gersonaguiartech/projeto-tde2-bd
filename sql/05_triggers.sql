-- =====================================================================
-- 05_triggers.sql
-- =====================================================================
USE oficina;
DROP TRIGGER IF EXISTS trg_ospeca_bi;
DROP TRIGGER IF EXISTS trg_ospeca_ai;
DROP TRIGGER IF EXISTS trg_os_bu;

DELIMITER $$

-- Antes de inserir peça na OS: garante estoque suficiente
CREATE TRIGGER trg_ospeca_bi BEFORE INSERT ON os_peca
FOR EACH ROW
BEGIN
  DECLARE v_estoque INT;
  SELECT estoque INTO v_estoque FROM peca WHERE id = NEW.peca_id;
  IF v_estoque < NEW.quantidade THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Estoque insuficiente para a peça solicitada.';
  END IF;
END$$

-- Depois de inserir: baixa o estoque e registra auditoria
CREATE TRIGGER trg_ospeca_ai AFTER INSERT ON os_peca
FOR EACH ROW
BEGIN
  UPDATE peca SET estoque = estoque - NEW.quantidade WHERE id = NEW.peca_id;
  INSERT INTO log_estoque (peca_id, ordem_id, tipo, quantidade)
  VALUES (NEW.peca_id, NEW.ordem_id, 'SAIDA', NEW.quantidade);
END$$

-- Regras de status da OS: não reabre OS fechada; preenche data de conclusão
CREATE TRIGGER trg_os_bu BEFORE UPDATE ON ordem_servico
FOR EACH ROW
BEGIN
  IF OLD.status IN ('CONCLUIDA','CANCELADA') AND NEW.status <> OLD.status THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'OS concluída/cancelada não pode mudar de status.';
  END IF;
  IF NEW.status = 'CONCLUIDA' AND OLD.status <> 'CONCLUIDA' AND NEW.data_conclusao IS NULL THEN
    SET NEW.data_conclusao = NOW();
  END IF;
END$$

DELIMITER ;
