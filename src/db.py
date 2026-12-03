
"""Gerencia conexões com o MySQL e converte erros em mensagens amigáveis."""

import os
from contextlib import contextmanager

import mysql.connector
from dotenv import load_dotenv
from mysql.connector import Error


load_dotenv()


def _config() -> dict:
    """Retorna as configurações de acesso ao banco de dados."""
    configuracoes = {
        "host": os.getenv("DB_HOST", "localhost"),
        "port": int(os.getenv("DB_PORT", "3306")),
        "database": os.getenv("DB_NAME", "oficina"),
        "user": os.getenv("DB_USER"),
        "password": os.getenv("DB_PASSWORD"),
    }

    return configuracoes


MENSAGENS = {
    1062: "Já existe um registro com este valor único (CPF, placa, e-mail, SKU...).",
    1048: "Um campo obrigatório não foi informado.",
    1451: "Não é possível excluir: existem registros que dependem deste.",
    1452: "Referência inválida: o registro relacionado não existe.",
    3819: "Valor recusado por uma regra de integridade (CHECK).",
    1265: "Valor inválido para o campo.",
    1366: "Valor inválido para o campo.",
    1045: "Usuário ou senha do banco incorretos (verifique o .env).",
    2003: "Não foi possível conectar ao servidor MySQL.",
}


def mensagem_amigavel(erro: Error) -> str:
    """Retorna uma descrição compreensível para os erros do MySQL."""

    if erro.errno == 1644:
        return erro.msg

    mensagem = MENSAGENS.get(
        erro.errno,
        f"Erro no banco de dados ({erro.errno}): {erro.msg}"
    )

    return mensagem


@contextmanager
def conexao():
    """Estabelece uma conexão com o banco e garante seu encerramento."""

    con = None

    try:
        con = mysql.connector.connect(**_config())
        yield con

    finally:
        if con is not None and con.is_connected():
            con.close()


@contextmanager
def cursor(dictionary: bool = True):
    """Gerencia o cursor, confirmando ou revertendo as operações."""

    with conexao() as con:
        cur = con.cursor(dictionary=dictionary)

        try:
            yield cur
            con.commit()

        except Error:
            con.rollback()
            raise

        finally:
            cur.close()
