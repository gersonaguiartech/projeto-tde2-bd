"""Módulo de conexão reutilizável + tradução de erros do MySQL."""
import os
from contextlib import contextmanager

import mysql.connector
from mysql.connector import Error
from dotenv import load_dotenv

load_dotenv()


def _config() -> dict:
    return {
        "host": os.getenv("DB_HOST", "localhost"),
        "port": int(os.getenv("DB_PORT", "3306")),
        "database": os.getenv("DB_NAME", "oficina"),
        "user": os.getenv("DB_USER"),
        "password": os.getenv("DB_PASSWORD"),
    }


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
    """Mensagens de SIGNAL (regras de negócio) já vêm legíveis do banco."""
    if erro.errno == 1644:
        return erro.msg
    return MENSAGENS.get(erro.errno, f"Erro no banco de dados ({erro.errno}): {erro.msg}")


@contextmanager
def conexao():
    """Abre a conexão e GARANTE o fechamento."""
    con = None
    try:
        con = mysql.connector.connect(**_config())
        yield con
    finally:
        if con is not None and con.is_connected():
            con.close()


@contextmanager
def cursor(dictionary: bool = True):
    """Cursor com commit automático em sucesso e rollback em erro."""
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
