# Oficina Mecânica — Projeto Integrador (Banco de Dados + Python)

Sistema de gestão de oficina: clientes, veículos, ordens de serviço, peças, mecânicos e pagamentos.
MySQL 8.0+ com regras de negócio no banco (constraints, views, procedures, funções, triggers e transações) e backend de terminal em Python.

## Equipe
| Nome | E-mail |
|---|---|
| Davi da Silva Santos | davisantos15701@gmail.com | 
| Gerson Silva Aguiar  | gersonaguiar.tech@gmail.com | 
| João Carlos Araujo de Carvalho Filho | jcaraujocarvalhofilho@gmail.com | 
| João Gabriel Ferreira de Paiva  | paivaj638@gmail.com | 
| Julio Nogueira Souza Ribeiro   | julionog26@gmail.com | 

## DER
```mermaid
erDiagram
  CLIENTE ||--o{ VEICULO : possui
  MODELO ||--o{ VEICULO : classifica
  VEICULO ||--o{ ORDEM_SERVICO : recebe
  MECANICO ||--o{ ORDEM_SERVICO : executa
  ESPECIALIDADE ||--o{ MECANICO : tem
  ORDEM_SERVICO ||--o{ OS_SERVICO : contem
  SERVICO ||--o{ OS_SERVICO : prestado_em
  ORDEM_SERVICO ||--o{ OS_PECA : consome
  PECA ||--o{ OS_PECA : usada_em
  ORDEM_SERVICO ||--o{ PAGAMENTO : quitada_por
  PECA ||--o{ LOG_ESTOQUE : movimenta
```
Versão em imagem: `docs/DER.png` (exportar do MySQL Workbench / dbdiagram.io). Dicionário: `docs/dicionario_dados.md`. Otimização: `docs/otimizacao.md`.

## Como instalar e executar
Requisitos: MySQL 8.0+, Python 3.10+, Git.

```bash
# 1) Criar o banco (na raiz do projeto, em ordem; pede a senha do root)
mysql -u root -p < sql/01_esquema.sql
mysql -u root -p < sql/02_carga_dados.sql
mysql -u root -p < sql/03_views.sql
mysql -u root -p < sql/04_rotinas.sql
mysql -u root -p < sql/05_triggers.sql
mysql -u root -p < sql/06_seguranca.sql      # TROQUE as senhas dentro do arquivo
# opcional / para a apresentação:
mysql -u root -p < sql/07_consultas.sql
mysql -u root -p < sql/08_indices.sql        # só depois de registrar os EXPLAIN "antes"

# 2) Ambiente Python
python -m venv .venv
source .venv/bin/activate        # Windows: .venv\Scripts\activate
pip install -r requirements.txt

# 3) Configurar o .env (conta da aplicação, NUNCA root)
cp .env.example .env             # edite DB_USER=oficina_app e DB_PASSWORD

# 4) Rodar
python src/main.py
```

## Contas do banco
- `oficina_admin`: ALL no schema `oficina` (administração do projeto).
- `oficina_app`: role `role_app` — SELECT em tudo, INSERT/UPDATE/DELETE só em `cliente`, `veiculo`, `peca`, e EXECUTE nas rotinas. É a única usada pelo Python.

## Evidências para a avaliação
- Violações de integridade e transações: `sql/09_demo_restricoes_transacoes.sql`
- 12 consultas: `sql/07_consultas.sql` | Índices: `sql/08_indices.sql`

## Fluxo de trabalho Git
Branches `feat/...` por tarefa, Pull Request para `main`, commits descritivos (`feat: procedure sp_cancelar_os com transação`) e Issues/Project board com a divisão de tarefas.
