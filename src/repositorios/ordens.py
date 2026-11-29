"""Acesso às procedures/views da oficina."""
from decimal import Decimal
from db import cursor


def abrir_os(veiculo_id: int, mecanico_id: int) -> int:
    with cursor(dictionary=False) as cur:
        resultado = cur.callproc("sp_abrir_os", (veiculo_id, mecanico_id, 0))
        return resultado[2]


def adicionar_peca(ordem_id: int, peca_id: int, qtd: int) -> None:
    with cursor() as cur:
        cur.callproc("sp_adicionar_peca", (ordem_id, peca_id, qtd))


def concluir_os(ordem_id: int) -> None:
    with cursor() as cur:
        cur.callproc("sp_concluir_os", (ordem_id,))


def cancelar_os(ordem_id: int) -> None:
    with cursor() as cur:
        cur.callproc("sp_cancelar_os", (ordem_id,))


def registrar_pagamento(ordem_id: int, valor: Decimal, forma: str) -> None:
    with cursor() as cur:
        cur.callproc("sp_registrar_pagamento", (ordem_id, valor, forma))


def os_detalhada(limite: int = 15) -> list:
    with cursor() as cur:
        cur.execute("SELECT * FROM vw_os_detalhada ORDER BY ordem_id DESC LIMIT %s", (limite,))
        return cur.fetchall()


def faturamento_mensal() -> list:
    with cursor() as cur:
        cur.execute("SELECT * FROM vw_faturamento_mensal ORDER BY mes DESC LIMIT 12")
        return cur.fetchall()


def estoque_baixo() -> list:
    with cursor() as cur:
        cur.execute("SELECT * FROM vw_pecas_estoque_baixo ORDER BY faltam DESC")
        return cur.fetchall()


def classificar_cliente(cliente_id: int) -> str:
    """Usa a função fn_classificar_cliente do banco."""
    with cursor(dictionary=False) as cur:
        cur.execute("SELECT fn_classificar_cliente(%s)", (cliente_id,))
        return cur.fetchone()[0]
