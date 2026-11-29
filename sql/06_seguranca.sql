-- =====================================================================
-- 06_seguranca.sql  |  Execute como root/administrador do MySQL.
-- TROQUE AS SENHAS antes de usar fora do ambiente de estudo.
-- =====================================================================
CREATE ROLE IF NOT EXISTS 'role_app';

-- Role da aplicação: leitura geral, escrita só nas 3 entidades do CRUD, EXECUTE nas rotinas
GRANT SELECT ON oficina.* TO 'role_app';
GRANT INSERT, UPDATE, DELETE ON oficina.cliente TO 'role_app';
GRANT INSERT, UPDATE, DELETE ON oficina.veiculo TO 'role_app';
GRANT INSERT, UPDATE, DELETE ON oficina.peca    TO 'role_app';
GRANT EXECUTE ON oficina.* TO 'role_app';

CREATE USER IF NOT EXISTS 'oficina_admin'@'localhost' IDENTIFIED BY 'TroqueAdmin#2026';
GRANT ALL PRIVILEGES ON oficina.* TO 'oficina_admin'@'localhost';

CREATE USER IF NOT EXISTS 'oficina_app'@'localhost' IDENTIFIED BY 'TroqueApp#2026';
GRANT 'role_app' TO 'oficina_app'@'localhost';
SET DEFAULT ROLE 'role_app' TO 'oficina_app'@'localhost';

FLUSH PRIVILEGES;
-- Conferir: SHOW GRANTS FOR 'oficina_app'@'localhost' USING 'role_app';
