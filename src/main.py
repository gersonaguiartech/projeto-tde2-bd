"""Menu de terminal da Oficina. Execute: python src/main.py"""
import csv
import logging
from datetime import datetime
from decimal import Decimal, InvalidOperation
from pathlib import Path

from mysql.connector import Error

from db import mensagem_amigavel
from repositorios import entidades, ordens

RAIZ = Path(__file__).resolve().parent.parent
PASTA_EXPORT = RAIZ / "exportacoes"
PASTA_LOG = RAIZ / "logs"
TAM_PAGINA = 20
CANCELAR = "!"
FORMAS_PAGAMENTO = ("DINHEIRO", "PIX", "CARTAO_CREDITO", "CARTAO_DEBITO")

HISTORICO = []  # operações de escrita feitas nesta sessão


class OperacaoCancelada(Exception):
    """Lançada quando o usuário digita '!' em qualquer campo."""


# ---------------------------------------------------------------- infraestrutura
def configurar_log():
    try:
        PASTA_LOG.mkdir(exist_ok=True)
        logging.basicConfig(filename=PASTA_LOG / "oficina.log", level=logging.INFO,
                            format="%(asctime)s %(levelname)s %(message)s", encoding="utf-8")
    except OSError:
        pass  # log é opcional: o menu continua funcionando sem ele


def registrar(acao):
    """Guarda a operação no histórico da sessão e no arquivo de log."""
    HISTORICO.append(f"{datetime.now():%H:%M:%S}  {acao}")
    logging.info(acao)


# ---------------------------------------------------------------- entrada
def ler(rotulo, tipo=str, obrigatorio=True, atual=None):
    """Lê e converte um valor. Em branco: mantém `atual` (edição) ou None (opcional).
    Digite '!' para cancelar a operação. Decimais aceitam vírgula (12,50)."""
    while True:
        sufixo = f" [{atual}]" if atual is not None else ""
        bruto = input(f"  {rotulo}{sufixo}: ").strip()
        if bruto == CANCELAR:
            raise OperacaoCancelada
        if not bruto:
            if atual is not None:
                return atual
            if not obrigatorio:
                return None
            print("  -> Campo obrigatório.")
            continue
        try:
            if tipo is Decimal:
                bruto = bruto.replace(",", ".")
            valor = tipo(bruto)
            if tipo is Decimal and not valor.is_finite():
                raise ValueError
            return valor
        except (ValueError, InvalidOperation):
            print(f"  -> Valor inválido (esperado {tipo.__name__}).")


def ler_positivo(rotulo, tipo):
    while True:
        valor = ler(rotulo, tipo)
        if valor > 0:
            return valor
        print("  -> O valor deve ser maior que zero.")


def ler_forma_pagamento():
    while True:
        forma = ler(f"Forma ({'/'.join(FORMAS_PAGAMENTO)})").upper()
        if forma in FORMAS_PAGAMENTO:
            return forma
        print("  -> Forma de pagamento inválida.")


def confirmar(pergunta):
    return input(f"  {pergunta} (s/N): ").strip().lower() in ("s", "sim")


# ---------------------------------------------------------------- saída
def mostrar(linhas):
    if not linhas:
        print("  (nenhum registro)")
    for linha in linhas:
        print("  " + " | ".join(f"{k}={v}" for k, v in linha.items()))


def mostrar_paginado(linhas):
    if len(linhas) <= TAM_PAGINA:
        mostrar(linhas)
        return
    for inicio in range(0, len(linhas), TAM_PAGINA):
        mostrar(linhas[inicio:inicio + TAM_PAGINA])
        fim = inicio + TAM_PAGINA
        if fim < len(linhas):
            resp = input(f"  -- {fim}/{len(linhas)} -- Enter = mais, q = parar: ").strip().lower()
            if resp == "q":
                break


def filtrar(linhas, termo):
    termo = termo.lower()
    return [l for l in linhas if termo in " ".join(str(v) for v in l.values()).lower()]


def exportar_csv(linhas, nome):
    if not linhas:
        print("  Nada para exportar.")
        return
    try:
        PASTA_EXPORT.mkdir(exist_ok=True)
        caminho = PASTA_EXPORT / f"{nome}_{datetime.now():%Y%m%d_%H%M%S}.csv"
        with open(caminho, "w", newline="", encoding="utf-8-sig") as f:  # abre bem no Excel
            escritor = csv.DictWriter(f, fieldnames=list(linhas[0].keys()), delimiter=";")
            escritor.writeheader()
            escritor.writerows(linhas)
    except OSError as e:
        print(f"  [ERRO] Não foi possível gravar o arquivo: {e}")
        return
    registrar(f"Exportou {len(linhas)} linha(s) para {caminho.name}")
    print(f"  Exportado em: {caminho}")


def consulta(linhas, nome, filtravel=False):
    """Exibe resultados com filtro opcional, paginação, total e exportação CSV."""
    linhas = list(linhas)
    if filtravel and linhas:
        termo = input("  Filtrar por texto (Enter = sem filtro): ").strip()
        if termo:
            linhas = filtrar(linhas, termo)
    mostrar_paginado(linhas)
    print(f"  Total: {len(linhas)} registro(s).")
    if linhas and confirmar("Exportar para CSV?"):
        exportar_csv(linhas, nome)


# ---------------------------------------------------------------- menus
def menu_crud(repo, titulo):
    while True:
        print(f"\n=== {titulo} ===\n1) Inserir  2) Listar/buscar  3) Alterar  4) Excluir  "
              f"5) Detalhar por ID  6) Exportar tudo (CSV)  0) Voltar\n(digite ! em qualquer campo para cancelar)")
        op = input("Opção: ").strip()
        if op == "0":
            return
        try:
            if op == "1":
                dados = {c: ler(r, t, o) for c, r, t, o in repo.campos}
                novo_id = repo.inserir(dados)
                registrar(f"{titulo}: inseriu id {novo_id}")
                print(f"  Criado com id {novo_id}.")
            elif op == "2":
                consulta(repo.listar(input("  Começa com (Enter = todos): ").strip()), titulo.lower())
            elif op == "3":
                id_ = ler("ID", int)
                atual = repo.buscar(id_)
                if not atual:
                    print("  Registro não encontrado.")
                    continue
                dados = {c: ler(r, t, False, atual[c]) for c, r, t, _ in repo.campos}
                alterados = repo.atualizar(id_, dados)
                registrar(f"{titulo}: alterou id {id_}")
                print(f"  {alterados} registro(s) alterado(s).")
            elif op == "4":
                id_ = ler("ID", int)
                if not confirmar(f"Excluir o registro {id_}?"):
                    print("  Exclusão abortada.")
                    continue
                excluidos = repo.excluir(id_)
                registrar(f"{titulo}: excluiu id {id_}")
                print(f"  {excluidos} registro(s) excluído(s).")
            elif op == "5":
                registro = repo.buscar(ler("ID", int))
                if not registro:
                    print("  Registro não encontrado.")
                else:
                    for k, v in registro.items():
                        print(f"  {k}: {v}")
            elif op == "6":
                exportar_csv(list(repo.listar("")), titulo.lower())
            else:
                print("  Opção inválida.")
        except OperacaoCancelada:
            print("  Operação cancelada.")


def menu_ordens():
    while True:
        print("\n=== Ordens de serviço ===\n1) Abrir OS  2) Adicionar peça  3) Concluir OS  "
              "4) Cancelar OS\n5) Registrar pagamento  6) Últimas OS (view)  "
              "7) Faturamento mensal (view)\n8) Estoque baixo (view)  9) Classificar cliente (função)  0) Voltar"
              "\n(digite ! em qualquer campo para cancelar)")
        op = input("Opção: ").strip()
        if op == "0":
            return
        try:
            if op == "1":
                os_id = ordens.abrir_os(ler("ID do veículo", int), ler("ID do mecânico", int))
                registrar(f"OS {os_id} aberta")
                print(f"  OS {os_id} aberta.")
            elif op == "2":
                os_id = ler("ID da OS", int)
                peca_id = ler("ID da peça", int)
                qtd = ler_positivo("Quantidade", int)
                ordens.adicionar_peca(os_id, peca_id, qtd)
                registrar(f"OS {os_id}: adicionou {qtd}x peça {peca_id}")
                print("  Peça adicionada (estoque baixado por trigger).")
            elif op == "3":
                os_id = ler("ID da OS", int)
                ordens.concluir_os(os_id)
                registrar(f"OS {os_id} concluída")
                print("  OS concluída.")
            elif op == "4":
                os_id = ler("ID da OS", int)
                if not confirmar(f"Cancelar a OS {os_id}? O estoque será devolvido."):
                    print("  Cancelamento abortado.")
                    continue
                ordens.cancelar_os(os_id)
                registrar(f"OS {os_id} cancelada")
                print("  OS cancelada e estoque devolvido.")
            elif op == "5":
                os_id = ler("ID da OS", int)
                valor = ler_positivo("Valor", Decimal)
                forma = ler_forma_pagamento()
                ordens.registrar_pagamento(os_id, valor, forma)
                registrar(f"OS {os_id}: pagamento {valor} via {forma}")
                print("  Pagamento registrado.")
            elif op == "6":
                consulta(ordens.os_detalhada(), "ultimas_os", filtravel=True)
            elif op == "7":
                consulta(ordens.faturamento_mensal(), "faturamento_mensal", filtravel=True)
            elif op == "8":
                consulta(ordens.estoque_baixo(), "estoque_baixo", filtravel=True)
            elif op == "9":
                print("  Categoria:", ordens.classificar_cliente(ler("ID do cliente", int)))
            else:
                print("  Opção inválida.")
        except OperacaoCancelada:
            print("  Operação cancelada.")


def menu_historico():
    print("\n=== Histórico da sessão ===")
    if not HISTORICO:
        print("  (nenhuma operação registrada nesta sessão)")
    for item in HISTORICO:
        print("  " + item)


def principal():
    configurar_log()
    destinos = {"1": lambda: menu_crud(entidades.cliente, "Clientes"),
                "2": lambda: menu_crud(entidades.veiculo, "Veículos"),
                "3": lambda: menu_crud(entidades.peca, "Peças"),
                "4": menu_ordens,
                "5": menu_historico}
    while True:
        print("\n##### OFICINA MECÂNICA #####\n1) Clientes  2) Veículos  3) Peças  "
              "4) Ordens de serviço  5) Histórico da sessão  0) Sair")
        try:
            op = input("Opção: ").strip()
        except (EOFError, KeyboardInterrupt):
            print("\nAté logo!")
            return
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
            logging.error("Erro de banco: %s", e)
            print(f"\n[ERRO] {mensagem_amigavel(e)}")
        except OperacaoCancelada:
            print("  Operação cancelada.")
        except (EOFError, KeyboardInterrupt):
            print("\nOperação interrompida.")


if __name__ == "__main__":
    principal()
