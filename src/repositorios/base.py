"""Repositório genérico de CRUD. Nomes de tabela/coluna vêm do código (constantes);
os VALORES sempre vão parametrizados (%s), o que evita SQL injection."""
from db import cursor


class Repositorio:
    def __init__(self, tabela: str, campos: list, coluna_busca: str):
        self.tabela = tabela
        self.campos = campos            # [(coluna, rotulo, tipo, obrigatorio)]
        self.coluna_busca = coluna_busca

    def inserir(self, dados: dict) -> int:
        colunas = ", ".join(dados)
        marcadores = ", ".join(["%s"] * len(dados))
        with cursor() as cur:
            cur.execute(f"INSERT INTO {self.tabela} ({colunas}) VALUES ({marcadores})",
                        tuple(dados.values()))
            return cur.lastrowid

    def listar(self, termo: str = "", limite: int = 30) -> list:
        with cursor() as cur:
            cur.execute(f"SELECT * FROM {self.tabela} WHERE {self.coluna_busca} LIKE %s "
                        f"ORDER BY id LIMIT %s", (f"{termo}%", limite))
            return cur.fetchall()

    def buscar(self, id_: int):
        with cursor() as cur:
            cur.execute(f"SELECT * FROM {self.tabela} WHERE id = %s", (id_,))
            return cur.fetchone()

    def atualizar(self, id_: int, dados: dict) -> int:
        if not dados:
            return 0
        sets = ", ".join(f"{c} = %s" for c in dados)
        with cursor() as cur:
            cur.execute(f"UPDATE {self.tabela} SET {sets} WHERE id = %s",
                        (*dados.values(), id_))
            return cur.rowcount

    def excluir(self, id_: int) -> int:
        with cursor() as cur:
            cur.execute(f"DELETE FROM {self.tabela} WHERE id = %s", (id_,))
            return cur.rowcount
