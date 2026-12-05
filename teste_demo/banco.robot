*** Settings ***
Resource          ../page_objects/demo/base.resource
Suite Setup       Abrir navegador da demo
Suite Teardown    Fechar navegador da demo
Metadata          Área    Banco

*** Test Cases ***
Transfere entre contas e atualiza os saldos
    [Documentation]    Testado: transferir R$ 200 de Alice para Bob | Esperado: status COMPLETED, Alice com R$ 800 e Bob com R$ 700
    Abrir demo    aba=#bank
    Transferir    alice    bob    200
    Texto deve ser    transfer-status    COMPLETED
    Texto deve ser    bal-alice    R$ 800
    Texto deve ser    bal-bob    R$ 700

Falha com valor inválido
    [Documentation]    Testado: transferir valor negativo | Esperado: status FAILED com motivo "Dados inválidos" e saldos inalterados
    Abrir demo    aba=#bank
    Transferir    alice    bob    -5
    Texto deve ser    transfer-status    FAILED
    Deve conter    transfer    Dados inválidos
    Texto deve ser    bal-alice    R$ 1000

Falha por saldo insuficiente com saldos mockados
    [Documentation]    Testado: API mockada (?accounts=baixo-saldo) com Alice em R$ 20; transferir R$ 100 | Esperado: status FAILED com motivo "Saldo insuficiente"
    Abrir demo    ?accounts=baixo-saldo    \#bank
    Texto deve ser    bal-alice    R$ 20
    Transferir    alice    bob    100
    Texto deve ser    transfer-status    FAILED
    Deve conter    transfer    Saldo insuficiente
    Texto deve ser    bal-bob    R$ 0
