"""As 3 entidades com CRUD completo: cliente, veiculo, peca."""
from decimal import Decimal
from repositorios.base import Repositorio

# (coluna, rótulo, tipo, obrigatório)
cliente = Repositorio("cliente", [
    ("nome", "Nome", str, True),
    ("cpf", "CPF (11 dígitos)", str, True),
    ("telefone", "Telefone", str, True),
    ("email", "E-mail", str, False),
], coluna_busca="nome")

veiculo = Repositorio("veiculo", [
    ("cliente_id", "ID do cliente", int, True),
    ("modelo_id", "ID do modelo (1-8)", int, True),
    ("placa", "Placa (7 caracteres)", str, True),
    ("ano", "Ano", int, True),
    ("cor", "Cor", str, False),
], coluna_busca="placa")

peca = Repositorio("peca", [
    ("sku", "SKU", str, True),
    ("nome", "Nome", str, True),
    ("preco_unitario", "Preço unitário", Decimal, True),
    ("estoque", "Estoque", int, True),
    ("estoque_minimo", "Estoque mínimo", int, True),
], coluna_busca="nome")
