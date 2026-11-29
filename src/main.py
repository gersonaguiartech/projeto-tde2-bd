"""Menu de terminal da Oficina. Execute: python src/main.py"""
from decimal import Decimal, InvalidOperation

from mysql.connector import Error

from db import mensagem_amigavel
from repositorios import entidades, ordens


def ler(rotulo, tipo=str, obrigatorio=True, atual=None):
    """Lê e converte um valor. Em branco: mantém `atual` (edição) ou None (opcional)."""
    while True:
        sufixo = f" [{atual}]" if atual is not None else ""
        bruto = input(f"  {rotulo}{sufixo}: ").strip()
        if not bruto:
            if atual is not None:
                return atual
            if not obrigatorio:
                return None
            print("  -> Campo obrigatório.")
            continue
        try:
            return tipo(bruto)
        except (ValueError, InvalidOperation):
            print(f"  -> Valor inválido (esperado {tipo.__name__}).")


def mostrar(linhas):
    if not linhas:
        print("  (nenhum registro)")
    for linha in linhas:
        print("  " + " | ".join(f"{k}={v}" for k, v in linha.items()))


def menu_crud(repo, titulo):
    while True:
        print(f"\n=== {titulo} ===\n1) Inserir  2) Listar/buscar  3) Alterar  4) Excluir  0) Voltar")
        op = input("Opção: ").strip()
        if op == "0":
            return
        if op == "1":
            dados = {c: ler(r, t, o) for c, r, t, o in repo.campos}
            print(f"  Criado com id {repo.inserir(dados)}.")
        elif op == "2":
            mostrar(repo.listar(input("  Começa com (Enter = todos): ").strip()))
        elif op == "3":
            id_ = ler("ID", int)
            atual = repo.buscar(id_)
            if not atual:
                print("  Registro não encontrado.")
                continue
            dados = {c: ler(r, t, False, atual[c]) for c, r, t, _ in repo.campos}
            print(f"  {repo.atualizar(id_, dados)} registro(s) alterado(s).")
        elif op == "4":
            print(f"  {repo.excluir(ler('ID', int))} registro(s) excluído(s).")
        else:
            print("  Opção inválida.")


def menu_ordens():
    while True:
        print("\n=== Ordens de serviço ===\n1) Abrir OS  2) Adicionar peça  3) Concluir OS  "
              "4) Cancelar OS\n5) Registrar pagamento  6) Últimas OS (view)  "
              "7) Faturamento mensal (view)\n8) Estoque baixo (view)  9) Classificar cliente (função)  0) Voltar")
        op = input("Opção: ").strip()
        if op == "0":
            return
        if op == "1":
            print(f"  OS {ordens.abrir_os(ler('ID do veículo', int), ler('ID do mecânico', int))} aberta.")
        elif op == "2":
            ordens.adicionar_peca(ler("ID da OS", int), ler("ID da peça", int), ler("Quantidade", int))
            print("  Peça adicionada (estoque baixado por trigger).")
        elif op == "3":
            ordens.concluir_os(ler("ID da OS", int)); print("  OS concluída.")
        elif op == "4":
            ordens.cancelar_os(ler("ID da OS", int)); print("  OS cancelada e estoque devolvido.")
        elif op == "5":
            ordens.registrar_pagamento(ler("ID da OS", int), ler("Valor", Decimal),
                                       ler("Forma (DINHEIRO/PIX/CARTAO_CREDITO/CARTAO_DEBITO)").upper())
            print("  Pagamento registrado.")
        elif op == "6":
            mostrar(ordens.os_detalhada())
        elif op == "7":
            mostrar(ordens.faturamento_mensal())
        elif op == "8":
            mostrar(ordens.estoque_baixo())
        elif op == "9":
            print("  Categoria:", ordens.classificar_cliente(ler("ID do cliente", int)))
        else:
            print("  Opção inválida.")


def principal():
    destinos = {"1": lambda: menu_crud(entidades.cliente, "Clientes"),
                "2": lambda: menu_crud(entidades.veiculo, "Veículos"),
                "3": lambda: menu_crud(entidades.peca, "Peças"),
                "4": menu_ordens}
    while True:
        print("\n##### OFICINA MECÂNICA #####\n1) Clientes  2) Veículos  3) Peças  4) Ordens de serviço  0) Sair")
        op = input("Opção: ").strip()
        if op == "0":
            print("Até logo!")
            return
        acao = destinos.get(op)
        if not acao:
            print("Opção inválida.")
            continue
        try:
            acao()
        except Error as e:
            print(f"\n[ERRO] {mensagem_amigavel(e)}")


if __name__ == "__main__":
    principal()
