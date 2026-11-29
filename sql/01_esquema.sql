-- =====================================================================
-- 01_esquema.sql  |  Sistema de Oficina Mecânica  |  MySQL 8.0+
-- Cria o banco e todas as tabelas com restrições de integridade.
-- =====================================================================
DROP DATABASE IF EXISTS oficina;
CREATE DATABASE oficina CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE oficina;

-- Clientes (dono dos veículos)
CREATE TABLE cliente (
  id            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nome          VARCHAR(100) NOT NULL,
  cpf           CHAR(11)     NOT NULL UNIQUE,
  telefone      VARCHAR(15)  NOT NULL,
  email         VARCHAR(100) UNIQUE,
  data_cadastro DATE         NOT NULL DEFAULT (CURRENT_DATE)
) ENGINE=InnoDB;

-- Modelos de veículo (evita repetir marca/modelo em cada veículo: 3FN)
CREATE TABLE modelo (
  id    INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  marca VARCHAR(50) NOT NULL,
  nome  VARCHAR(50) NOT NULL,
  UNIQUE KEY uq_modelo (marca, nome)
) ENGINE=InnoDB;

CREATE TABLE veiculo (
  id         INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  cliente_id INT UNSIGNED NOT NULL,
  modelo_id  INT UNSIGNED NOT NULL,
  placa      CHAR(7)      NOT NULL UNIQUE,
  ano        SMALLINT     NOT NULL,
  cor        VARCHAR(30),
  CONSTRAINT ck_veiculo_ano CHECK (ano BETWEEN 1950 AND 2100),
  CONSTRAINT fk_veiculo_cliente FOREIGN KEY (cliente_id) REFERENCES cliente(id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_veiculo_modelo FOREIGN KEY (modelo_id) REFERENCES modelo(id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE especialidade (
  id   INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(50) NOT NULL UNIQUE
) ENGINE=InnoDB;

CREATE TABLE mecanico (
  id               INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  especialidade_id INT UNSIGNED  NOT NULL,
  nome             VARCHAR(100)  NOT NULL,
  cpf              CHAR(11)      NOT NULL UNIQUE,
  salario          DECIMAL(10,2) NOT NULL,
  ativo            BOOLEAN       NOT NULL DEFAULT TRUE,
  data_admissao    DATE          NOT NULL DEFAULT (CURRENT_DATE),
  CONSTRAINT ck_mecanico_salario CHECK (salario > 0),
  CONSTRAINT fk_mecanico_esp FOREIGN KEY (especialidade_id) REFERENCES especialidade(id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Catálogo de serviços (mão de obra)
CREATE TABLE servico (
  id              INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  descricao       VARCHAR(100)  NOT NULL UNIQUE,
  preco_base      DECIMAL(10,2) NOT NULL,
  horas_estimadas DECIMAL(4,1)  NOT NULL DEFAULT 1.0,
  CONSTRAINT ck_servico_preco CHECK (preco_base > 0),
  CONSTRAINT ck_servico_horas CHECK (horas_estimadas > 0)
) ENGINE=InnoDB;

CREATE TABLE peca (
  id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  sku            VARCHAR(20)   NOT NULL UNIQUE,
  nome           VARCHAR(100)  NOT NULL,
  preco_unitario DECIMAL(10,2) NOT NULL,
  estoque        INT           NOT NULL DEFAULT 0,
  estoque_minimo INT           NOT NULL DEFAULT 5,
  CONSTRAINT ck_peca_preco   CHECK (preco_unitario > 0),
  CONSTRAINT ck_peca_estoque CHECK (estoque >= 0),
  CONSTRAINT ck_peca_minimo  CHECK (estoque_minimo >= 0)
) ENGINE=InnoDB;

CREATE TABLE ordem_servico (
  id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  veiculo_id     INT UNSIGNED NOT NULL,
  mecanico_id    INT UNSIGNED NOT NULL,
  data_abertura  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  data_conclusao DATETIME     NULL,
  status         ENUM('ABERTA','EM_ANDAMENTO','CONCLUIDA','CANCELADA') NOT NULL DEFAULT 'ABERTA',
  valor_total    DECIMAL(10,2) NOT NULL DEFAULT 0,  -- desnormalização intencional (ver dicionário)
  CONSTRAINT ck_os_valor CHECK (valor_total >= 0),
  CONSTRAINT ck_os_datas CHECK (data_conclusao IS NULL OR data_conclusao >= data_abertura),
  CONSTRAINT fk_os_veiculo  FOREIGN KEY (veiculo_id)  REFERENCES veiculo(id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_os_mecanico FOREIGN KEY (mecanico_id) REFERENCES mecanico(id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- N:N  ordem_servico x servico  (atributos próprios: quantidade, preco_cobrado)
CREATE TABLE os_servico (
  ordem_id      INT UNSIGNED NOT NULL,
  servico_id    INT UNSIGNED NOT NULL,
  quantidade    SMALLINT UNSIGNED NOT NULL DEFAULT 1,
  preco_cobrado DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (ordem_id, servico_id),
  CONSTRAINT ck_ossrv_qtd   CHECK (quantidade > 0),
  CONSTRAINT ck_ossrv_preco CHECK (preco_cobrado >= 0),
  CONSTRAINT fk_ossrv_os  FOREIGN KEY (ordem_id)   REFERENCES ordem_servico(id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_ossrv_srv FOREIGN KEY (servico_id) REFERENCES servico(id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- N:N  ordem_servico x peca  (atributos próprios: quantidade, preco_unitario)
CREATE TABLE os_peca (
  ordem_id       INT UNSIGNED NOT NULL,
  peca_id        INT UNSIGNED NOT NULL,
  quantidade     INT UNSIGNED NOT NULL DEFAULT 1,
  preco_unitario DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (ordem_id, peca_id),
  CONSTRAINT ck_ospeca_qtd   CHECK (quantidade > 0),
  CONSTRAINT ck_ospeca_preco CHECK (preco_unitario > 0),
  CONSTRAINT fk_ospeca_os   FOREIGN KEY (ordem_id) REFERENCES ordem_servico(id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_ospeca_peca FOREIGN KEY (peca_id)  REFERENCES peca(id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE pagamento (
  id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  ordem_id       INT UNSIGNED  NOT NULL,
  valor          DECIMAL(10,2) NOT NULL,
  forma          ENUM('DINHEIRO','PIX','CARTAO_CREDITO','CARTAO_DEBITO') NOT NULL,
  data_pagamento DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT ck_pag_valor CHECK (valor > 0),
  CONSTRAINT fk_pag_os FOREIGN KEY (ordem_id) REFERENCES ordem_servico(id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Auditoria de movimentação de estoque (alimentada por trigger/procedure)
CREATE TABLE log_estoque (
  id         INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  peca_id    INT UNSIGNED NOT NULL,
  ordem_id   INT UNSIGNED NULL,
  tipo       ENUM('SAIDA','ENTRADA') NOT NULL,
  quantidade INT UNSIGNED NOT NULL,
  data_mov   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_log_peca FOREIGN KEY (peca_id) REFERENCES peca(id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;
