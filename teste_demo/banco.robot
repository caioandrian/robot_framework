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

A mesma transferência enviada duas vezes só é cobrada uma vez
    [Documentation]    Testado: um outro sistema envia por engano o mesmo pedido de transferência de R$ 100 duas vezes | Esperado: o dinheiro sai da conta de Alice apenas uma vez (R$ 900) e a segunda solicitação é ignorada
    Abrir demo    aba=#bank
    ${payload}=    Create Dictionary    transferId=tx-dup    from=alice    to=bob    amount=${100}
    ${meta}=    Create Dictionary    correlationId=tx-dup
    Publicar evento    TransferRequested    ${payload}    ${meta}
    Publicar evento    TransferRequested    ${payload}    ${meta}
    Aguardar evento    TransferCompleted    correlation_id=tx-dup
    Aguardar evento    TransferIgnored    correlation_id=tx-dup
    Texto deve ser    bal-alice    R$ 900
    Texto deve ser    bal-bob    R$ 600

Mensagem reentregue pela infraestrutura é descartada
    [Documentation]    Testado: a fila de mensagens entrega a mesma mensagem de transferência (R$ 50) duas vezes, situação comum em sistemas distribuídos | Esperado: a cópia repetida é descartada automaticamente e Alice é debitada uma única vez (R$ 950)
    Abrir demo    aba=#bank
    ${payload}=    Create Dictionary    transferId=tx-redeliver    from=alice    to=bob    amount=${50}
    ${evt}=    Publicar evento    TransferRequested    ${payload}
    ${meta}=    Create Dictionary    eventId=${evt}[eventId]    correlationId=${evt}[correlationId]
    Publicar evento    TransferRequested    ${payload}    ${meta}
    Aguardar evento    TransferRequested    status=DUPLICATE_IGNORED
    Aguardar evento    TransferCompleted
    Texto deve ser    bal-alice    R$ 950
    Quantidade de eventos deve ser    TransferIgnored    0

Crédito sem uma transferência correspondente é bloqueado
    [Documentation]    Testado: chega uma mensagem de crédito de R$ 999 para Bob sem que exista uma transferência que a originou (fora de ordem ou fraudulenta) | Esperado: a mensagem é rejeitada e o saldo de Bob continua R$ 500
    Abrir demo    aba=#bank
    ${payload}=    Create Dictionary    transferId=tx-ghost    to=bob    amount=${999}
    Publicar evento    BalanceDebited    ${payload}
    ${rejeitado}=    Aguardar evento    EventRejected
    Should Be Equal    ${rejeitado}[payload][transferId]    tx-ghost
    Texto deve ser    bal-bob    R$ 500
